import AppKit
import Darwin
import EventKit
import Foundation

// MARK: - Top CPU apps (native Darwin — no Process /bin/ps)

@MainActor
final class TopCPUAppsMonitor {
    unowned let model: AppModel
    private var timer: Timer?
    private var inFlight = false
    private let queue = DispatchQueue(label: "com.notchi.cpu.sampler", qos: .utility)
    private var previousSystemTicks: [UInt32]?
    private var previousTaskCPU: [Int: UInt64] = [:]
    private var previousSampleAt: Date?
    private var smoothedEnergy: [String: Double] = [:]
    private var previousOrder: [String] = []

    private struct RawApp {
        var pid: Int
        var name: String
        var bundleID: String?
        var policy: NSApplication.ActivationPolicy
    }

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        timer?.invalidate()
        // Seed chart history synchronously so the sparkline paints before the first Darwin tick.
        if model.cpuHistory.isEmpty {
            model.cpuHistory = [CPUSample(date: Date(), cpuPercent: max(model.cpu, 6), memoryPercent: max(model.memoryPressurePercent, 35))]
        }
        sample()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.sample() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    /// Immediate refresh after Quit confirms termination (does not block other rows).
    func sampleNow() {
        sample()
    }

    private func sample() {
        guard !inFlight else { return }
        inFlight = true
        let selfPID = Int(ProcessInfo.processInfo.processIdentifier)
        let apps: [RawApp] = NSWorkspace.shared.runningApplications.compactMap { app in
            let name = app.localizedName ?? ""
            guard !name.isEmpty else { return nil }
            guard AppNoiseFilter.shouldSample(
                name: name,
                bundleIdentifier: app.bundleIdentifier,
                activationPolicy: app.activationPolicy
            ) else { return nil }
            let pid = Int(app.processIdentifier)
            guard pid != selfPID else { return nil }
            return RawApp(
                pid: pid,
                name: name,
                bundleID: app.bundleIdentifier,
                policy: app.activationPolicy
            )
        }
        let prevSystem = previousSystemTicks
        let prevTasks = previousTaskCPU
        let prevAt = previousSampleAt
        let priorSmooth = smoothedEnergy
        let priorOrder = previousOrder

        queue.async { [weak self] in
            let system = DarwinCPU.systemLoad(previous: prevSystem)
            let taskSnap = DarwinCPU.taskSamples(for: apps.map(\.pid), previous: prevTasks, previousAt: prevAt)
            let memoryPercent = DarwinCPU.memoryPressurePercent()

            struct Aggregate {
                var name: String
                var bundleID: String?
                var cpu: Double = 0
                var memory: Double = 0
                var primaryPID: Int
                var isGUI: Bool
                var familyKey: String
            }

            var families: [String: Aggregate] = [:]
            for app in apps {
                let stats = taskSnap.byPID[app.pid]
                let cpu = stats?.cpuPercent ?? 0
                let memoryMB = stats?.memoryMB ?? 0
                let key = AppFamily.key(name: app.name, bundleIdentifier: app.bundleID)
                let isHelper = AppNoiseFilter.isHelperProcess(name: app.name, bundleIdentifier: app.bundleID)
                let isRegular = app.policy == .regular && !isHelper
                let display = isRegular ? app.name : AppFamily.displayName(from: app.name)

                if var existing = families[key] {
                    existing.cpu += cpu
                    existing.memory += memoryMB
                    existing.bundleID = AppFamily.preferMainBundle(
                        current: existing.bundleID,
                        candidate: app.bundleID,
                        candidateIsHelper: isHelper
                    )
                    if isRegular {
                        existing.name = display
                        existing.primaryPID = app.pid
                        existing.isGUI = true
                    } else if !existing.isGUI {
                        existing.name = AppFamily.displayName(from: existing.name)
                    }
                    families[key] = existing
                } else {
                    families[key] = Aggregate(
                        name: display,
                        bundleID: app.bundleID,
                        cpu: cpu,
                        memory: memoryMB,
                        primaryPID: app.pid,
                        isGUI: isRegular || AppNoiseFilter.isKnownAIDaemon(name: app.name, bundleIdentifier: app.bundleID),
                        familyKey: key
                    )
                }
            }

            var ranked: [TopCPUApp] = []
            var nextSmooth = priorSmooth
            for (key, agg) in families {
                let rawScore = EnergyMetrics.impactScore(cpuPercent: agg.cpu, memoryMB: agg.memory)
                let smoothed = StableEnergyRanker.smooth(previous: priorSmooth[key], raw: rawScore)
                nextSmooth[key] = smoothed
                var hasher = Hasher()
                hasher.combine(key)
                let stableID = abs(hasher.finalize())
                ranked.append(TopCPUApp(
                    id: stableID == 0 ? agg.primaryPID : stableID,
                    name: agg.name,
                    bundleIdentifier: agg.bundleID,
                    cpuPercent: agg.cpu,
                    memoryMB: agg.memory,
                    isGUI: agg.isGUI,
                    primaryPID: agg.primaryPID,
                    familyKey: key,
                    smoothedEnergyImpact: smoothed
                ))
            }

            ranked = ranked.filter(AppNoiseFilter.shouldDisplay)
            ranked = StableEnergyRanker.sort(apps: ranked, previousOrder: priorOrder)
            let top = Array(ranked.prefix(8))
            let nextOrder = top.map(\.familyKey)
            // Drop smoothed keys that vanished so memory stays bounded.
            let liveKeys = Set(families.keys)
            nextSmooth = nextSmooth.filter { liveKeys.contains($0.key) }

            let now = Date()
            let sample = CPUSample(date: now, cpuPercent: system.percent, memoryPercent: memoryPercent)

            DispatchQueue.main.async {
                guard let self else { return }
                let elapsed = self.previousSampleAt.map { now.timeIntervalSince($0) } ?? 2
                self.inFlight = false
                self.previousSystemTicks = system.ticks
                self.previousTaskCPU = taskSnap.rawCPU
                self.previousSampleAt = now
                self.smoothedEnergy = nextSmooth
                self.previousOrder = nextOrder
                self.model.cpu = system.percent
                self.model.memoryPressurePercent = memoryPercent
                self.model.memoryMB = Double(ProcessInfo.processInfo.physicalMemory) / 1_048_576 * (memoryPercent / 100)
                self.model.topCPUApps = top
                var history = self.model.cpuHistory
                history.append(sample)
                if history.count > 30 { history.removeFirst(history.count - 30) }
                self.model.cpuHistory = history
                let front = NSWorkspace.shared.frontmostApplication
                self.model.appUsageTracker.tick(
                    apps: top,
                    frontmostBundle: front?.bundleIdentifier,
                    frontmostName: front?.localizedName,
                    elapsed: elapsed
                )
                self.model.rebuildActivityFeed()
            }
        }
    }
}

