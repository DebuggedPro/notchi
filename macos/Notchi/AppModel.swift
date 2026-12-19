import AppKit
import Combine
import NotchCore
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    let settings: SettingsStore
    let equalizer = EqualizerEngine()
    let updates = UpdateManager()
    let license = LicenseBook()

    @Published var title = "Nothing Playing"
    @Published var artist = ""
    @Published var album = ""
    @Published var playing = false
    @Published var position: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var sourceLabel = ""
    @Published var sourceKey = "default"
    @Published var artwork: NSImage?
    @Published var artworkID = ""
    @Published var waveform: [CGFloat] = Array(repeating: 0.25, count: 28)
    @Published var spectrum: [Double] = []
    @Published var lyrics: [LyricLine] = []
    @Published var displayLyrics: [LyricLine] = []
    @Published var lyricIndex: Int?
    @Published var lyricStatus = ""
    @Published var outputName = "Speakers"
    @Published var outputSymbol = "speaker.wave.2.fill"
    @Published var outputs: [AudioDeviceItem] = []
    @Published var islandExpanded = false
    @Published var userCollapsed = false
    @Published var hud: HUDKind?
    @Published var pills: [LivePill] = []
    @Published var batteryPercent: Int?
    @Published var charging = false
    @Published var onBattery = false
    @Published var lowPower = false
    @Published var airpodsName: String?
    @Published var airpods: AirPodsBattery?
    @Published var weatherText = "--"
    @Published var weatherSymbol = "cloud.fill"
    @Published var weatherDetail = ""
    @Published var focusOn = false
    @Published var focusLabel = "Focus"
    @Published var focusAuthorized = false
    @Published var portalConnected = false
    @Published var portalPeerName = ""
    @Published var portalPeerID = ""
    @Published var portalStatus = "Portal is starting"
    @Published var portalProgress: Double?
    @Published var portalFileName = ""
    @Published var portalRecentTransferUntil: Date? = nil
    @Published var accessibilityGranted = false
    @Published var lastGestureStatus = ""
    @Published var portalLog = ""
    @Published var timers: [CountdownTimer] = []
    @Published var coding: [CodingStatus] = []
    @Published var eqResponse: [(Double, Double)] = []
    @Published var eqStatus = "Preview engine"
    @Published var playerError = ""
    @Published var locked = false
    @Published var faceSuspended = true
    @Published var lightWallpaper = false
    @Published var desktopWallpaper: NSImage?
    @Published var showOutputPicker = false
    @Published var showLyrics = false
    @Published var movieMode = false
    @Published var scrubbing = false
    @Published var diagnostics = ""
    @Published var cpu = 0.0
    @Published var memoryMB = 0.0
    @Published var page: SettingsPage = .media
    @Published var showArrival = false
    @Published var incomingImage: NSImage?
    @Published var incomingEffect: PortalEffect?
    @Published var licenseMessage = "Local list only. No license server."

    private(set) var player: NowPlayingController!
    private(set) var lyricsStore: LyricsStore!
    private(set) var activities: ActivityCenter!
    private(set) var system: SystemMonitors!
    private(set) var portal: PortalMacController!
    private(set) var face: FaceLockManager!
    private(set) var gestures: CornerGestureManager!
    var openSettings: (() -> Void)?
    var openSetup: (() -> Void)?
    private var hudToken = 0
    private var cpuSample: (TimeInterval, TimeInterval)?

    var hasTrack: Bool { !title.isEmpty && title != "Nothing Playing" }

    var playerContent: PlayerContent {
        PlayerContent(
            title: hasTrack ? title : "Nothing Playing",
            artist: artist,
            album: album,
            playing: playing,
            position: position,
            duration: duration,
            source: sourceLabel,
            lyricLine: displayLyrics[safe: lyricIndex ?? -1]?.text ?? "",
            waveform: waveform,
            outputSymbol: outputSymbol,
            leftSlot: settings.data.leftSlot,
            appearance: settings.data.appearance,
            repeatMode: settings.data.repeatMode,
            shuffle: settings.data.shuffle,
            showLyrics: showLyrics
        )
    }

    init(settings: SettingsStore) {
        self.settings = settings
        player = NowPlayingController(model: self)
        lyricsStore = LyricsStore(model: self)
        activities = ActivityCenter(model: self)
        system = SystemMonitors(model: self)
        portal = PortalMacController(model: self)
        face = FaceLockManager(model: self)
        gestures = CornerGestureManager(model: self)
        refreshEQ()
    }

    func start() {
        player.start()
        activities.start()
        system.start()
        if settings.data.portalEnabled { portal.start() }
        face.load()
        gestures.start()
        refreshEQ()
        refreshDiagnostics()
    }

    func stop() {
        player.stop()
        activities.stop()
        system.stop()
        portal.stop()
        face.stop()
        gestures.stop()
        equalizer.stopRoute()
    }

    func toggleIsland() {
        islandExpanded.toggle()
        userCollapsed = !islandExpanded
    }

    func showHUD(_ kind: HUDKind) {
        hud = kind
        hudToken &+= 1
        let token = hudToken
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_700_000_000)
            if token == self.hudToken { self.hud = nil }
        }
    }

    /// Returns whether the lock screen was shown. Never locks without Lock Screen enabled and a user-set password.
    @discardableResult
    func lockNow(automatic: Bool) -> Bool {
        guard !locked else { return true }
        guard settings.data.lockScreenEnabled, PasswordVault.isSet else {
            if !automatic {
                let reason: String
                if !PasswordVault.isSet {
                    reason = "Set a lock password in Settings before locking the screen"
                } else {
                    reason = "Enable Lock Screen in Settings first"
                }
                showHUD(.message(reason))
                lastGestureStatus = reason
                page = .lockScreen
                openSettings?()
            }
            return false
        }
        if automatic {
            faceSuspended = true
        }
        locked = true
        return true
    }

    /// True when the in-app lock screen is allowed to engage.
    var canLockScreen: Bool {
        settings.data.lockScreenEnabled && PasswordVault.isSet
    }

    /// Hides the lock screen only after a check has already succeeded.
    func grantUnlock(clearFaceSuspension: Bool) {
        if clearFaceSuspension { faceSuspended = false }
        locked = false
    }

    func refreshEQ() {
        let key = settings.data.eqApp == "default" ? sourceKey : settings.data.eqApp
        let curve = settings.curve(for: key)
        equalizer.apply(curve)
        eqResponse = curve.response().map { ($0.frequency, $0.db) }
        if settings.data.eqEnabled && settings.data.eqRouteExperimental {
            equalizer.setExperimentalRoute(enabled: true, pid: AudioSystem.pid(matching: hints(for: key)))
        } else {
            equalizer.setExperimentalRoute(enabled: false, pid: nil)
        }
        eqStatus = equalizer.status
        let energy = equalizer.currentEnergy()
        if energy.contains(where: { $0 > 0.02 }) { spectrum = energy }
    }

    func refreshDiagnostics() {
        memoryMB = DiagnosticsSampler.memoryMB()
        cpu = DiagnosticsSampler.cpuPercent(previous: &cpuSample)
        diagnostics = """
        \(BuildInfo.unofficial)
        Version \(BuildInfo.version) (\(BuildInfo.build))
        Feature target: \(BuildInfo.featureTarget)
        \(ProcessInfo.processInfo.operatingSystemVersionString)
        CPU \(String(format: "%.1f", cpu))%   Memory \(String(format: "%.1f", memoryMB)) MB
        Player: \(sourceLabel) — \(title) \(playerError)
        Output: \(outputName)
        EQ: \(eqStatus)
        Lyrics: \(lyricStatus)
        Portal: \(portalStatus) \(portalLog)
        Weather: \(weatherDetail) \(weatherText)
        Face: \(face.status) suspended=\(faceSuspended)
        Battery: \(batteryPercent.map(String.init) ?? "n/a") charging=\(charging) lowPower=\(lowPower)
        AirPods: \(airpodsName ?? "none") \(airpods?.summary ?? "")
        Focus: \(focusLabel) authorized=\(focusAuthorized)
        """
    }

    func copyDiagnostics() {
        refreshDiagnostics()
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(diagnostics, forType: .string)
    }

    private func hints(for key: String) -> [String] {
        switch key {
        case "spotify": return ["spotify"]
        case "music": return ["music"]
        case "tidal": return ["tidal"]
        case "browser": return ["safari", "chrome", "arc", "firefox"]
        default: return [sourceKey]
        }
    }
}
