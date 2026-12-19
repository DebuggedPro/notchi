import AppKit
import Foundation
import NotchCore

enum BuildInfo {
    static let version = "1.0.0"
    static let build = "1"
    static let featureTarget = "Notchi 1.0 · CPU Icon Ring Grid v0.1.14"
    static let unofficial = "Notchi for macOS and iOS."
}

/// How a per-app window / browser profile was discovered for the CPU inspector.
enum WindowProfileSource: String, Equatable {
    case browserScript
    case axWindow
}

/// One open window or browser profile that can be focused / closed independently.
struct AppWindowProfile: Identifiable, Equatable {
    let id: String
    let title: String
    let profileName: String?
    let tabCount: Int?
    let pid: pid_t
    let windowIndex: Int
    let browserAppName: String?
    let source: WindowProfileSource
    /// Exact AX title used for raise / close matching when `source == .axWindow`.
    let windowTitleMatch: String?
}

/// Where an active conversation / focus target was discovered.
enum ConversationSourceKind: String, Equatable {
    case axWindow
    case browserTab
    case localSession
    case ollamaModel
    case runningApp
}

/// Live conversation / window / tab that the user can jump into with one click.
struct ActiveConversation: Identifiable, Equatable {
    let id: String
    let appName: String
    let bundleIdentifier: String?
    let pid: pid_t?
    let title: String
    let summary: String
    let statusBadge: String
    let sourceKind: ConversationSourceKind
    let windowTitleMatch: String?
    let browserAppName: String?
    let browserWindowIndex: Int?
    let browserTabIndex: Int?
    let deepLinkURL: String?
    let lastActivityAt: Date?
}

enum AppearanceKind: String, Codable, CaseIterable, Identifiable {
    case liquidGlass
    case matteBlack
    case light

    var id: String { rawValue }
    var title: String {
        switch self {
        case .liquidGlass: return "Liquid Glass"
        case .matteBlack: return "Matte Black"
        case .light: return "Light"
        }
    }

    /// Primary notch chrome choices (Clear iOS Liquid Glass / Matte Black).
    static var notchChoices: [AppearanceKind] { [.liquidGlass, .matteBlack] }

