import AppKit
import Darwin
import Foundation

// MARK: - Scope & summary models

enum AppUsageScope: String, CaseIterable, Identifiable, Equatable {
    case live
    case day24h
    case week7d

    var id: String { rawValue }

    var title: String {
        switch self {
        case .live: return "Live"
        case .day24h: return "24h"
        case .week7d: return "7d"
        }
    }
}

struct AppUsageHourlyBucket: Codable, Equatable {
    var activeSeconds: Double = 0
    var runningSeconds: Double = 0
    var peakMemoryMB: Double = 0
    var energyScoreSum: Double = 0
    var energySampleCount: Int = 0

    var avgEnergyScore: Double {
        guard energySampleCount > 0 else { return 0 }
        return energyScoreSum / Double(energySampleCount)
    }

    mutating func merge(_ other: AppUsageHourlyBucket) {
        activeSeconds += other.activeSeconds
        runningSeconds += other.runningSeconds
        peakMemoryMB = max(peakMemoryMB, other.peakMemoryMB)
        energyScoreSum += other.energyScoreSum
        energySampleCount += other.energySampleCount
    }
}

struct AppUsageAppRecord: Codable, Equatable {
    var name: String
    var bundleIdentifier: String?
    var iconPath: String?
    var category: String
    var buckets: [String: AppUsageHourlyBucket]
}

struct AppUsageStorePayload: Codable, Equatable {
    var version: Int = 1
    var apps: [String: AppUsageAppRecord] = [:]
}

struct AppUsageHourPoint: Identifiable, Equatable {
    var id: Int { hour }
    var hour: Int
    var activeSeconds: Double
    var category: AppCategory
}

struct AppUsageDayPoint: Identifiable, Equatable {
    var id: String { dayKey }
    var dayKey: String
    var weekdayLabel: String
    var date: Date
    var secondsByCategory: [AppCategory: Double]

    var totalSeconds: Double { secondsByCategory.values.reduce(0, +) }
}

/// Category share slice. Stored as an array of structs so snapshot Equatable can synthesize
/// (Swift does not treat arrays of tuples as Equatable).
struct CategoryDuration: Equatable, Identifiable {
    var id: String { category.rawValue }
    var category: AppCategory
    var percent: Double
}

struct AppUsageSummaryRow: Identifiable, Equatable {
    var id: String
    var name: String
    var bundleIdentifier: String?
    var iconPath: String?
    var category: AppCategory
    var activeSeconds: Double
    var runningSeconds: Double
    var peakMemoryMB: Double
    var avgEnergyScore: Double
    var sharePercent: Double
    var isLive: Bool
    var sessionUptimeSeconds: Double
    var primaryPID: Int?
    var cpuPercent: Double
    var memoryMB: Double

    var energyTier: EnergyTier {
        EnergyTier.from(score: max(avgEnergyScore, EnergyMetrics.impactScore(cpuPercent: cpuPercent, memoryMB: memoryMB)))
    }

    var displaySeconds: Double {
        max(activeSeconds, runningSeconds, sessionUptimeSeconds)
    }
}

struct AppUsageLiveSnapshot: Equatable {
    var rows: [AppUsageSummaryRow] = []
    var totalRunningSeconds: Double = 0
}

struct AppUsageDaySnapshot: Equatable {
    var rows: [AppUsageSummaryRow] = []
    var hourly: [AppUsageHourPoint] = []
    var totalActiveSeconds: Double = 0
    var totalRunningSeconds: Double = 0
    var topCategoryShare: [CategoryDuration] = []
}

struct AppUsageWeekSnapshot: Equatable {
    var rows: [AppUsageSummaryRow] = []
    var daily: [AppUsageDayPoint] = []
    var totalActiveSeconds: Double = 0
    var totalRunningSeconds: Double = 0
    var topCategoryShare: [CategoryDuration] = []
}

// MARK: - Duration formatting

enum AppUsageFormat {
    static func duration(_ seconds: Double, compact: Bool = true) -> String {
        let total = max(0, Int(seconds.rounded()))
        let h = total / 3600
        let m = (total % 3600) / 60
        if h > 0 {
            if compact, m == 0 { return "\(h)h" }
            return "\(h)h \(m)m"
        }
        if m > 0 { return "\(m)m" }
        let s = total % 60
        if s > 0 { return "\(s)s" }
        return "0m"
    }

