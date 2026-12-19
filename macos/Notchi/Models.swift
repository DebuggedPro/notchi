import AppKit
import Foundation
import NotchCore

enum BuildInfo {
    static let version = "1.0.0"
    static let build = "1"
    static let featureTarget = "Notchi 1.0"
    static let unofficial = "Notchi for macOS and iOS."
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

    /// Primary notch chrome choices (Liquid Glass / Matte Black).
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

struct TopCPUApp: Identifiable, Equatable {
    var id: Int
    var name: String
    var bundleIdentifier: String?
    var cpuPercent: Double
    var memoryMB: Double
    var isGUI: Bool

    var spike: Bool { cpuPercent >= 60 }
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

    var tokenSummary: String {
        if tokenTelemetryAvailable, let total = totalTokens {
            let totalText = Self.formatTokens(total)
            if let input = inputTokens, let output = outputTokens {
                return "\(totalText) · \(Self.formatTokens(input)) in / \(Self.formatTokens(output)) out"
            }
            return "\(totalText) tokens"
        }
        if working || state == "Running" || state == "Active" {
            return "Live · no local token log"
        }
        return detail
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