    var usesLiquidGlass: Bool {
        switch self {
        case .liquidGlass, .light: return true
        case .matteBlack: return false
        }
    }

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        switch raw {
        case "liquidGlass": self = .liquidGlass
        case "matteBlack", "dark": self = .matteBlack
        case "light": self = .light
        default: self = .liquidGlass
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

enum MediaSourcePreference: String, Codable, CaseIterable, Identifiable {
    case auto, spotify, music
    var id: String { rawValue }
    var title: String {
        switch self {
        case .auto: return "Auto"
        case .spotify: return "Spotify"
        case .music: return "Music"
        }
    }
}

enum HapticStrength: String, Codable, CaseIterable, Identifiable {
    case light, hard
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum CardPosition: String, Codable, CaseIterable, Identifiable {
    case top, center, bottom
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum ClockStyle: String, Codable, CaseIterable, Identifiable {
    case auto, glass, outline
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum WallpaperSource: String, Codable, CaseIterable, Identifiable {
    case desktop, album, abstract
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum LeftSlot: String, Codable, CaseIterable, Identifiable {
    case none, lyrics, output, `repeat`, equalizer
    var id: String { rawValue }
    var title: String {
        switch self {
        case .none: return "None"
        case .lyrics: return "Lyrics"
        case .output: return "Output"
        case .repeat: return "Repeat"
        case .equalizer: return "Equalizer"
        }
    }
    var symbol: String {
        switch self {
        case .none: return "minus"
        case .lyrics: return "quote.bubble"
        case .output: return "airplayaudio"
        case .repeat: return "repeat"
        case .equalizer: return "slider.vertical.3"
        }
    }
}

enum RepeatMode: String, Codable, CaseIterable {
    case off, all, one
    var symbol: String { self == .one ? "repeat.1" : "repeat" }
    var next: RepeatMode {
        switch self {
        case .off: return .all
        case .all: return .one
        case .one: return .off
        }
    }
}

enum PortalEffect: String, Codable, CaseIterable, Identifiable {
    case glass, rainbow, paperPlane, volcano, slide, pop
    var id: String { rawValue }
    var title: String {
        switch self {
        case .glass: return "Glass"
        case .rainbow: return "Rainbow"
        case .paperPlane: return "Paper Plane"
        case .volcano: return "Volcano"
        case .slide: return "Slide"
        case .pop: return "Pop"
        }
    }
}

enum WeatherUnits: String, Codable, CaseIterable, Identifiable {
    case celsius, fahrenheit
    var id: String { rawValue }
    var title: String { self == .celsius ? "°C" : "°F" }
    var queryValue: String { self == .celsius ? "celsius" : "fahrenheit" }
}

enum AutoLockChoice: String, Codable, CaseIterable, Identifiable {
    case never
    case oneMinute
    case fiveMinutes
    case fifteenMinutes
    case oneHour
    var id: String { rawValue }
    var title: String {
        switch self {
        case .never: return "Never"
        case .oneMinute: return "1 minute"
        case .fiveMinutes: return "5 minutes"
        case .fifteenMinutes: return "15 minutes"
        case .oneHour: return "1 hour"
        }
    }
    var seconds: TimeInterval? {
        switch self {
        case .never: return nil
        case .oneMinute: return 60
        case .fiveMinutes: return 300
        case .fifteenMinutes: return 900
        case .oneHour: return 3600
        }
    }
}

enum SettingsPage: String, CaseIterable, Identifiable {
    case general, media, portal, gestures, sensory, battery, focus, weather, lockScreen, face, accessories, license, update, diagnostics
    var id: String { rawValue }
    var title: String {
        switch self {
        case .general: return "General"
        case .media: return "Media"
        case .portal: return "Portal"
        case .gestures: return "Gestures"
        case .sensory: return "Sensory"
        case .battery: return "Battery"
        case .focus: return "Focus"
        case .weather: return "Weather"
        case .lockScreen: return "Lock Screen"
        case .face: return "Face ID"
        case .accessories: return "Accessories"
        case .license: return "License"
        case .update: return "Update"
        case .diagnostics: return "Diagnostics"
        }
    }
    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .media: return "play.fill"
        case .portal: return "iphone"
        case .gestures: return "hand.draw"
        case .sensory: return "speaker.wave.2"
        case .battery: return "bolt"
        case .focus: return "moon"
        case .weather: return "cloud"
        case .lockScreen: return "lock"
        case .face: return "faceid"
        case .accessories: return "airpodspro"
        case .license: return "key"
        case .update: return "arrow.down.circle"
        case .diagnostics: return "stethoscope"
        }
    }
    var overlay: Bool {
        switch self {
        case .sensory, .battery, .focus, .weather, .lockScreen, .face, .accessories: return true
        default: return false
        }
    }
}

/// Primary tabs inside the hardware-connected notch panel.
enum NotchTab: String, CaseIterable, Identifiable {
    case today, activity, ai, media, portal, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "Today"
        case .activity: return "Activity"
        case .ai: return "AI"
        case .media: return "Media"
        case .portal: return "Portal"
        case .settings: return "Settings"
        }
    }

    var shortTitle: String {
        switch self {
        case .today: return "Today"
        case .activity: return "CPU"
        case .ai: return "AI"
        case .media: return "Media"
        case .portal: return "Portal"
        case .settings: return "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .today: return "sun.max.fill"
        case .activity: return "cpu"
        case .ai: return "sparkles"
        case .media: return "music.note"
        case .portal: return "iphone"
        case .settings: return "gearshape"
        }
    }

    /// Settings uses a label-only pill so it does not duplicate the header gear.
    var showsSymbolInTabBar: Bool { self != .settings }
}

enum WorkloadLevel: String, Equatable {
    case light, moderate, heavy

    var title: String {
        switch self {
        case .light: return "Light"
        case .moderate: return "Moderate"
        case .heavy: return "Heavy"
        }
    }

    var tint: String {
        switch self {
        case .light: return "green"
        case .moderate: return "orange"
        case .heavy: return "red"
        }
    }
}

struct CPUSample: Identifiable, Equatable {
    var id: Date { date }
    var date: Date
    var cpuPercent: Double
    var memoryPercent: Double
}

/// Relative energy/battery pressure derived from live Darwin CPU + resident memory.
enum EnergyTier: String, Equatable, CaseIterable, Identifiable {
    case low, moderate, high

    var id: String { rawValue }

    var title: String {
        switch self {
        case .low: return "Low"
        case .moderate: return "Med"
        case .high: return "High"
        }
    }

    var fullTitle: String {
        switch self {
        case .low: return "Low"
        case .moderate: return "Moderate"
        case .high: return "High"
        }
    }

    static func from(score: Double) -> EnergyTier {
        if score >= 12 { return .high }
        if score >= 4 { return .moderate }
        return .low
    }
}

/// Coarse OS pulse grouping so users can see which class of apps is drawing energy.
enum AppCategory: String, Equatable, Hashable, CaseIterable, Identifiable {
    case aiAssistants
    case devTools
    case browsers
    case mediaComms
    case systemOther

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aiAssistants: return "AI Assistants"
        case .devTools: return "Dev Tools"
        case .browsers: return "Browsers"
        case .mediaComms: return "Media & Comms"
        case .systemOther: return "System & Other"
        }
    }

    var shortTitle: String {
        switch self {
        case .aiAssistants: return "AI"
        case .devTools: return "Dev"
        case .browsers: return "Browsers"
        case .mediaComms: return "Media"
        case .systemOther: return "Other"
        }
    }

    /// Ultra-compact legend label (never truncates beside memory chips).
    var legendTitle: String {
        switch self {
        case .aiAssistants: return "AI"
        case .devTools: return "Dev"
        case .browsers: return "Web"
        case .mediaComms: return "Media"
        case .systemOther: return "Other"
        }
    }