    static func dailyAverage(totalSeconds: Double, days: Double = 7) -> String {
        let avgHours = (totalSeconds / max(days, 1)) / 3600
        if avgHours >= 10 {
            return String(format: "%.0fh/d", avgHours)
        }
        if avgHours >= 1 {
            return String(format: "%.1fh/d", avgHours)
        }
        let minutes = Int((avgHours * 60).rounded())
        return "\(max(1, minutes))m/d"
    }
}

// MARK: - Tracker

/// Lightweight, thread-safe hourly app runtime store (last 7 days / 168 hours).
@MainActor
final class AppUsageTracker {
    unowned let model: AppModel

    private let lock = NSLock()
    private var store = AppUsageStorePayload()
    private var lastTickAt: Date?
    private var flushTimer: Timer?
    private var dirty = false
    private var seededKeys = Set<String>()
    private var sessionStartByKey: [String: Date] = [:]
    private let fileURL: URL
    private let queue = DispatchQueue(label: "com.notchi.app-usage", qos: .utility)

    private static let keepHours = 168
    private static let flushInterval: TimeInterval = 30

    init(model: AppModel) {
        self.model = model
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        let folder = support.appendingPathComponent("Notchi", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("app-usage-v1.json")
    }

    func start() {
        loadFromDisk()
        seedRunningAppsFromLaunchDates()
        lastTickAt = Date()
        flushTimer?.invalidate()
        flushTimer = Timer.scheduledTimer(withTimeInterval: Self.flushInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.flushIfNeeded() }
        }
        publishSnapshots()
    }

    func stop() {
        flushTimer?.invalidate()
        flushTimer = nil
        flush(force: true)
    }

    /// Called from the live Darwin sampler with the current aggregated app list.
    func tick(apps: [TopCPUApp], frontmostBundle: String?, frontmostName: String?, elapsed: TimeInterval) {
        let dt = min(max(elapsed, 0.5), 8.0)
        let hourKey = Self.hourKey(for: Date())
        let frontKey = identityKey(bundleIdentifier: frontmostBundle, name: frontmostName)

        lock.lock()
        for app in apps {
            let key = identityKey(bundleIdentifier: app.bundleIdentifier, name: app.name)
            ensureRecordLocked(
                key: key,
                name: app.name,
                bundleIdentifier: app.bundleIdentifier,
                category: app.category
            )
            if sessionStartByKey[key] == nil {
                let launch = NSWorkspace.shared.runningApplications.first(where: { running in
                    if let bundle = app.bundleIdentifier, running.bundleIdentifier == bundle { return true }
                    return (running.localizedName ?? "").localizedCaseInsensitiveCompare(app.name) == .orderedSame
                })?.launchDate
                let cutoff = Date().addingTimeInterval(-86_400)
                sessionStartByKey[key] = max(launch ?? Date(), cutoff)
            }
            var record = store.apps[key]!
            var bucket = record.buckets[hourKey] ?? AppUsageHourlyBucket()
            bucket.runningSeconds += dt
            if key == frontKey {
                bucket.activeSeconds += dt
            }
            bucket.peakMemoryMB = max(bucket.peakMemoryMB, app.memoryMB)
            let energy = max(app.smoothedEnergyImpact, app.energyImpactScore)
            bucket.energyScoreSum += energy
            bucket.energySampleCount += 1
            record.buckets[hourKey] = bucket
            record.name = app.name
            if let bundle = app.bundleIdentifier { record.bundleIdentifier = bundle }
            record.category = app.category.rawValue
            if record.iconPath == nil {
                record.iconPath = resolveIconPath(bundleIdentifier: app.bundleIdentifier, name: app.name)
            }
            store.apps[key] = record
            dirty = true
        }
        pruneLocked()
        lock.unlock()

        lastTickAt = Date()
        publishSnapshots()
    }

    func summaryForAI(name: String, bundleIdentifier: String?) -> (today: Double, week: Double) {
        let key = identityKey(bundleIdentifier: bundleIdentifier, name: name)
        lock.lock()
        defer { lock.unlock() }
        guard let record = store.apps[key] else {
            // Fuzzy match by name for AI daemons without a stable bundle.
            if let fuzzy = store.apps.first(where: { $0.value.name.localizedCaseInsensitiveCompare(name) == .orderedSame })?.value {
                return (sumSeconds(fuzzy, hours: 24).running, sumSeconds(fuzzy, hours: 168).running)
            }
            return (0, 0)
        }
        return (sumSeconds(record, hours: 24).running, sumSeconds(record, hours: 168).running)
    }

    // MARK: - Seeding