enum DarwinCPU {
    struct SystemLoad {
        var percent: Double
        var ticks: [UInt32]
    }

    struct TaskSample {
        var cpuPercent: Double
        var memoryMB: Double
    }

    struct TaskSnapshot {
        var byPID: [Int: TaskSample]
        var rawCPU: [Int: UInt64]
    }

    static func systemLoad(previous: [UInt32]?) -> SystemLoad {
        var cpuCount: natural_t = 0
        var infoArray: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        let kr = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &cpuCount,
            &infoArray,
            &infoCount
        )
        guard kr == KERN_SUCCESS, let infoArray, cpuCount > 0 else {
            return SystemLoad(percent: 0, ticks: previous ?? [])
        }
        defer {
            let size = vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.size)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: infoArray), size)
        }

        // CPU_STATE_MAX == 4 (user, system, idle, nice) per logical CPU.
        let statesPerCPU = 4
        let values = UnsafeBufferPointer(start: infoArray, count: Int(infoCount))
        var ticks: [UInt32] = []
        ticks.reserveCapacity(Int(cpuCount) * statesPerCPU)
        for cpuIndex in 0..<Int(cpuCount) {
            let base = cpuIndex * statesPerCPU
            guard base + 3 < values.count else { break }
            ticks.append(UInt32(bitPattern: values[base]))
            ticks.append(UInt32(bitPattern: values[base + 1]))
            ticks.append(UInt32(bitPattern: values[base + 2]))
            ticks.append(UInt32(bitPattern: values[base + 3]))
        }

        guard let previous, previous.count == ticks.count, !previous.isEmpty else {
            // Seed: return a gentle non-zero so the sparkline draws immediately.
            return SystemLoad(percent: 8, ticks: ticks)
        }

        var dUser: UInt64 = 0
        var dSystem: UInt64 = 0
        var dIdle: UInt64 = 0
        var dNice: UInt64 = 0
        for index in stride(from: 0, to: ticks.count, by: 4) {
            dUser += UInt64(ticks[index] &- previous[index])
            dSystem += UInt64(ticks[index + 1] &- previous[index + 1])
            dIdle += UInt64(ticks[index + 2] &- previous[index + 2])
            dNice += UInt64(ticks[index + 3] &- previous[index + 3])
        }
        let total = dUser + dSystem + dIdle + dNice
        guard total > 0 else {
            return SystemLoad(percent: 0, ticks: ticks)
        }
        let busy = Double(dUser + dSystem + dNice)
        let percent = min(100, max(0, busy / Double(total) * 100))
        return SystemLoad(percent: percent, ticks: ticks)
    }

    static func taskSamples(for pids: [Int], previous: [Int: UInt64], previousAt: Date?) -> TaskSnapshot {
        let elapsed = max(0.001, Date().timeIntervalSince(previousAt ?? Date()))
        let cpuCount = max(1.0, Double(ProcessInfo.processInfo.processorCount))
        var byPID: [Int: TaskSample] = [:]
        var rawCPU: [Int: UInt64] = [:]
        for pid in pids {
            var info = proc_taskinfo()
            let size = Int32(MemoryLayout<proc_taskinfo>.size)
            // PROC_PIDTASKINFO == 4
            let result = proc_pidinfo(Int32(pid), 4, 0, &info, size)
            guard result == size else { continue }
            let total = UInt64(info.pti_total_user) &+ UInt64(info.pti_total_system)
            rawCPU[pid] = total
            let memoryMB = Double(info.pti_resident_size) / 1_048_576
            var cpuPercent = 0.0
            if let prior = previous[pid], total >= prior {
                // pti_total_* are nanoseconds on Darwin.
                let delta = Double(total - prior)
                cpuPercent = min(100 * cpuCount, max(0, (delta / (elapsed * 1_000_000_000)) * 100))
            }
            byPID[pid] = TaskSample(cpuPercent: cpuPercent, memoryMB: memoryMB)
        }
        return TaskSnapshot(byPID: byPID, rawCPU: rawCPU)
    }

    static func memoryPressurePercent() -> Double {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, rebound, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        let active = Double(stats.active_count)
        let inactive = Double(stats.inactive_count)
        let wired = Double(stats.wire_count)
        let free = Double(stats.free_count)
        let speculative = Double(stats.speculative_count)
        let compressor = Double(stats.compressor_page_count)
        let used = active + wired + compressor
        let total = used + inactive + free + speculative
        guard total > 0 else { return 0 }
        return min(100, max(0, used / total * 100))
    }

    /// Convenience for AI / other monitors: one-shot PID CPU+RAM via Darwin.
    static func samplePID(_ pid: Int, previous: UInt64?, elapsed: TimeInterval) -> (cpu: Double, memoryMB: Double, raw: UInt64) {
        var info = proc_taskinfo()
        let size = Int32(MemoryLayout<proc_taskinfo>.size)
        let result = proc_pidinfo(Int32(pid), 4, 0, &info, size)
        guard result == size else { return (0, 0, previous ?? 0) }
        let total = UInt64(info.pti_total_user) &+ UInt64(info.pti_total_system)
        let memoryMB = Double(info.pti_resident_size) / 1_048_576
        var cpu = 0.0
        if let previous, total >= previous, elapsed > 0 {
            let delta = Double(total - previous)
            cpu = min(400, max(0, (delta / (elapsed * 1_000_000_000)) * 100))
        }
        return (cpu, memoryMB, total)
    }
}