    static func classify(name: String, bundleIdentifier: String?) -> AppCategory {
        let haystack = [name, bundleIdentifier ?? ""].joined(separator: " ").lowercased()
        let aiNeedles = [
            "grok", "xai", "chatgpt", "openai", "claude", "anthropic", "ollama",
            "cursor", "codex", "gemini", "perplexity", "copilot", "windsurf"
        ]
        if aiNeedles.contains(where: { haystack.contains($0) }) {
            return .aiAssistants
        }
        let browserNeedles = [
            "safari", "chrome", "firefox", "arc", "brave", "edge", "opera",
            "com.apple.safari", "com.google.chrome", "org.mozilla.firefox", "company.thebrowser.browser"
        ]
        if browserNeedles.contains(where: { haystack.contains($0) }) {
            return .browsers
        }
        let mediaNeedles = [
            "spotify", "music", "slack", "discord", "zoom", "teams", "messages",
            "telegram", "whatsapp", "facetime", "signal", "notion", "figma",
            "youtube", "vlc", "podcasts", "mail", "outlook"
        ]
        if mediaNeedles.contains(where: { haystack.contains($0) }) {
            return .mediaComms
        }
        let devNeedles = [
            "xcode", "terminal", "iterm", "warp", "docker", "simulator",
            "visual studio", "vscode", "code", "intellij", "webstorm", "goland",
            "android studio", "git", "tower", "sourcetree", "postman", "tableplus",
            "transmit", "utm", "parallels", "vmware", "homebrew", "nodejs"
        ]
        if devNeedles.contains(where: { haystack.contains($0) }) {
            return .devTools
        }
        return .systemOther
    }
}

struct AppCategoryGroup: Identifiable, Equatable {
    var id: AppCategory { category }
    var category: AppCategory
    var appCount: Int
    var cpuPercent: Double
    var memoryMB: Double
    var energyImpactScore: Double

    var energyTier: EnergyTier { EnergyTier.from(score: energyImpactScore) }

    var memoryLabel: String { EnergyMetrics.formatMemory(memoryMB) }
}

/// Filters OS chrome / helpers that pollute the user-facing Top Apps list.
enum AppNoiseFilter {
    static let blockedNames: Set<String> = [
        "loginwindow", "screenshot", "screenshotingestion", "zoomupdater",
        "windowserver", "controlcenter", "notificationcenter", "dock",
        "systemuiserver", "usereventagent", "spotlight", "coreservicesuiagent",
        "universalcontrol", "airplayuiagent", "wifid", "bluetoothui",
        "textinputmenuagent", "viewbridge", "powerchime", "storeuid"
    ]

    static let knownAIDaemons = ["ollama", "codex"]

    static func isBlockedName(_ name: String) -> Bool {
        let lower = name.lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ".app", with: "")
        if blockedNames.contains(lower) { return true }
        if lower.contains("zoomupdater") || lower == "updater" { return true }
        if lower.hasSuffix("updater") && !lower.contains("chrome") { return true }
        return false
    }

    static func isFinder(_ name: String, bundleIdentifier: String?) -> Bool {
        let lower = name.lowercased()
        if lower == "finder" { return true }
        return (bundleIdentifier ?? "").localizedCaseInsensitiveContains("com.apple.finder")
    }

    static func isKnownAIDaemon(name: String, bundleIdentifier: String?) -> Bool {
        let haystack = [name, bundleIdentifier ?? ""].joined(separator: " ").lowercased()
        return knownAIDaemons.contains(where: { haystack.contains($0) })
    }

    /// Whether a raw process should be sampled (helpers included for aggregation).
    static func shouldSample(
        name: String,
        bundleIdentifier: String?,
        activationPolicy: NSApplication.ActivationPolicy
    ) -> Bool {
        if name.localizedCaseInsensitiveContains("Notchi") { return false }
        if isBlockedName(name) { return false }
        if isFinder(name, bundleIdentifier: bundleIdentifier) { return true } // filtered later by CPU
        if activationPolicy == .regular { return true }
        if isKnownAIDaemon(name: name, bundleIdentifier: bundleIdentifier) { return true }
        // Keep helpers / accessories so they can roll into the parent app family.
        if isHelperProcess(name: name, bundleIdentifier: bundleIdentifier) { return true }
        return false
    }

    static func isHelperProcess(name: String, bundleIdentifier: String?) -> Bool {
        let lower = name.lowercased()
        let bundle = (bundleIdentifier ?? "").lowercased()
        if lower.contains("helper") || lower.contains("renderer") || lower.contains("gpu") { return true }
        if bundle.contains(".helper") || bundle.contains(".renderer") || bundle.contains(".gpu") { return true }
        if bundle.contains("plugin") || lower.contains("plugin") { return true }
        return false
    }

    /// Drop aggregated noise rows (Finder only when idle).
    static func shouldDisplay(app: TopCPUApp) -> Bool {
        if isBlockedName(app.name) { return false }
        if isFinder(app.name, bundleIdentifier: app.bundleIdentifier) {
            return app.cpuPercent > 10
        }
        if !app.isGUI, !isKnownAIDaemon(name: app.name, bundleIdentifier: app.bundleIdentifier) {
            return false
        }
        return true
    }
}

/// Groups Chrome Helper / Cursor Helper / etc. into one user-facing app entry.
enum AppFamily {
    static func key(name: String, bundleIdentifier: String?) -> String {
        if let bundle = bundleIdentifier?.lowercased(), !bundle.isEmpty {
            var parts = bundle.split(separator: ".").map(String.init)
            let strip: Set<String> = [
                "helper", "renderer", "gpu", "plugin", "alerter", "updater",
                "nativemessaging", "widgetkit", "widgets", "extension", "appex"
            ]
            while let last = parts.last, strip.contains(last) || last.hasPrefix("helper") {
                parts.removeLast()
            }
            if parts.count >= 2 {
                return parts.prefix(min(3, parts.count)).joined(separator: ".")
            }
            return bundle
        }
        return displayName(from: name).lowercased()
    }