    private func seedRunningAppsFromLaunchDates() {
        let now = Date()
        let cutoff = now.addingTimeInterval(-86_400)
        let front = NSWorkspace.shared.frontmostApplication
        let frontKey = identityKey(bundleIdentifier: front?.bundleIdentifier, name: front?.localizedName)

        for app in NSWorkspace.shared.runningApplications {
            let name = app.localizedName ?? ""
            guard !name.isEmpty else { continue }
            guard AppNoiseFilter.shouldSample(
                name: name,
                bundleIdentifier: app.bundleIdentifier,
                activationPolicy: app.activationPolicy
            ) else { continue }
            if AppNoiseFilter.isHelperProcess(name: name, bundleIdentifier: app.bundleIdentifier),
               !AppNoiseFilter.isKnownAIDaemon(name: name, bundleIdentifier: app.bundleIdentifier) {
                continue
            }
            if app.activationPolicy != .regular,
               !AppNoiseFilter.isKnownAIDaemon(name: name, bundleIdentifier: app.bundleIdentifier) {
                continue
            }

            let display = AppFamily.displayName(from: name)
            let key = identityKey(bundleIdentifier: app.bundleIdentifier, name: display)
            guard !seededKeys.contains(key) else { continue }

            let launch = app.launchDate ?? Self.processStartDate(pid: Int(app.processIdentifier)) ?? now
            let sessionStart = max(launch, cutoff)
            let uptime = max(0, now.timeIntervalSince(sessionStart))
            guard uptime > 15 else {
                seededKeys.insert(key)
                sessionStartByKey[key] = sessionStart
                continue
            }

            lock.lock()
            let category = AppCategory.classify(name: display, bundleIdentifier: app.bundleIdentifier)
            ensureRecordLocked(
                key: key,
                name: display,
                bundleIdentifier: app.bundleIdentifier,
                category: category
            )
            var record = store.apps[key]!
            let existing24 = sumSeconds(record, hours: 24).running
            // Only seed when this app has no meaningful recorded runtime yet.
            if existing24 < 30 {
                distributeSeedLocked(
                    into: &record,
                    totalSeconds: uptime,
                    activeFraction: key == frontKey ? 0.55 : 0.18,
                    now: now
                )
                store.apps[key] = record
                dirty = true
            }
            sessionStartByKey[key] = sessionStart
            seededKeys.insert(key)
            lock.unlock()
        }

        if dirty {
            flush(force: true)
        }
    }

    private func distributeSeedLocked(
        into record: inout AppUsageAppRecord,
        totalSeconds: Double,
        activeFraction: Double,
        now: Date
    ) {
        let hours = max(1, Int(ceil(totalSeconds / 3600)))
        let perHour = totalSeconds / Double(hours)
        let activePerHour = perHour * min(1, max(0, activeFraction))
        for offset in 0..<hours {
            guard let date = Calendar.current.date(byAdding: .hour, value: -offset, to: now) else { continue }
            let key = Self.hourKey(for: date)
            var bucket = record.buckets[key] ?? AppUsageHourlyBucket()
            let remainingCap = 3600 - bucket.runningSeconds
            guard remainingCap > 1 else { continue }
            let addRun = min(perHour, remainingCap)
            let addActive = min(activePerHour, addRun)
            bucket.runningSeconds += addRun
            bucket.activeSeconds += addActive
            record.buckets[key] = bucket
        }
    }

    // MARK: - Snapshots

    private func publishSnapshots() {
        let liveApps = model.topCPUApps
        let aiAgents = model.aiAgents

        lock.lock()
        let payload = store
        let sessions = sessionStartByKey
        lock.unlock()

        let live = buildLive(apps: liveApps, sessions: sessions)
        let day = buildDay(payload: payload, liveApps: liveApps, sessions: sessions)
        let week = buildWeek(payload: payload, liveApps: liveApps, sessions: sessions)

        model.appUsageLive = live
        model.appUsage24h = day
        model.appUsage7d = week
        model.appUsageRevision &+= 1

        // Attach AI runtime overlays without forcing another AI scan.
        if !aiAgents.isEmpty {
            var overlays: [String: (Double, Double)] = [:]
            for agent in aiAgents {
                overlays[agent.id] = summaryForAI(name: agent.name, bundleIdentifier: agent.bundleIdentifier)
            }
            model.aiRuntimeOverlays = overlays
        }
    }