// MARK: - Today overview (Calendar + Reminders)

@MainActor
final class TodayOverviewMonitor {
    unowned let model: AppModel
    private let store = EKEventStore()
    private var timer: Timer?

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        refresh()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        var overview = model.todayOverview
        overview.weekdayDate = Self.weekdayDateString(Date())
        overview.calendarAuthorized = Self.eventsAuthorized
        overview.remindersAuthorized = Self.remindersAuthorized

        if overview.calendarAuthorized {
            overview.meetings = loadMeetings()
            overview.nextMeeting = overview.meetings.first { $0.end > Date() && !$0.isAllDay }
            overview.meetingCount = overview.meetings.filter { !$0.isAllDay }.count
            overview.bookedHours = overview.meetings.filter { !$0.isAllDay }.reduce(0) { $0 + $1.durationHours }
        } else {
            overview.meetings = []
            overview.nextMeeting = nil
            overview.meetingCount = 0
            overview.bookedHours = 0
        }

        if overview.remindersAuthorized {
            loadReminders { [weak self] items in
                guard let self else { return }
                var next = self.model.todayOverview
                next.reminders = items
                next = Self.applyWorkload(next)
                self.model.todayOverview = next
                self.model.rebuildActivityFeed()
            }
        } else {
            overview.reminders = []
        }