    static func displayName(from name: String) -> String {
        var cleaned = name
        let suffixes = [
            " Helper (Renderer)", " Helper (GPU)", " Helper (Plugin)",
            " Helper", " Renderer", " GPU", " (Renderer)", " (GPU)"
        ]
        for suffix in suffixes {
            if cleaned.hasSuffix(suffix) {
                cleaned = String(cleaned.dropLast(suffix.count))
            }
            let lowerSuffix = suffix.lowercased()
            if cleaned.lowercased().hasSuffix(lowerSuffix) {
                cleaned = String(cleaned.dropLast(lowerSuffix.count))
            }
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? name : cleaned
    }

    static func preferMainBundle(current: String?, candidate: String?, candidateIsHelper: Bool) -> String? {
        if current == nil { return candidate }
        guard let candidate else { return current }
        if candidateIsHelper { return current }
        if let current, AppNoiseFilter.isHelperProcess(name: "", bundleIdentifier: current) {
            return candidate
        }
        return current
    }
}

enum StableEnergyRanker {
    /// Light exponential smoothing so energy rows do not flicker every 2s poll.
    static func smooth(previous: Double?, raw: Double, alpha: Double = 0.38) -> Double {
        guard let previous else { return raw }
        return previous * (1 - alpha) + raw * alpha
    }