    private func buildLive(apps: [TopCPUApp], sessions: [String: Date]) -> AppUsageLiveSnapshot {
        let now = Date()
        var rows: [AppUsageSummaryRow] = []
        var total: Double = 0
        for app in apps.prefix(20) {
            let key = identityKey(bundleIdentifier: app.bundleIdentifier, name: app.name)
            let session = sessions[key].map { max(0, now.timeIntervalSince($0)) } ?? 0
            total += session
            rows.append(AppUsageSummaryRow(
                id: key,
                name: app.name,
                bundleIdentifier: app.bundleIdentifier,
                iconPath: resolveIconPath(bundleIdentifier: app.bundleIdentifier, name: app.name),
                category: app.category,
                activeSeconds: session,
                runningSeconds: session,
                peakMemoryMB: app.memoryMB,
                avgEnergyScore: app.smoothedEnergyImpact,
                sharePercent: 0,
                isLive: true,
                sessionUptimeSeconds: session,
                primaryPID: app.primaryPID,
                cpuPercent: app.cpuPercent,
                memoryMB: app.memoryMB
            ))
        }
        let denom = max(total, 1)
        for index in rows.indices {
            rows[index].sharePercent = rows[index].sessionUptimeSeconds / denom * 100
        }
        return AppUsageLiveSnapshot(rows: rows, totalRunningSeconds: total)
    }

    private func buildDay(
        payload: AppUsageStorePayload,
        liveApps: [TopCPUApp],
        sessions: [String: Date]
    ) -> AppUsageDaySnapshot {
        let liveMap = Dictionary(uniqueKeysWithValues: liveApps.map {
            (identityKey(bundleIdentifier: $0.bundleIdentifier, name: $0.name), $0)
        })
        var rows: [AppUsageSummaryRow] = []
        var categoryTotals: [AppCategory: Double] = [:]
        var hourlyBuckets: [Int: (seconds: Double, category: AppCategory)] = [:]
        var totalActive = 0.0
        var totalRunning = 0.0
        let now = Date()

        for (key, record) in payload.apps {
            let sums = sumSeconds(record, hours: 24)
            guard sums.running > 5 || sums.active > 5 else { continue }
            let category = AppCategory(rawValue: record.category) ?? .systemOther
            totalActive += sums.active
            totalRunning += sums.running
            categoryTotals[category, default: 0] += sums.running

            let live = liveMap[key]
            let session = sessions[key].map { max(0, now.timeIntervalSince($0)) } ?? 0
            rows.append(AppUsageSummaryRow(
                id: key,
                name: record.name,
                bundleIdentifier: record.bundleIdentifier,
                iconPath: record.iconPath,
                category: category,
                activeSeconds: sums.active,
                runningSeconds: sums.running,
                peakMemoryMB: max(sums.peakMemory, live?.memoryMB ?? 0),
                avgEnergyScore: sums.avgEnergy,
                sharePercent: 0,
                isLive: live != nil,
                sessionUptimeSeconds: session,
                primaryPID: live?.primaryPID,
                cpuPercent: live?.cpuPercent ?? 0,
                memoryMB: live?.memoryMB ?? sums.peakMemory
            ))

            for (hourString, bucket) in record.buckets {
                guard let hourDate = Self.date(fromHourKey: hourString),
                      now.timeIntervalSince(hourDate) <= 86_400 else { continue }
                let hour = Calendar.current.component(.hour, from: hourDate)
                let existing = hourlyBuckets[hour]
                let seconds = bucket.runningSeconds
                if let existing {
                    if seconds >= existing.seconds {
                        hourlyBuckets[hour] = (existing.seconds + seconds, category)
                    } else {
                        hourlyBuckets[hour] = (existing.seconds + seconds, existing.category)
                    }
                } else {
                    hourlyBuckets[hour] = (seconds, category)
                }
            }
        }

        rows.sort { $0.runningSeconds > $1.runningSeconds }
        let denom = max(totalRunning, 1)
        for index in rows.indices {
            rows[index].sharePercent = rows[index].runningSeconds / denom * 100
        }

        let hourly = (0..<24).map { hour -> AppUsageHourPoint in
            let entry = hourlyBuckets[hour]
            return AppUsageHourPoint(
                hour: hour,
                activeSeconds: entry?.seconds ?? 0,
                category: entry?.category ?? .systemOther
            )
        }

        let share = categoryTotals
            .map { CategoryDuration(category: $0.key, percent: $0.value / denom * 100) }
            .sorted { $0.percent > $1.percent }

        return AppUsageDaySnapshot(
            rows: Array(rows.prefix(12)),
            hourly: hourly,
            totalActiveSeconds: totalActive,
            totalRunningSeconds: totalRunning,
            topCategoryShare: share
        )
    }