        overview = Self.applyWorkload(overview)
        model.todayOverview = overview
        model.rebuildActivityFeed()
    }

    func requestCalendarAccess() {
        store.requestFullAccessToEvents { [weak self] granted, _ in
            Task { @MainActor in
                if granted {
                    self?.refresh()
                } else {
                    var overview = self?.model.todayOverview ?? TodayOverview()
                    overview.calendarAuthorized = false
                    self?.model.todayOverview = overview
                }
            }
        }
    }

    func requestRemindersAccess() {
        store.requestFullAccessToReminders { [weak self] granted, _ in
            Task { @MainActor in
                if granted {
                    self?.refresh()
                } else {
                    var overview = self?.model.todayOverview ?? TodayOverview()
                    overview.remindersAuthorized = false
                    self?.model.todayOverview = overview
                }
            }
        }
    }

    static var eventsAuthorized: Bool {
        EKEventStore.authorizationStatus(for: .event) == .fullAccess
    }

    static var remindersAuthorized: Bool {
        EKEventStore.authorizationStatus(for: .reminder) == .fullAccess
    }

    private func loadMeetings() -> [TodayMeeting] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        guard let end = cal.date(byAdding: .day, value: 1, to: start) else { return [] }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let events = store.events(matching: predicate)
        return events
            .filter { !$0.isAllDay || ($0.startDate ?? start) >= start }
            .sorted { ($0.startDate ?? start) < ($1.startDate ?? start) }
            .map { event in
                let title = event.title?.trimmingCharacters(in: .whitespacesAndNewlines)
                let join = Self.joinURL(from: event)
                return TodayMeeting(
                    id: event.eventIdentifier ?? UUID().uuidString,
                    title: (title?.isEmpty == false ? title! : "Busy"),
                    start: event.startDate ?? start,
                    end: event.endDate ?? start.addingTimeInterval(3600),
                    location: event.location ?? "",
                    joinURL: join,
                    isAllDay: event.isAllDay
                )
            }
    }

    private func loadReminders(completion: @escaping ([TodayReminderItem]) -> Void) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        let end = cal.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: start, ending: end, calendars: nil)
        store.fetchReminders(matching: predicate) { reminders in
            let items = (reminders ?? []).map { reminder in
                TodayReminderItem(
                    id: reminder.calendarItemIdentifier,
                    title: reminder.title ?? "Reminder",
                    due: reminder.dueDateComponents?.date,
                    priority: Int(reminder.priority),
                    completed: reminder.isCompleted
                )
            }
            .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
            DispatchQueue.main.async { completion(items) }
        }
    }

    private static func applyWorkload(_ overview: TodayOverview) -> TodayOverview {
        var next = overview
        let remainingWorkdayHours = max(0, Self.remainingWorkdayHours())
        next.focusHoursLeft = max(0, remainingWorkdayHours - next.bookedHours)
        if next.meetingCount >= 5 || next.bookedHours >= 5 {
            next.workload = .heavy
        } else if next.meetingCount >= 2 || next.bookedHours >= 2 {
            next.workload = .moderate
        } else {
            next.workload = .light
        }
        let meetingsText = "\(next.meetingCount) meeting\(next.meetingCount == 1 ? "" : "s")"
        let booked = Self.formatHours(next.bookedHours) + " booked"
        let focus = Self.formatHours(next.focusHoursLeft) + " focus left"
        next.workloadSummary = "\(meetingsText) · \(booked) · \(focus)"
        return next
    }

    private static func remainingWorkdayHours(now: Date = Date()) -> Double {
        let cal = Calendar.current
        var components = cal.dateComponents([.year, .month, .day], from: now)
        components.hour = 19
        components.minute = 0
        let end = cal.date(from: components) ?? now
        return max(0, end.timeIntervalSince(now) / 3600)
    }

    private static func weekdayDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }

    private static func formatHours(_ hours: Double) -> String {
        let totalMinutes = Int((hours * 60).rounded())
        let h = totalMinutes / 60
        let m = totalMinutes % 60
        if h == 0 { return "\(m)m" }
        if m == 0 { return "\(h)h" }
        return "\(h)h \(m)m"
    }

    private static func joinURL(from event: EKEvent) -> URL? {
        let blobs = [event.url?.absoluteString, event.location, event.notes].compactMap { $0 }
        let patterns = [
            "https://meet.google.com/[^\\s]+",
            "https://[^\\s]*zoom\\.us/[^\\s]+",
            "https://teams\\.microsoft\\.com/[^\\s]+",
            "https://[^\\s]*webex\\.com/[^\\s]+"
        ]
        for blob in blobs {
            for pattern in patterns {
                if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
                   let match = regex.firstMatch(in: blob, range: NSRange(blob.startIndex..., in: blob)),
                   let range = Range(match.range, in: blob) {
                    let raw = String(blob[range]).trimmingCharacters(in: CharacterSet(charactersIn: ".,);])"))
                    if let url = URL(string: raw) { return url }
                }
            }
        }
        if let url = event.url { return url }
        return nil
    }
}

// MARK: - AI agents (NSWorkspace + Darwin PIDs + Ollama API)