    /// Deterministic sort with 10% hysteresis against the previous order.
    static func sort(
        apps: [TopCPUApp],
        previousOrder: [String]
    ) -> [TopCPUApp] {
        let orderIndex = Dictionary(uniqueKeysWithValues: previousOrder.enumerated().map { ($1, $0) })
        return apps.sorted { lhs, rhs in
            let left = lhs.smoothedEnergyImpact
            let right = rhs.smoothedEnergyImpact
            let larger = max(left, right)
            if larger > 0.05, abs(left - right) / larger < 0.10 {
                let li = orderIndex[lhs.familyKey] ?? Int.max
                let ri = orderIndex[rhs.familyKey] ?? Int.max
                if li != ri { return li < ri }
            }
            if abs(left - right) > 0.001 { return left > right }
            if abs(lhs.memoryMB - rhs.memoryMB) > 0.5 { return lhs.memoryMB > rhs.memoryMB }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    static func sortGroups(
        _ groups: [AppCategoryGroup],
        previousOrder: [AppCategory]
    ) -> [AppCategoryGroup] {
        let orderIndex = Dictionary(uniqueKeysWithValues: previousOrder.enumerated().map { ($1, $0) })
        return groups.sorted { lhs, rhs in
            let left = lhs.energyImpactScore
            let right = rhs.energyImpactScore
            let larger = max(left, right)
            if larger > 0.05, abs(left - right) / larger < 0.10 {
                let li = orderIndex[lhs.category] ?? Int.max
                let ri = orderIndex[rhs.category] ?? Int.max
                if li != ri { return li < ri }
            }
            if abs(left - right) > 0.001 { return left > right }
            if abs(lhs.memoryMB - rhs.memoryMB) > 0.5 { return lhs.memoryMB > rhs.memoryMB }
            return lhs.category.shortTitle < rhs.category.shortTitle
        }
    }
}

enum EnergyMetrics {
    /// CPU is the primary energy driver; resident memory still matters when CPU is idle.
    static func impactScore(cpuPercent: Double, memoryMB: Double) -> Double {
        max(0, cpuPercent) + max(0, memoryMB) / 250.0
    }

    static func formatMemory(_ mb: Double) -> String {
        if mb >= 1024 {
            return String(format: "%.1f GB", mb / 1024)
        }
        if mb >= 10 {
            return String(format: "%.0f MB", mb)
        }
        return String(format: "%.0f MB", max(0, mb.rounded()))
    }

    /// Compact chips for dense legend / icon grid (`207M`, `1.1G`).
    static func formatMemoryCompact(_ mb: Double) -> String {
        if mb >= 1024 {
            let g = mb / 1024
            if g >= 10 {
                return String(format: "%.0fG", g)
            }
            return String(format: "%.1fG", g)
        }
        return String(format: "%.0fM", max(0, mb.rounded()))
    }

    static func formatCPU(_ percent: Double) -> String {
        if percent < 0.1 { return "0% CPU" }
        if percent < 1 { return String(format: "%.1f%% CPU", percent) }
        return String(format: "%.0f%% CPU", percent)
    }

    /// Build a single actionable tip from live top apps + AI assistants.
    static func osOptimizationTip(
        topApps: [TopCPUApp],
        aiAgents: [AIAgentStatus],
        groups: [AppCategoryGroup],
        systemCPU: Double,
        memoryPressure: Double
    ) -> String {
        var ranked: [(name: String, score: Double, mb: Double, cpu: Double)] = []
        var seen = Set<String>()
        for agent in aiAgents {
            let key = agent.name.lowercased()
            guard seen.insert(key).inserted else { continue }
            ranked.append((agent.name, agent.energyImpactScore, agent.memoryMB, agent.cpuPercent))
        }
        for app in topApps {
            let key = app.name.lowercased()
            guard seen.insert(key).inserted else { continue }
            ranked.append((app.name, app.energyImpactScore, app.memoryMB, app.cpuPercent))
        }
        ranked.sort { $0.score > $1.score }

        if let heavy = ranked.first(where: { $0.mb >= 2800 }) {
            return "\(heavy.name) using \(formatMemory(heavy.mb)) — quit when idle to extend battery"
        }

        if let aiGroup = groups.first(where: { $0.category == .aiAssistants }), aiGroup.appCount >= 2 {
            let leaders = aiAgents.sorted { $0.energyImpactScore > $1.energyImpactScore }.prefix(2).map(\.name)
            let lead = leaders.isEmpty ? "AI apps" : leaders.joined(separator: " & ")
            return "\(aiGroup.appCount) AI apps holding \(aiGroup.memoryLabel) · \(lead) lead energy draw"
        }

        if memoryPressure >= 75, let top = ranked.first {
            return "\(top.name) (\(formatMemory(top.mb))) leading memory pressure — close unused windows"
        }

        if systemCPU >= 45, let top = ranked.first, top.cpu >= 12 {
            return "\(top.name) at \(String(format: "%.0f", top.cpu))% CPU — check for runaway work"
        }

        if let top = ranked.first, top.score >= 3 {
            let second = ranked.dropFirst().first
            if let second, second.mb >= 150 {
                return "\(top.name) (\(formatMemory(top.mb))) & \(second.name) (\(formatMemory(second.mb))) running in background"
            }
            return "\(top.name) (\(formatMemory(top.mb))) is the top energy draw right now"
        }

        return "System running lean · Low energy draw"
    }

    static func groupApps(
        topApps: [TopCPUApp],
        aiAgents: [AIAgentStatus]
    ) -> [AppCategoryGroup] {
        struct Bucket {
            var count = 0
            var cpu = 0.0
            var memory = 0.0
            var energy = 0.0
        }
        var buckets: [AppCategory: Bucket] = [:]

        // Prefer aggregated Top Apps (helpers rolled in) so Chrome/Cursor show true RAM.
        var claimedBundles = Set<String>()
        var claimedNames = Set<String>()
        for app in topApps {
            let category = AppCategory.classify(name: app.name, bundleIdentifier: app.bundleIdentifier)
            var bucket = buckets[category] ?? Bucket()
            bucket.count += 1
            bucket.cpu += app.cpuPercent
            bucket.memory += app.memoryMB
            bucket.energy += max(app.smoothedEnergyImpact, app.energyImpactScore)
            buckets[category] = bucket
            if let bundle = app.bundleIdentifier { claimedBundles.insert(bundle.lowercased()) }
            claimedNames.insert(app.name.lowercased())
            claimedNames.insert(AppFamily.displayName(from: app.name).lowercased())
        }

        // Fill any AI assistants missing from the top list (still running, lower energy).
        for agent in aiAgents {
            if let bundle = agent.bundleIdentifier, claimedBundles.contains(bundle.lowercased()) { continue }
            if claimedNames.contains(agent.name.lowercased()) { continue }
            let category = AppCategory.classify(name: agent.name, bundleIdentifier: agent.bundleIdentifier)
            var bucket = buckets[category] ?? Bucket()
            bucket.count += 1
            bucket.cpu += agent.cpuPercent
            bucket.memory += agent.memoryMB
            bucket.energy += agent.energyImpactScore
            buckets[category] = bucket
        }

        return AppCategory.allCases.compactMap { category in
            guard let bucket = buckets[category], bucket.count > 0 else { return nil }
            return AppCategoryGroup(
                category: category,
                appCount: bucket.count,
                cpuPercent: bucket.cpu,
                memoryMB: bucket.memory,
                energyImpactScore: bucket.energy
            )
        }
    }
}

/// Per-row Switch / Quit lifecycle — isolated so other apps stay interactive.
enum AppRowActionState: Equatable {
    case switching
    case closing(progress: Double, stepLabel: String)
    case closed
    case needsAttention(String)

    var locksRow: Bool {
        switch self {
        case .switching, .closing, .closed: return true
        case .needsAttention: return false
        }
    }
}

/// Snapshot so a closing row can keep rendering after the process drops from live samples.
struct AppActionSnapshot: Equatable {
    var key: String
    var name: String
    var bundleIdentifier: String?
    var primaryPID: Int
    var familyKey: String
    var isGUI: Bool
}

struct TopCPUApp: Identifiable, Equatable {
    /// Stable family identity (hash of family key) — does not change across helper PID churn.
    var id: Int
    var name: String
    var bundleIdentifier: String?
    var cpuPercent: Double
    var memoryMB: Double
    var isGUI: Bool
    /// PID used for Switch / Quit (prefer the main GUI process).
    var primaryPID: Int
    var familyKey: String
    /// Exponentially smoothed energy used for stable ranking (set by the monitor).
    var smoothedEnergyImpact: Double

    /// Stable key for per-row Switch / Quit locking (matches grouped multi-process apps).
    var actionKey: String { familyKey }

    var spike: Bool { cpuPercent >= 60 }

    var energyImpactScore: Double {
        EnergyMetrics.impactScore(cpuPercent: cpuPercent, memoryMB: memoryMB)
    }

    var energyTier: EnergyTier {
        EnergyTier.from(score: max(energyImpactScore, smoothedEnergyImpact))
    }

    var category: AppCategory {
        AppCategory.classify(name: name, bundleIdentifier: bundleIdentifier)
    }

    /// Share weight for proportional bars — never collapses to empty when RAM is held.
    var consumptionShareWeight: Double {
        max(smoothedEnergyImpact, energyImpactScore, memoryMB / 200.0, 0.05)
    }

    /// Concise micro-label for the 20-app icon ring (`Chrome`, `Cursor`, `Grok`).
    var shortDisplayName: String {
        let lower = name.lowercased()
        if lower.contains("google chrome") || lower == "chrome" { return "Chrome" }
        if lower.contains("brave") { return "Brave" }
        if lower.contains("microsoft edge") || lower == "edge" { return "Edge" }
        if lower == "arc" { return "Arc" }
        if lower.contains("safari") { return "Safari" }
        if lower.contains("visual studio code") || lower == "code" { return "VS Code" }
        if lower.contains("cursor") { return "Cursor" }
        if lower.contains("grok") { return "Grok" }
        if lower.contains("chatgpt") { return "ChatGPT" }
        if lower.contains("claude") { return "Claude" }
        if lower.contains("messages") { return "Messages" }
        if lower.contains("terminal") { return "Terminal" }
        if lower.contains("iterm") { return "iTerm" }
        if name.count <= 10 { return name }
        return String(name.prefix(9))
    }

    /// Whether this app typically exposes multi-window / multi-profile controls.
    var supportsWindowProfiles: Bool {
        let haystack = [name, bundleIdentifier ?? ""].joined(separator: " ").lowercased()
        let needles = [
            "chrome", "brave", "edge", "arc", "safari", "firefox",
            "cursor", "code", "visual studio", "terminal", "iterm", "warp",
            "grok", "chatgpt", "claude", "xcode", "slack", "discord"
        ]
        return needles.contains(where: { haystack.contains($0) })
    }
}

struct TodayMeeting: Identifiable, Equatable {
    var id: String
    var title: String
    var start: Date
    var end: Date
    var location: String
    var joinURL: URL?
    var isAllDay: Bool

    var durationHours: Double { max(0, end.timeIntervalSince(start) / 3600) }
}

struct TodayReminderItem: Identifiable, Equatable {
    var id: String
    var title: String
    var due: Date?
    var priority: Int
    var completed: Bool
}

struct TodayOverview: Equatable {
    var weekdayDate: String = ""
    var meetingCount: Int = 0
    var bookedHours: Double = 0
    var focusHoursLeft: Double = 0
    var workload: WorkloadLevel = .light
    var workloadSummary: String = ""
    var nextMeeting: TodayMeeting?
    var meetings: [TodayMeeting] = []
    var reminders: [TodayReminderItem] = []
    var calendarAuthorized: Bool = false
    var remindersAuthorized: Bool = false
}

struct ActivityFeedItem: Identifiable, Equatable {
    var id: String
    var symbol: String
    var title: String
    var detail: String
    var tint: String
    var urgent: Bool
    var timestamp: Date
}

struct OllamaModelInfo: Identifiable, Equatable {
    var id: String { name }
    var name: String
    var sizeBytes: Int64
    var sizeLabel: String {
        let gb = Double(sizeBytes) / 1_073_741_824
        if gb >= 0.1 { return String(format: "%.1f GB", gb) }
        let mb = Double(sizeBytes) / 1_048_576
        return String(format: "%.0f MB", mb)
    }
}

struct AIAgentStatus: Identifiable, Equatable {
    var id: String
    var name: String
    var symbol: String
    var state: String
    var activity: String
    var detail: String
    var inputTokens: Int?
    var outputTokens: Int?
    var totalTokens: Int?
    var tokenTelemetryAvailable: Bool
    var cpuPercent: Double
    var memoryMB: Double
    var bundleIdentifier: String?
    var working: Bool
    var started: Date?
    var ollamaModels: [OllamaModelInfo] = []

    var energyImpactScore: Double {
        EnergyMetrics.impactScore(cpuPercent: cpuPercent, memoryMB: memoryMB)
    }

    var energyTier: EnergyTier {
        EnergyTier.from(score: energyImpactScore)
    }

    var category: AppCategory { .aiAssistants }

    /// Compact one-line resource subtitle for the AI grid tiles (no filler copy).
    var resourceSubtitle: String {
        if id == "ollama", let model = ollamaModels.first {
            return "\(model.name) · \(EnergyMetrics.formatMemory(memoryMB))"
        }
        if tokenTelemetryAvailable, let total = totalTokens, total > 0 {
            return "\(Self.formatTokens(total)) tok · \(EnergyMetrics.formatMemory(memoryMB))"
        }
        let cpuLabel: String
        if cpuPercent < 0.1 {
            cpuLabel = "0% CPU"
        } else if cpuPercent < 1 {
            cpuLabel = String(format: "%.1f%% CPU", cpuPercent)
        } else {
            cpuLabel = String(format: "%.0f%% CPU", cpuPercent)
        }
        return "\(EnergyMetrics.formatMemory(memoryMB)) · \(cpuLabel)"
    }

    /// Energy pill text: show active CPU when meaningfully busy, otherwise tier.
    var energyPillLabel: String {
        if cpuPercent > 0.5 {
            return String(format: cpuPercent < 10 ? "%.1f%%" : "%.0f%%", cpuPercent)
        }
        return energyTier.title
    }

    /// Share weight for proportional bars — RAM still counts when CPU is idle.
    var consumptionShareWeight: Double {
        max(energyImpactScore, memoryMB / 200.0, 0.05)
    }

    var tokenSummary: String {
        if tokenTelemetryAvailable, let total = totalTokens {
            let totalText = Self.formatTokens(total)
            if let input = inputTokens, let output = outputTokens {
                return "\(totalText) · \(Self.formatTokens(input)) in / \(Self.formatTokens(output)) out"
            }
            return "\(totalText) tokens"
        }
        return resourceSubtitle
    }

    static func formatTokens(_ value: Int) -> String {
        if value >= 1000 {
            return String(format: "%.1fk", Double(value) / 1000)
        }
        return "\(value)"
    }
}

enum HUDKind: Equatable {
    case volume(Float)
    case brightness(Float)
    case message(String)
    case gesture(symbol: String, title: String, target: String)
}

struct AudioDeviceItem: Identifiable, Equatable {
    var id: UInt32
    var name: String
    var uid: String
    var transport: String
    var symbol: String
}

struct AirPodsBattery: Equatable {
    var left: Int?
    var right: Int?
    var casePercent: Int?
    var single: Int?
    var summary: String {
        if let left, let right { return "L \(left)%  R \(right)%" }
        if let single { return "\(single)%" }
        return "Connected"
    }
    var widgetPercent: Int? { left ?? right ?? single }
}

struct CountdownTimer: Identifiable, Equatable {
    var id: UUID
    var end: Date
    var length: TimeInterval
    var firing: Bool
    func remaining(at date: Date) -> TimeInterval { max(0, end.timeIntervalSince(date)) }
    func progress(at date: Date) -> Double {
        guard length > 0 else { return 0 }
        return min(1, max(0, 1 - remaining(at: date) / length))
    }
}

struct CodingStatus: Identifiable, Equatable {
    var id: String
    var name: String
    var working: Bool
    var tokens: Int
    var detail: String
    var started: Date?
    var finished: Date?
    var duration: TimeInterval?
}

struct LivePill: Identifiable, Equatable {
    var id: String
    var symbol: String
    var title: String
    var detail: String
    var progress: Double?
}

struct PlayerContent: Equatable {
    var title: String
    var artist: String
    var album: String
    var playing: Bool
    var position: TimeInterval
    var duration: TimeInterval
    var source: String
    var lyricLine: String
    var waveform: [CGFloat]
    var outputSymbol: String
    var leftSlot: LeftSlot
    var appearance: AppearanceKind
    var repeatMode: RepeatMode
    var shuffle: Bool
    var showLyrics: Bool
}

enum TimeFormat {
    static func clock(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds > 0 else { return "0:00" }
        let total = Int(seconds.rounded(.down))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    static func remaining(_ position: TimeInterval, _ duration: TimeInterval) -> String {
        guard duration > 0 else { return "-0:00" }
        return "-" + clock(max(0, duration - position))
    }

    static func lockDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.setLocalizedDateFormatFromTemplate("EEE MMM d")
        formatter.dateFormat = "EEE MMM d"
        return formatter.string(from: date)
    }

    static func lockTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "h:mm"
        return formatter.string(from: date)
    }

    static func gain(_ value: Double) -> String {
        if abs(value) < 0.05 { return "0" }
        return String(format: "%+.1f", value)
    }
}

enum MenuIcon {
    static func image() -> NSImage {
        let size = NSSize(width: 18, height: 12)
        let image = NSImage(size: size, flipped: false) { rect in
            let path = NSBezierPath(roundedRect: rect.insetBy(dx: 0.6, dy: 1.4), xRadius: 4, yRadius: 4)
            NSColor.black.setStroke()
            path.lineWidth = 1.4
            path.stroke()
            let dot = NSBezierPath(ovalIn: NSRect(x: rect.midX - 1.2, y: rect.midY - 1.2, width: 2.4, height: 2.4))
            NSColor.black.setFill()
            dot.fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}

enum NotchScreen {
    static func id(_ screen: NSScreen) -> String {
        if let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
            return String(number.uint32Value)
        }
        return "main"
    }

    static func screen(id: String) -> NSScreen {
        NSScreen.screens.first { self.id($0) == id } ?? NSScreen.main ?? NSScreen.screens[0]
    }

    static func all() -> [(id: String, name: String)] {
        NSScreen.screens.enumerated().map { index, screen in
            let name = screen.localizedName
            return (self.id(screen), name.isEmpty ? "Display \(index + 1)" : name)
        }
    }
}

struct NotchMeasure {
    var hasHardwareNotch: Bool
    var collapsed: CGSize
    var frame: NSRect