    private func buildWeek(
        payload: AppUsageStorePayload,
        liveApps: [TopCPUApp],
        sessions: [String: Date]
    ) -> AppUsageWeekSnapshot {
        let liveMap = Dictionary(uniqueKeysWithValues: liveApps.map {
            (identityKey(bundleIdentifier: $0.bundleIdentifier, name: $0.name), $0)
        })
        var rows: [AppUsageSummaryRow] = []
        var categoryTotals: [AppCategory: Double] = [:]
        var totalActive = 0.0
        var totalRunning = 0.0
        let now = Date()
        let cal = Calendar.current

        // Build Mon–Sun window ending today.
        var dayPoints: [AppUsageDayPoint] = []
        for offset in (0..<7).reversed() {
            guard let day = cal.date(byAdding: .day, value: -offset, to: cal.startOfDay(for: now)) else { continue }
            let labelFormatter = DateFormatter()
            labelFormatter.locale = Locale(identifier: "en_US_POSIX")
            labelFormatter.dateFormat = "EEE"
            dayPoints.append(AppUsageDayPoint(
                dayKey: Self.dayKey(for: day),
                weekdayLabel: labelFormatter.string(from: day),
                date: day,
                secondsByCategory: [:]
            ))
        }
        var dayIndex = Dictionary(uniqueKeysWithValues: dayPoints.enumerated().map { ($1.dayKey, $0) })

        for (key, record) in payload.apps {
            let sums = sumSeconds(record, hours: 168)
            guard sums.running > 30 || sums.active > 30 else { continue }
            let category = AppCategory(rawValue: record.category) ?? .systemOther
            totalActive += sums.active
            totalRunning += sums.running
            categoryTotals[category, default: 0] += sums.running

            let live = liveMap[key]
            let session = sessions[key].map { max(0, now.timeIntervalSince($0)) } ?? 0
            rows.append(AppUsageSummaryRow(
                id: key,
                name: record.name,
                bundleIdentifier: record.bundleIdentifier,
                iconPath: record.iconPath,
                category: category,
                activeSeconds: sums.active,
                runningSeconds: sums.running,
                peakMemoryMB: max(sums.peakMemory, live?.memoryMB ?? 0),
                avgEnergyScore: sums.avgEnergy,
                sharePercent: 0,
                isLive: live != nil,
                sessionUptimeSeconds: session,
                primaryPID: live?.primaryPID,
                cpuPercent: live?.cpuPercent ?? 0,
                memoryMB: live?.memoryMB ?? sums.peakMemory
            ))

            for (hourString, bucket) in record.buckets {
                guard let hourDate = Self.date(fromHourKey: hourString),
                      now.timeIntervalSince(hourDate) <= 86_400 * 7 else { continue }
                let dayKey = Self.dayKey(for: hourDate)
                guard let index = dayIndex[dayKey] else { continue }
                var point = dayPoints[index]
                point.secondsByCategory[category, default: 0] += bucket.runningSeconds
                dayPoints[index] = point
            }
        }

        rows.sort { $0.runningSeconds > $1.runningSeconds }
        let denom = max(totalRunning, 1)
        for index in rows.indices {
            rows[index].sharePercent = rows[index].runningSeconds / denom * 100
        }

        let share = categoryTotals
            .map { CategoryDuration(category: $0.key, percent: $0.value / denom * 100) }
            .sorted { $0.percent > $1.percent }

        return AppUsageWeekSnapshot(
            rows: Array(rows.prefix(12)),
            daily: dayPoints,
            totalActiveSeconds: totalActive,
            totalRunningSeconds: totalRunning,
            topCategoryShare: share
        )
    }

    // MARK: - Persistence helpers

    private func loadFromDisk() {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(AppUsageStorePayload.self, from: data) else {
            store = AppUsageStorePayload()
            return
        }
        lock.lock()
        store = decoded
        pruneLocked()
        lock.unlock()
    }

    private func flushIfNeeded() {
        flush(force: false)
    }

    private func flush(force: Bool) {
        lock.lock()
        guard dirty || force else {
            lock.unlock()
            return
        }
        let snapshot = store
        dirty = false
        lock.unlock()

        let url = fileURL
        queue.async {
            guard let data = try? JSONEncoder().encode(snapshot) else { return }
            try? data.write(to: url, options: [.atomic])
        }
    }