@MainActor
final class AIAgentsMonitor {
    unowned let model: AppModel
    private var timer: Timer?
    private var processStarts: [String: Date] = [:]
    private var inFlight = false
    private let queue = DispatchQueue(label: "com.notchi.ai.scanner", qos: .utility)
    private var previousTaskCPU: [Int: UInt64] = [:]
    private var previousSampleAt: Date?

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.scan() }
        }
        scan()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func scan() {
        guard !inFlight else { return }
        inFlight = true
        let gui = NSWorkspace.shared.runningApplications
        let prevCPU = previousTaskCPU
        let prevAt = previousSampleAt

        queue.async { [weak self] in
            let detections = AIAgentDetector.detect(guiApps: gui, previousCPU: prevCPU, previousAt: prevAt)
            let ollamaModels = OllamaLocalAPI.activeModels()
            var nextRawCPU = prevCPU
            let enriched = detections.compactMap { detection -> AIAgentStatus? in
                guard detection.running else { return nil }
                for (pid, raw) in detection.rawCPUByPID {
                    nextRawCPU[pid] = raw
                }
                let telemetry = AITokenTelemetry.read(for: detection.id)
                let hasModels = detection.id == "ollama" && !ollamaModels.isEmpty
                let working = detection.running && (
                    telemetry.activeRecently
                    || detection.cpuPercent > 3
                    || detection.forceActive
                    || hasModels
                )
                let state: String
                if working && telemetry.thinking {
                    state = "Thinking"
                } else if working {
                    state = detection.cpuPercent > 12 ? "Active" : "Running"
                } else if detection.running {
                    state = "Running"
                } else {
                    state = "Offline"
                }
                var activity = telemetry.activity.isEmpty ? detection.activity : telemetry.activity
                if detection.id == "ollama", !ollamaModels.isEmpty {
                    let names = ollamaModels.map(\.name).joined(separator: ", ")
                    activity = names
                }
                return AIAgentStatus(
                    id: detection.id,
                    name: detection.name,
                    symbol: detection.symbol,
                    state: state,
                    activity: activity,
                    detail: working ? "Live session" : "Running",
                    inputTokens: telemetry.inputTokens,
                    outputTokens: telemetry.outputTokens,
                    totalTokens: telemetry.totalTokens,
                    tokenTelemetryAvailable: telemetry.available,
                    cpuPercent: detection.cpuPercent,
                    memoryMB: detection.memoryMB,
                    bundleIdentifier: detection.bundleIdentifier,
                    working: working,
                    started: nil,
                    ollamaModels: detection.id == "ollama" ? ollamaModels : []
                )
            }

            DispatchQueue.main.async {
                guard let self else { return }
                self.inFlight = false
                self.previousTaskCPU = nextRawCPU
                self.previousSampleAt = Date()
                var next = enriched
                for index in next.indices {
                    if next[index].working || next[index].state == "Running" || next[index].state == "Active" {
                        if self.processStarts[next[index].id] == nil {
                            self.processStarts[next[index].id] = Date()
                        }
                        next[index].started = self.processStarts[next[index].id]
                    }
                }
                // Keep working agents first, then stable energy order (memory tiebreak) — no flicker.
                self.model.aiAgents = next.sorted { lhs, rhs in
                    if lhs.working != rhs.working { return lhs.working && !rhs.working }
                    let left = lhs.consumptionShareWeight
                    let right = rhs.consumptionShareWeight
                    let larger = max(left, right)
                    if larger > 0.05, abs(left - right) / larger < 0.10 {
                        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
                    }
                    if abs(left - right) > 0.001 { return left > right }
                    if abs(lhs.memoryMB - rhs.memoryMB) > 0.5 { return lhs.memoryMB > rhs.memoryMB }
                    return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
                }
                self.model.coding = next.filter(\.working).map {
                    CodingStatus(
                        id: $0.id,
                        name: $0.name,
                        working: true,
                        tokens: $0.totalTokens ?? 0,
                        detail: $0.tokenSummary,
                        started: $0.started,
                        finished: nil,
                        duration: nil
                    )
                }
                self.model.activities.rebuild()
                self.model.rebuildActivityFeed()
            }
        }
    }
}

struct AIDetection {
    var id: String
    var name: String
    var symbol: String
    var running: Bool
    var forceActive: Bool
    var activity: String
    var cpuPercent: Double
    var memoryMB: Double
    var bundleIdentifier: String?
    var rawCPUByPID: [Int: UInt64] = [:]
}

enum AIAgentDetector {
    private static let catalog: [(id: String, name: String, symbol: String, needles: [String])] = [
        ("grok", "Grok", "sparkles", ["grok", "xai"]),
        ("chatgpt", "ChatGPT", "bubble.left.and.bubble.right", ["chatgpt", "com.openai.chat"]),
        ("ollama", "Ollama", "circle.hexagongrid.fill", ["ollama", "com.electron.ollama", "com.ollama.ollama"]),
        ("cursor", "Cursor", "chevron.left.forwardslash.chevron.right", ["cursor", "com.todesktop.230313mzl4w4u92"]),
        ("claude", "Claude", "brain", ["claude", "com.anthropic.claudefordesktop"]),
        ("codex", "Codex", "terminal", ["codex"])
    ]

    static func detect(
        guiApps: [NSRunningApplication],
        previousCPU: [Int: UInt64],
        previousAt: Date?
    ) -> [AIDetection] {
        let elapsed = max(0.001, Date().timeIntervalSince(previousAt ?? Date()))
        let processHits = ProcessList.aiMatches()
        var results: [AIDetection] = []

        for entry in catalog {
            // Signal 1: NSWorkspace (regular + accessory / menu-bar apps).
            let apps = guiApps.filter { app in
                let policy = app.activationPolicy
                guard policy == .regular || policy == .accessory else { return false }
                let bundle = (app.bundleIdentifier ?? "").lowercased()
                let name = (app.localizedName ?? "").lowercased()
                return entry.needles.contains { needle in
                    let key = needle.lowercased()
                    return name.contains(key) || bundle.contains(key)
                }
            }
            // Signal 2: Darwin process scan (CLI / daemons).
            let proc = processHits.first { $0.id == entry.id }
            let running = !apps.isEmpty || proc != nil
            guard running else {
                results.append(AIDetection(
                    id: entry.id,
                    name: entry.name,
                    symbol: entry.symbol,
                    running: false,
                    forceActive: false,
                    activity: "",
                    cpuPercent: 0,
                    memoryMB: 0,
                    bundleIdentifier: nil
                ))
                continue
            }

            var cpu = 0.0
            var memory = 0.0
            var bundleID = apps.first?.bundleIdentifier
            var rawCPUByPID: [Int: UInt64] = [:]
            var seenPIDs = Set<Int>()

            for app in apps {
                let pid = Int(app.processIdentifier)
                seenPIDs.insert(pid)
                let sample = DarwinCPU.samplePID(pid, previous: previousCPU[pid], elapsed: elapsed)
                cpu += sample.cpu
                memory += sample.memoryMB
                rawCPUByPID[pid] = sample.raw
                bundleID = app.bundleIdentifier ?? bundleID
            }

            if let procPID = proc?.pid, !seenPIDs.contains(procPID) {
                let sample = DarwinCPU.samplePID(procPID, previous: previousCPU[procPID], elapsed: elapsed)
                cpu += sample.cpu
                memory += sample.memoryMB
                rawCPUByPID[procPID] = sample.raw
            }

            let activity: String
            switch entry.id {
            case "cursor": activity = "Coding agent"
            case "claude": activity = "Claude session"
            case "codex": activity = "Codex CLI"
            case "grok": activity = "Grok session"
            case "ollama": activity = "Local model"
            default: activity = "Chat session"
            }

            results.append(AIDetection(
                id: entry.id,
                name: entry.name,
                symbol: entry.symbol,
                running: true,
                forceActive: proc != nil || !apps.isEmpty,
                activity: activity,
                cpuPercent: cpu,
                memoryMB: memory,
                bundleIdentifier: bundleID,
                rawCPUByPID: rawCPUByPID
            ))
        }
        return results
    }
}