    static func read(_ screen: NSScreen) -> NotchMeasure {
        let top = screen.safeAreaInsets.top
        let hardware = top > 0
        var width: CGFloat = 186
        let left = screen.auxiliaryTopLeftArea?.width ?? 0
        let right = screen.auxiliaryTopRightArea?.width ?? 0
        if hardware, left > 0, right > 0 {
            let gap = screen.frame.width - left - right
            if gap > 60 && gap < 420 { width = gap }
        }
        let height = max(hardware ? top : 32, 28)
        return NotchMeasure(hasHardwareNotch: hardware, collapsed: CGSize(width: width, height: height), frame: screen.frame)
    }
}


enum ScreenCorner: String, Codable, CaseIterable, Identifiable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    var id: String { rawValue }

    var title: String {
        switch self {
        case .topLeft: return "Top-Left Corner"
        case .topRight: return "Top-Right Corner"
        case .bottomLeft: return "Bottom-Left Corner"
        case .bottomRight: return "Bottom-Right Corner"
        }
    }

    var shortTitle: String {
        switch self {
        case .topLeft: return "Top-Left"
        case .topRight: return "Top-Right"
        case .bottomLeft: return "Bottom-Left"
        case .bottomRight: return "Bottom-Right"
        }
    }

    var symbol: String {
        switch self {
        case .topLeft: return "arrow.down.right.square"
        case .topRight: return "arrow.down.left.square"
        case .bottomLeft: return "arrow.up.right.square"
        case .bottomRight: return "arrow.up.left.square"
        }
    }
}

enum CornerAction: String, Codable, CaseIterable, Identifiable {
    case none
    case closeTab
    case closeWindow
    case quitFrontApp
    case dismissPopup
    case quitSpecificApp
    case hideFrontApp
    case minimizeWindow
    case toggleNotch
    case lockScreen

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "Disabled"
        case .closeTab: return "Close Current Tab (⌘W)"
        case .closeWindow: return "Close Front Window"
        case .quitFrontApp: return "Quit Front App (Graceful)"
        case .dismissPopup: return "Dismiss Dialog / Notification"
        case .quitSpecificApp: return "Quit Specific App…"
        case .hideFrontApp: return "Hide Front App (⌘H)"
        case .minimizeWindow: return "Minimize Front Window"
        case .toggleNotch: return "Toggle Notch Bar"
        case .lockScreen: return "Lock Screen"
        }
    }

