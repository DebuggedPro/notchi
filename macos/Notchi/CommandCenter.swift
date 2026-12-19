import AppKit
import Darwin
import EventKit
import Foundation

// MARK: - Top CPU apps

@MainActor
final class TopCPUAppsMonitor {
    unowned let model: AppModel
    private var timer: Timer?
    private var inFlight = false

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.sample() }
        }
        sample()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func sample() {
        guard !inFlight else { return }
        inFlight = true
        let selfPID = ProcessInfo.processInfo.processIdentifier
        Task.detached(priority: .utility) { [weak self] in
            let rows = TopCPUAppsSampler.read()
            let gui = await MainActor.run { NSWorkspace.shared.runningApplications }
            let mapped = TopCPUAppsSampler.aggregate(rows: rows, guiApps: gui, excludingPID: selfPID)
            await MainActor.run {
                self?.inFlight = false
                self?.model.topCPUApps = mapped
                self?.model.rebuildActivityFeed()
            }
        }
    }
}

enum TopCPUAppsSampler {
    struct RawRow {
        var pid: Int
        var cpu: Double
        var rssKB: Double
        var comm: String
    }

    static func read() -> [RawRow] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-eo", "pid=,pcpu=,rss=,comm="]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return []
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let text = String(data: data, encoding: .utf8) else { return [] }
        var rows: [RawRow] = []
        for line in text.split(separator: "\n") {
            let parts = line.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            guard parts.count >= 4,
                  let pid = Int(parts[0]),
                  let cpu = Double(parts[1]),
                  let rss = Double(parts[2]) else { continue }
            let comm = parts.dropFirst(3).joined(separator: " ")
            if cpu <= 0.05 { continue }
            rows.append(RawRow(pid: pid, cpu: cpu, rssKB: rss, comm: comm))
        }
        return rows
    }

    static func aggregate(rows: [RawRow], guiApps: [NSRunningApplication], excludingPID: Int32) -> [TopCPUApp] {
        var byPID: [Int: NSRunningApplication] = [:]
        for app in guiApps where app.activationPolicy == .regular {
            byPID[Int(app.processIdentifier)] = app
        }

        struct Bucket {
            var pid: Int
            var name: String
            var bundleID: String?
            var cpu: Double
            var memoryMB: Double
            var isGUI: Bool
        }

        var buckets: [String: Bucket] = [:]
        for row in rows where row.pid != Int(excludingPID) {
            if let app = byPID[row.pid] {
                let key = app.bundleIdentifier ?? "pid-\(row.pid)"
                let name = app.localizedName ?? URL(fileURLWithPath: row.comm).lastPathComponent
                if name.localizedCaseInsensitiveContains("Notchi") { continue }
                var bucket = buckets[key] ?? Bucket(
                    pid: row.pid,
                    name: name,
                    bundleID: app.bundleIdentifier,
                    cpu: 0,
                    memoryMB: 0,
                    isGUI: true
                )
                bucket.cpu += row.cpu
                bucket.memoryMB += row.rssKB / 1024
                if row.cpu > (buckets[key]?.cpu ?? 0) { bucket.pid = row.pid }
                buckets[key] = bucket
            } else {
                // Keep major non-daemon helpers that still show meaningful CPU.
                let base = URL(fileURLWithPath: row.comm).lastPathComponent
                if base.hasPrefix(".") || base.hasSuffix("d") || base == "kernel_task" { continue }
                if row.cpu < 8 { continue }
                let key = "proc-\(base)"
                var bucket = buckets[key] ?? Bucket(
                    pid: row.pid,
                    name: base,
                    bundleID: nil,
                    cpu: 0,
                    memoryMB: 0,
                    isGUI: false
                )
                bucket.cpu += row.cpu
                bucket.memoryMB += row.rssKB / 1024
                buckets[key] = bucket
            }
        }

        return buckets.values
            .filter { $0.isGUI || $0.cpu >= 12 }
            .sorted { $0.cpu > $1.cpu }
            .prefix(8)
            .map {
                TopCPUApp(
                    id: $0.pid,
                    name: $0.name,
                    bundleIdentifier: $0.bundleID,
                    cpuPercent: $0.cpu,
                    memoryMB: $0.memoryMB,
                    isGUI: $0.isGUI
                )
            }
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

// MARK: - AI agents

@MainActor
final class AIAgentsMonitor {
    unowned let model: AppModel
    private var timer: Timer?
    private var processStarts: [String: Date] = [:]
    private var inFlight = false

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
        Task.detached(priority: .utility) { [weak self] in
            let detections = AIAgentDetector.detect(guiApps: gui)
            let enriched = detections.map { detection -> AIAgentStatus in
                let telemetry = AITokenTelemetry.read(for: detection.id)
                let working = detection.running && (telemetry.activeRecently || detection.cpuPercent > 3 || detection.forceActive)
                let state: String
                if working && telemetry.thinking {
                    state = "Thinking"
                } else if working {
                    state = detection.cpuPercent > 12 ? "Active" : "Running"
                } else if detection.running {
                    state = "Idle"
                } else {
                    state = "Offline"
                }
                return AIAgentStatus(
                    id: detection.id,
                    name: detection.name,
                    symbol: detection.symbol,
                    state: state,
                    activity: telemetry.activity.isEmpty ? detection.activity : telemetry.activity,
                    detail: working ? "Live session" : (detection.running ? "Idle" : "Not running"),
                    inputTokens: telemetry.inputTokens,
                    outputTokens: telemetry.outputTokens,
                    totalTokens: telemetry.totalTokens,
                    tokenTelemetryAvailable: telemetry.available,
                    cpuPercent: detection.cpuPercent,
                    memoryMB: detection.memoryMB,
                    bundleIdentifier: detection.bundleIdentifier,
                    working: working,
                    started: nil
                )
            }
            await MainActor.run {
                guard let self else { return }
                self.inFlight = false
                var next = enriched.filter { $0.working || ($0.state != "Offline" && $0.cpuPercent > 0.5) || $0.tokenTelemetryAvailable }
                // Keep recently finished agents briefly visible via coding bridge.
                for index in next.indices {
                    if next[index].working {
                        if self.processStarts[next[index].id] == nil {
                            self.processStarts[next[index].id] = Date()
                        }
                        next[index].started = self.processStarts[next[index].id]
                    }
                }
                self.model.aiAgents = next.sorted { lhs, rhs in
                    if lhs.working != rhs.working { return lhs.working && !rhs.working }
                    return lhs.cpuPercent > rhs.cpuPercent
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
}

enum AIAgentDetector {
    private static let catalog: [(id: String, name: String, symbol: String, bundles: [String], processNames: [String])] = [
        ("cursor", "Cursor", "chevron.left.forwardslash.chevron.right", ["com.todesktop.230313mzl4w4u92", "com.cursor.Cursor"], ["Cursor", "cursor"]),
        ("grok", "Grok", "sparkles", ["ai.x.grok", "com.xai.grok", "com.x.grok"], ["Grok", "Grok Bot", "grok"]),
        ("claude", "Claude", "brain", ["com.anthropic.claudefordesktop", "com.anthropic.claude"], ["Claude", "claude"]),
        ("codex", "Codex", "terminal", ["com.openai.codex"], ["codex", "Codex"]),
        ("chatgpt", "ChatGPT", "bubble.left.and.bubble.right", ["com.openai.chat"], ["ChatGPT"]),
        ("ollama", "Ollama", "circle.hexagongrid.fill", ["com.ollama.ollama"], ["ollama", "Ollama"])
    ]

    static func detect(guiApps: [NSRunningApplication]) -> [AIDetection] {
        let cpuRows = TopCPUAppsSampler.read()
        var cpuByPID: [Int: (cpu: Double, rss: Double)] = [:]
        for row in cpuRows {
            cpuByPID[row.pid] = (row.cpu, row.rssKB / 1024)
        }

        let processHits = ProcessList.aiMatches()
        var results: [AIDetection] = []

        for entry in catalog {
            let apps = guiApps.filter { app in
                let bundle = app.bundleIdentifier ?? ""
                let name = app.localizedName ?? ""
                if entry.bundles.contains(where: { bundle.localizedCaseInsensitiveContains($0) || $0.localizedCaseInsensitiveContains(bundle) }) {
                    return true
                }
                return entry.processNames.contains { name.localizedCaseInsensitiveContains($0) }
            }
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
                    bundleIdentifier: entry.bundles.first
                ))
                continue
            }

            var cpu = 0.0
            var memory = 0.0
            var bundleID = apps.first?.bundleIdentifier
            for app in apps {
                let pid = Int(app.processIdentifier)
                if let stats = cpuByPID[pid] {
                    cpu += stats.cpu
                    memory += stats.rss
                }
                bundleID = app.bundleIdentifier ?? bundleID
            }
            if let proc {
                // Prefer process name path CPU if GUI PID missing.
                if cpu < 0.1 {
                    cpu = max(cpu, 1)
                }
                _ = proc
            }

            let activity: String
            if entry.id == "cursor" {
                activity = "Coding agent"
            } else if entry.id == "claude" {
                activity = "Claude session"
            } else if entry.id == "codex" {
                activity = "Codex CLI"
            } else if entry.id == "grok" {
                activity = "Grok session"
            } else if entry.id == "ollama" {
                activity = "Local model"
            } else {
                activity = "Chat session"
            }

            results.append(AIDetection(
                id: entry.id,
                name: entry.name,
                symbol: entry.symbol,
                running: true,
                forceActive: proc != nil,
                activity: activity,
                cpuPercent: cpu,
                memoryMB: memory,
                bundleIdentifier: bundleID
            ))
        }
        return results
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

extension ProcessList {
    static func aiMatches() -> [ListedProcess] {
        let count = 4096
        var pids = [pid_t](repeating: 0, count: count)
        let bytes = proc_listpids(1, 0, &pids, Int32(count * MemoryLayout<pid_t>.size))
        let available = max(0, Int(bytes) / MemoryLayout<pid_t>.size)
        var found: [ListedProcess] = []
        for index in 0..<available {
            let pid = pids[index]
            if pid == 0 { continue }
            var path = [CChar](repeating: 0, count: 1024)
            let length = proc_pidpath(pid, &path, UInt32(path.count))
            if length <= 0 { continue }
            let full = String(cString: path)
            let base = URL(fileURLWithPath: full).lastPathComponent.lowercased()
            if base == "claude" || full.contains("/.claude/") {
                found.append(ListedProcess(id: "claude", name: "Claude"))
            } else if base == "codex" || full.contains("/.codex/") {
                found.append(ListedProcess(id: "codex", name: "Codex"))
            } else if base.contains("cursor") || full.lowercased().contains("cursor") {
                found.append(ListedProcess(id: "cursor", name: "Cursor"))
            } else if base.contains("ollama") {
                found.append(ListedProcess(id: "ollama", name: "Ollama"))
            } else if base.contains("grok") {
                found.append(ListedProcess(id: "grok", name: "Grok"))
            }
        }
        var unique: [ListedProcess] = []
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
            app.activate()
            return
        }
        if let bundleIdentifier, let app = apps.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            app.activate()
        }
    }

    static func quit(bundleIdentifier: String?, pid: Int?) {
        let apps = NSWorkspace.shared.runningApplications
        if let pid, let app = apps.first(where: { Int($0.processIdentifier) == pid }) {
            app.terminate()
            return
        }
        if let bundleIdentifier, let app = apps.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            app.terminate()
        }
    }
}