enum OllamaLocalAPI {
    static func activeModels() -> [OllamaModelInfo] {
        guard let url = URL(string: "http://127.0.0.1:11434/api/ps") else { return [] }
        var request = URLRequest(url: url, timeoutInterval: 0.6)
        request.httpMethod = "GET"
        let semaphore = DispatchSemaphore(value: 0)
        var models: [OllamaModelInfo] = []
        let task = URLSession.shared.dataTask(with: request) { data, _, _ in
            defer { semaphore.signal() }
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = json["models"] as? [[String: Any]] else { return }
            for item in list {
                let name = (item["name"] as? String) ?? (item["model"] as? String) ?? ""
                guard !name.isEmpty else { continue }
                let size = (item["size"] as? NSNumber)?.int64Value
                    ?? (item["size_vram"] as? NSNumber)?.int64Value
                    ?? 0
                models.append(OllamaModelInfo(name: name, sizeBytes: size))
            }
        }
        task.resume()
        _ = semaphore.wait(timeout: .now() + 0.65)
        return models
    }
}

enum AITokenTelemetry {
    struct Reading {
        var available: Bool
        var activeRecently: Bool
        var thinking: Bool
        var inputTokens: Int?
        var outputTokens: Int?
        var totalTokens: Int?
        var activity: String
    }