    var shortTitle: String {
        switch self {
        case .none: return "Off"
        case .closeTab: return "Close Tab"
        case .closeWindow: return "Close Window"
        case .quitFrontApp: return "Quit App"
        case .dismissPopup: return "Dismiss"
        case .quitSpecificApp: return "Quit Specific App"
        case .hideFrontApp: return "Hide App"
        case .minimizeWindow: return "Minimize"
        case .toggleNotch: return "Toggle Notch"
        case .lockScreen: return "Lock Screen"
        }
    }

    var symbol: String {
        switch self {
        case .none: return "nosign"
        case .closeTab: return "xmark.square"
        case .closeWindow: return "macwindow.badge.minus"
        case .quitFrontApp: return "power"
        case .dismissPopup: return "bell.slash"
        case .quitSpecificApp: return "app.badge.checkmark"
        case .hideFrontApp: return "eye.slash"
        case .minimizeWindow: return "minus.square"
        case .toggleNotch: return "rectangle.topthird.inset.filled"
        case .lockScreen: return "lock.fill"
        }
    }

    var needsAccessibility: Bool {
        switch self {
        case .closeTab, .closeWindow, .dismissPopup, .minimizeWindow:
            return true
        case .none, .quitFrontApp, .quitSpecificApp, .hideFrontApp, .toggleNotch, .lockScreen:
            return false
        }
    }
}