    private func ensureRecordLocked(
        key: String,
        name: String,
        bundleIdentifier: String?,
        category: AppCategory
    ) {
        if store.apps[key] == nil {
            store.apps[key] = AppUsageAppRecord(
                name: name,
                bundleIdentifier: bundleIdentifier,
                iconPath: resolveIconPath(bundleIdentifier: bundleIdentifier, name: name),
                category: category.rawValue,
                buckets: [:]
            )
        }
    }

    private func pruneLocked() {
        let cutoff = Date().addingTimeInterval(-TimeInterval(Self.keepHours) * 3600)
        let cutoffKey = Self.hourKey(for: cutoff)
        for key in store.apps.keys {
            guard var record = store.apps[key] else { continue }
            record.buckets = record.buckets.filter { $0.key >= cutoffKey }
            if record.buckets.isEmpty {
                store.apps.removeValue(forKey: key)
            } else {
                store.apps[key] = record
            }
        }
    }

    private func sumSeconds(_ record: AppUsageAppRecord, hours: Int) -> (
        active: Double,
        running: Double,
        peakMemory: Double,
        avgEnergy: Double
    ) {
        let cutoff = Date().addingTimeInterval(-TimeInterval(hours) * 3600)
        let cutoffKey = Self.hourKey(for: cutoff)
        var active = 0.0
        var running = 0.0
        var peak = 0.0
        var energySum = 0.0
        var energyCount = 0
        for (key, bucket) in record.buckets where key >= cutoffKey {
            active += bucket.activeSeconds
            running += bucket.runningSeconds
            peak = max(peak, bucket.peakMemoryMB)
            energySum += bucket.energyScoreSum
            energyCount += bucket.energySampleCount
        }
        let avg = energyCount > 0 ? energySum / Double(energyCount) : 0
        return (active, running, peak, avg)
    }

    private func identityKey(bundleIdentifier: String?, name: String?) -> String {
        if let bundle = bundleIdentifier?.trimmingCharacters(in: .whitespacesAndNewlines), !bundle.isEmpty {
            return AppFamily.key(name: name ?? "", bundleIdentifier: bundle)
        }
        let display = AppFamily.displayName(from: name ?? "App")
        return display.lowercased()
    }

    private func resolveIconPath(bundleIdentifier: String?, name: String?) -> String? {
        if let bundleIdentifier,
           let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return url.path
        }
        if let name,
           let app = NSWorkspace.shared.runningApplications.first(where: {
               ($0.localizedName ?? "").localizedCaseInsensitiveCompare(name) == .orderedSame
           }),
           let url = app.bundleURL {
            return url.path
        }
        return nil
    }

    static func hourKey(for date: Date) -> String {
        let interval = Int(date.timeIntervalSince1970)
        let hour = interval - (interval % 3600)
        return String(hour)
    }

    static func date(fromHourKey key: String) -> Date? {
        guard let value = TimeInterval(key) else { return nil }
        return Date(timeIntervalSince1970: value)
    }

    static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// Darwin fallback when `NSRunningApplication.launchDate` is unavailable.
    /// Uses PROC_PIDTBSDINFO (3). On 64-bit Darwin, `pbi_start.tv_sec` is at byte offset 248.
    static func processStartDate(pid: Int) -> Date? {
        var buffer = [UInt8](repeating: 0, count: 512)
        let result = buffer.withUnsafeMutableBytes { raw -> Int32 in
            guard let base = raw.baseAddress else { return 0 }
            return proc_pidinfo(Int32(pid), 3, 0, base, Int32(raw.count))
        }
        let offset = 248
        guard result > offset + 8 else { return nil }
        let sec = buffer[offset..<(offset + 8)].withUnsafeBytes { raw -> UInt64 in
            var value: UInt64 = 0
            memcpy(&value, raw.baseAddress, 8)
            return value
        }
        // Reasonable Unix-time window (2001…2096).
        guard sec > 1_000_000_000, sec < 4_000_000_000 else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(sec))
    }
}

// MARK: - Icon lookup via stored path

extension AppIconLookup {
    static func image(iconPath: String?, bundleIdentifier: String?, pid: Int? = nil, name: String? = nil) -> NSImage? {
        if let iconPath, !iconPath.isEmpty, FileManager.default.fileExists(atPath: iconPath) {
            return NSWorkspace.shared.icon(forFile: iconPath)
        }
        return image(bundleIdentifier: bundleIdentifier, pid: pid, name: name)
    }
}