    static func read(for id: String) -> Reading {
        let roots = roots(for: id)
        guard let found = newestJSONL(in: roots) else {
            return Reading(available: false, activeRecently: false, thinking: false, inputTokens: nil, outputTokens: nil, totalTokens: nil, activity: "")
        }
        let activeRecently = Date().timeIntervalSince(found.1) < 180
        let text = tail(found.0)
        var input: Int?
        var output: Int?
        var total: Int?
        var thinking = false
        var activity = ""

        for line in text.split(separator: "\n").reversed() {
            guard let data = String(line).data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) else { continue }
            if let usage = findUsagePair(json) {
                input = usage.input
                output = usage.output
                total = usage.input + usage.output
                break
            }
            if let single = findUsageTotal(json) {
                total = single
                break
            }
        }
        if let snippet = lastText(in: text), !snippet.isEmpty {
            activity = snippet
        }
        let lowered = text.lowercased()
        thinking = lowered.contains("\"thinking\"") || lowered.contains("\"status\":\"running\"") || lowered.contains("\"type\":\"assistant\"")
        let available = total != nil || input != nil || output != nil
        return Reading(
            available: available,
            activeRecently: activeRecently,
            thinking: thinking && activeRecently,
            inputTokens: input,
            outputTokens: output,
            totalTokens: total,
            activity: activity
        )
    }

    private static func roots(for id: String) -> [String] {
        let home = NSHomeDirectory()
        switch id {
        case "claude":
            return ["\(home)/.claude/projects", "\(home)/.claude"]
        case "codex":
            return ["\(home)/.codex/sessions", "\(home)/.codex"]
        case "cursor":
            return ["\(home)/.cursor/projects", "\(home)/.cursor", "\(home)/.cursor-tutor"]
        case "grok":
            return ["\(home)/.grok", "\(home)/.grok-bot", "\(home)/Library/Application Support/Grok"]
        case "chatgpt":
            return ["\(home)/Library/Application Support/com.openai.chat"]
        case "ollama":
            return ["\(home)/.ollama"]
        default:
            return []
        }
    }

    private static func newestJSONL(in roots: [String]) -> (URL, Date)? {
        var best: (URL, Date)?
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .isRegularFileKey]
        for root in roots {
            let rootURL = URL(fileURLWithPath: root)
            guard FileManager.default.fileExists(atPath: rootURL.path),
                  let enumerator = FileManager.default.enumerator(at: rootURL, includingPropertiesForKeys: Array(keys), options: [.skipsHiddenFiles]) else { continue }
            var scanned = 0
            for case let url as URL in enumerator {
                scanned += 1
                if scanned > 400 { break }
                let ext = url.pathExtension.lowercased()
                if ext != "jsonl" && ext != "json" { continue }
                let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                if best == nil || date > best!.1 { best = (url, date) }
            }
        }
        return best
    }

    private static func tail(_ url: URL) -> String {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return "" }
        defer { try? handle.close() }
        let size = handle.seekToEndOfFile()
        let start = size > 100_000 ? size - 100_000 : 0
        try? handle.seek(toOffset: start)
        let data = handle.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }

    private static func findUsagePair(_ value: Any) -> (input: Int, output: Int)? {
        if let dictionary = value as? [String: Any] {
            let input = intValue(dictionary["input_tokens"]) ?? intValue(dictionary["prompt_tokens"]) ?? intValue(dictionary["inputTokens"])
            let output = intValue(dictionary["output_tokens"]) ?? intValue(dictionary["completion_tokens"]) ?? intValue(dictionary["outputTokens"])
            if let input, let output { return (input, output) }
            for child in dictionary.values {
                if let found = findUsagePair(child) { return found }
            }
        } else if let list = value as? [Any] {
            for child in list {
                if let found = findUsagePair(child) { return found }
            }
        }
        return nil
    }

    private static func findUsageTotal(_ value: Any) -> Int? {
        if let dictionary = value as? [String: Any] {
            if let total = intValue(dictionary["total_tokens"]) ?? intValue(dictionary["tokens"]) {
                return total
            }
            for child in dictionary.values {
                if let found = findUsageTotal(child) { return found }
            }
        } else if let list = value as? [Any] {
            for child in list {
                if let found = findUsageTotal(child) { return found }
            }
        }
        return nil
    }

    private static func lastText(in blob: String) -> String? {
        for line in blob.split(separator: "\n").reversed() {
            guard let data = String(line).data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) else { continue }
            if let text = findString(json, keys: ["text", "content", "message", "title"]), text.count > 6 {
                return String(text.prefix(90))
            }
        }
        return nil
    }

    private static func findString(_ value: Any, keys: [String]) -> String? {
        if let dictionary = value as? [String: Any] {
            for key in keys {
                if let text = dictionary[key] as? String, !text.isEmpty { return text }
            }
            for child in dictionary.values {
                if let found = findString(child, keys: keys) { return found }
            }
        } else if let list = value as? [Any] {
            for child in list {
                if let found = findString(child, keys: keys) { return found }
            }
        }
        return nil
    }

    private static func intValue(_ any: Any?) -> Int? {
        if let number = any as? Int { return number }
        if let number = any as? NSNumber { return number.intValue }
        if let text = any as? String, let number = Int(text) { return number }
        return nil
    }
}

struct AIProcessHit {
    var id: String
    var name: String
    var pid: Int
}

extension ProcessList {
    /// Signal 2: native Darwin process scan via proc_listallpids + proc_name.
    static func aiMatches() -> [AIProcessHit] {
        let count = 4096
        var pids = [pid_t](repeating: 0, count: count)
        // PROC_ALL_PIDS == 1
        let bytes = proc_listpids(1, 0, &pids, Int32(count * MemoryLayout<pid_t>.size))
        let available = max(0, Int(bytes) / MemoryLayout<pid_t>.size)
        var found: [AIProcessHit] = []
        for index in 0..<available {
            let pid = pids[index]
            if pid == 0 { continue }
            var nameBuf = [CChar](repeating: 0, count: 256)
            let nameLen = proc_name(pid, &nameBuf, UInt32(nameBuf.count))
            let procName = nameLen > 0 ? String(cString: nameBuf).lowercased() : ""
            var path = [CChar](repeating: 0, count: 1024)
            let pathLen = proc_pidpath(pid, &path, UInt32(path.count))
            let full = pathLen > 0 ? String(cString: path).lowercased() : ""
            let base = full.isEmpty ? procName : URL(fileURLWithPath: full).lastPathComponent.lowercased()
            let haystack = "\(procName) \(base) \(full)"

            let hit: AIProcessHit?
            if haystack.contains("claude") {
                hit = AIProcessHit(id: "claude", name: "Claude", pid: Int(pid))
            } else if haystack.contains("codex") {
                hit = AIProcessHit(id: "codex", name: "Codex", pid: Int(pid))
            } else if haystack.contains("cursor-agent") || haystack.contains("cursor") {
                hit = AIProcessHit(id: "cursor", name: "Cursor", pid: Int(pid))
            } else if haystack.contains("ollama") {
                hit = AIProcessHit(id: "ollama", name: "Ollama", pid: Int(pid))
            } else if haystack.contains("grok") || haystack.contains("xai") {
                hit = AIProcessHit(id: "grok", name: "Grok", pid: Int(pid))
            } else if haystack.contains("chatgpt") {
                hit = AIProcessHit(id: "chatgpt", name: "ChatGPT", pid: Int(pid))
            } else {
                hit = nil
            }
            if let hit { found.append(hit) }
        }
        var unique: [AIProcessHit] = []
        for item in found where !unique.contains(where: { $0.id == item.id }) {
            unique.append(item)
        }
        return unique
    }
}