struct CornerBinding: Codable, Equatable {
    var action: CornerAction
    var targetAppBundleID: String = ""
    var targetAppName: String = ""

    init(action: CornerAction, targetAppBundleID: String = "", targetAppName: String = "") {
        self.action = action
        self.targetAppBundleID = targetAppBundleID
        self.targetAppName = targetAppName
    }

    var summary: String {
        if action == .quitSpecificApp {
            let name = targetAppName.isEmpty ? "Pick an app" : targetAppName
            return "Quit \(name)"
        }
        return action.title
    }
}

enum FriendlyName {
    static func format(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "File" }
        let url = URL(fileURLWithPath: trimmed)
        let stem = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension.lowercased()
        if looksLikeUUID(stem) {
            if ["jpg", "jpeg", "png", "heic", "heif", "gif", "webp", "tiff"].contains(ext) {
                return ext.isEmpty ? "Photo" : "Photo (\(ext.uppercased()))"
            }
            if ["mov", "mp4", "m4v", "avi", "mkv"].contains(ext) {
                return ext.isEmpty ? "Video" : "Video (\(ext.uppercased()))"
            }
            if ["pdf", "doc", "docx", "txt", "md"].contains(ext) {
                return ext.isEmpty ? "Document" : "Document (\(ext.uppercased()))"
            }
            return ext.isEmpty ? "Shared File" : "File (\(ext.uppercased()))"
        }
        return trimmed
    }

    private static func looksLikeUUID(_ stem: String) -> Bool {
        let base = stem.split(separator: " ").first.map(String.init) ?? stem
        if UUID(uuidString: base) != nil { return true }
        if base.count >= 24 {
            let allowed = CharacterSet(charactersIn: "0123456789abcdefABCDEF-_")
            if base.unicodeScalars.allSatisfy({ allowed.contains($0) }) {
                return true
            }
        }
        return false
    }
}