// MARK: - Shared helpers

enum AppIconLookup {
    static func image(bundleIdentifier: String?, pid: Int? = nil, name: String? = nil) -> NSImage? {
        let apps = NSWorkspace.shared.runningApplications
        if let bundleIdentifier,
           let app = apps.first(where: { $0.bundleIdentifier == bundleIdentifier }),
           let icon = app.icon {
            return icon
        }
        if let pid,
           let app = apps.first(where: { Int($0.processIdentifier) == pid }),
           let icon = app.icon {
            return icon
        }
        if let name,
           let app = apps.first(where: { ($0.localizedName ?? "").localizedCaseInsensitiveCompare(name) == .orderedSame }),
           let icon = app.icon {
            return icon
        }
        if let bundleIdentifier,
           let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return NSWorkspace.shared.icon(forFile: url.path)
        }
        return nil
    }

    static func activate(bundleIdentifier: String?, pid: Int?) {
        let apps = NSWorkspace.shared.runningApplications
        if let pid, let app = apps.first(where: { Int($0.processIdentifier) == pid }) {
            app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
            return
        }
        if let bundleIdentifier, let app = apps.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
            return
        }
        if let bundleIdentifier,
           let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            NSWorkspace.shared.open(url)
        }
    }

    static func quit(bundleIdentifier: String?, pid: Int?) {
        _ = quitMatching(bundleIdentifier: bundleIdentifier, pid: pid, name: nil)
    }

    /// Graceful terminate for every matching PID; SIGTERM for CLI/daemon processes without an app object.
    /// Returns the PIDs that were targeted so callers can poll termination.
    @discardableResult
    static func quitMatching(bundleIdentifier: String?, pid: Int?, name: String?) -> [Int] {
        let matches = matchingApplications(bundleIdentifier: bundleIdentifier, pid: pid, name: name)
        var pids = Set(matches.map { Int($0.processIdentifier) })
        for app in matches {
            // Graceful only — never forceTerminate (allows Save sheets).
            _ = app.terminate()
        }

        // CLI / daemon processes (ollama, codex, …) may only exist as raw PIDs.
        let cliPIDs = cliProcessPIDs(matchingName: name, bundleIdentifier: bundleIdentifier)
        for cliPID in cliPIDs where !pids.contains(cliPID) {
            kill(pid_t(cliPID), SIGTERM)
            pids.insert(cliPID)
        }

        if pids.isEmpty, let pid {
            if let app = NSWorkspace.shared.runningApplications.first(where: { Int($0.processIdentifier) == pid }) {
                _ = app.terminate()
            } else {
                kill(pid_t(pid), SIGTERM)
            }
            pids.insert(pid)
        }
        return Array(pids)
    }

    static func matchingApplications(bundleIdentifier: String?, pid: Int?, name: String?) -> [NSRunningApplication] {
        let apps = NSWorkspace.shared.runningApplications
        let family = AppFamily.key(name: name ?? "", bundleIdentifier: bundleIdentifier)
        var matched = apps.filter { app in
            let appFamily = AppFamily.key(name: app.localizedName ?? "", bundleIdentifier: app.bundleIdentifier)
            if !family.isEmpty, appFamily == family { return true }
            if let bundleIdentifier, let appBundle = app.bundleIdentifier, appBundle == bundleIdentifier {
                return true
            }
            return false
        }
        if matched.isEmpty, let pid {
            matched = apps.filter { Int($0.processIdentifier) == pid }
        }
        if matched.isEmpty, let name, !name.isEmpty {
            matched = apps.filter {
                ($0.localizedName ?? "").localizedCaseInsensitiveCompare(name) == .orderedSame
            }
        }
        return matched
    }

    static func allTerminated(pids: [Int], bundleIdentifier: String?, name: String?) -> Bool {
        if pids.isEmpty {
            return matchingApplications(bundleIdentifier: bundleIdentifier, pid: nil, name: name).isEmpty
                && cliProcessPIDs(matchingName: name, bundleIdentifier: bundleIdentifier).isEmpty
        }
        for pid in pids {
            if let app = NSWorkspace.shared.runningApplications.first(where: { Int($0.processIdentifier) == pid }) {
                if !app.isTerminated { return false }
                continue
            }
            // kill(pid, 0) == 0 means the process still exists.
            if kill(pid_t(pid), 0) == 0 { return false }
        }
        return true
    }

    private static func cliProcessPIDs(matchingName: String?, bundleIdentifier: String?) -> [Int] {
        let haystack = [
            matchingName?.lowercased() ?? "",
            bundleIdentifier?.lowercased() ?? ""
        ].joined(separator: " ")
        let needles = ["ollama", "codex", "claude", "cursor-agent"]
        guard needles.contains(where: { haystack.contains($0) }) else { return [] }
        return ProcessList.aiMatches()
            .filter { hit in
                if let matchingName, hit.name.localizedCaseInsensitiveContains(matchingName) { return true }
                if haystack.contains(hit.id) { return true }
                return false
            }
            .map(\.pid)
    }
}
