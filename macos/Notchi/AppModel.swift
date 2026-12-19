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
    @Published var notchTab: NotchTab = .today
    @Published var topCPUApps: [TopCPUApp] = []
    @Published var cpuHistory: [CPUSample] = []
    @Published var memoryPressurePercent: Double = 0
    @Published var todayOverview = TodayOverview()
    @Published var activityFeed: [ActivityFeedItem] = []
    @Published var aiAgents: [AIAgentStatus] = []
    @Published var activeConversations: [ActiveConversation] = []
    /// Mirrors UserDefaults `notchi.browserTabsEnabled` — opt-in so Automation is never prompted on launch.
    @Published var browserTabsEnabled: Bool = UserDefaults.standard.bool(forKey: ActiveConversationsMonitor.browserTabsDefaultsKey)
    @Published var appUsageLive = AppUsageLiveSnapshot()
    @Published var appUsage24h = AppUsageDaySnapshot()
    @Published var appUsage7d = AppUsageWeekSnapshot()
    @Published var appUsageRevision: UInt64 = 0
    /// AI agent id → (24h running seconds, 7d running seconds)
    @Published var aiRuntimeOverlays: [String: (Double, Double)] = [:]
    /// Per-app Switch / Quit in-flight state — keyed by family / agent id so only that row locks.
    @Published var appActionStates: [String: AppRowActionState] = [:]
    /// Selected app in the Live CPU icon-ring grid (familyKey). Drives the inline inspector drawer.
    @Published var selectedCPUAppKey: String?
    /// Window / profile breakdown for the selected CPU app.
    @Published var inspectorWindowProfiles: [AppWindowProfile] = []
    @Published var inspectorProfilesLoading = false
    /// Per-window Focus / Close feedback — keyed by `AppWindowProfile.id`.
    @Published var windowActionStates: [String: AppRowActionState] = [:]
    /// Live / 24h / 7d scope for the CPU tab (also used for expanded notch height).
    @Published var activityScope: AppUsageScope = .live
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
    private(set) var topCPUMonitor: TopCPUAppsMonitor!
    private(set) var todayMonitor: TodayOverviewMonitor!
    private(set) var aiMonitor: AIAgentsMonitor!
    private(set) var activeConversationsMonitor: ActiveConversationsMonitor!
    private(set) var appUsageTracker: AppUsageTracker!
    var openSettings: (() -> Void)?
    var openSetup: (() -> Void)?
    var makeNotchKey: (() -> Void)?
    private var hudToken = 0
    private var cpuSample: (TimeInterval, TimeInterval)?
    private var appActionTasks: [String: Task<Void, Never>] = [:]
    private var appActionSnapshots: [String: AppActionSnapshot] = [:]
    private var windowActionTasks: [String: Task<Void, Never>] = [:]
    private var inspectorLoadTask: Task<Void, Never>?

    var hasTrack: Bool { !title.isEmpty && title != "Nothing Playing" }

    var pendingActivityCount: Int {
        activityFeed.filter(\.urgent).count
    }

    var activeAIAgents: [AIAgentStatus] {
        aiAgents.filter(\.working)
    }

    var cpuSpike: Bool {
        topCPUApps.contains(where: \.spike)
    }

    /// Live category rollups for the OS Pulse chips (AI / Dev / Browsers / …).
    @Published private(set) var appCategoryGroups: [AppCategoryGroup] = []
    private var previousCategoryOrder: [AppCategory] = []

    /// System-wide energy tier from CPU pressure + top process energy scores.
    var systemEnergyTier: EnergyTier {
        let topScore = topCPUApps.map(\.smoothedEnergyImpact).max() ?? 0
        let aiScore = aiAgents.map(\.energyImpactScore).max() ?? 0
        let combined = max(cpu * 0.35 + memoryPressurePercent * 0.08, topScore, aiScore)
        return EnergyTier.from(score: combined)
    }

    var osOptimizationTip: String {
        EnergyMetrics.osOptimizationTip(
            topApps: topCPUApps,
            aiAgents: aiAgents,
            groups: appCategoryGroups,
            systemCPU: cpu,
            memoryPressure: memoryPressurePercent
        )
    }

    func refreshCategoryGroups() {
        let groups = StableEnergyRanker.sortGroups(
            EnergyMetrics.groupApps(topApps: topCPUApps, aiAgents: aiAgents),
            previousOrder: previousCategoryOrder
        )
        previousCategoryOrder = groups.map(\.category)
        appCategoryGroups = groups
    }

    var aiOptimizationTip: String {
        let agents = aiAgents.sorted { $0.energyImpactScore > $1.energyImpactScore }
        guard !agents.isEmpty else {
            return "No AI tools detected — open Cursor, Claude, Grok, or Ollama to track energy"
        }
        if let heavy = agents.first(where: { $0.memoryMB >= 2800 }) {
            return "\(heavy.name) using \(EnergyMetrics.formatMemory(heavy.memoryMB)) — quit when idle to extend battery"
        }
        let top = Array(agents.prefix(2))
        if top.count >= 2 {
            return "\(top[0].name) (\(EnergyMetrics.formatMemory(top[0].memoryMB))) & \(top[1].name) (\(EnergyMetrics.formatMemory(top[1].memoryMB))) running in background"
        }
        let only = top[0]
        return "\(only.name) (\(EnergyMetrics.formatMemory(only.memoryMB))) · \(only.energyTier.fullTitle) energy impact"
    }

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
        topCPUMonitor = TopCPUAppsMonitor(model: self)
        todayMonitor = TodayOverviewMonitor(model: self)
        aiMonitor = AIAgentsMonitor(model: self)
        activeConversationsMonitor = ActiveConversationsMonitor(model: self)
        appUsageTracker = AppUsageTracker(model: self)
        refreshEQ()
    }

    func start() {
        player.start()
        activities.start()
        system.start()
        appUsageTracker.start()
        topCPUMonitor.start()
        todayMonitor.start()
        aiMonitor.start()
        activeConversationsMonitor.start()
        if settings.data.portalEnabled { portal.start() }
        face.load()
        gestures.start()
        refreshEQ()
        refreshDiagnostics()
        rebuildActivityFeed()
    }

    func stop() {
        player.stop()
        activities.stop()
        system.stop()
        topCPUMonitor.stop()
        todayMonitor.stop()
        aiMonitor.stop()
        activeConversationsMonitor.stop()
        appUsageTracker.stop()
        portal.stop()
        face.stop()
        gestures.stop()
        equalizer.stopRoute()
    }

    /// Opt-in Browser Tabs discovery — may trigger a macOS Automation prompt the first time.
    func setBrowserTabsEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: ActiveConversationsMonitor.browserTabsDefaultsKey)
        browserTabsEnabled = enabled
        activeConversationsMonitor.scanNow()
    }

    /// Explicit user action — may show the Accessibility trust dialog.
    func requestWindowTitlesAccess() {
        _ = CornerGestureManager.requestAccessibilityPrompt()
        gestures.refreshAccessibility()
        activeConversationsMonitor.scanNow()
    }

    /// Jump to the exact conversation / window / browser tab with per-row Opening… feedback.
    func openConversation(_ conversation: ActiveConversation) {
        let key = conversation.id
        if let existing = appActionStates[key], existing.locksRow { return }
        rememberSnapshot(
            key: key,
            name: conversation.appName,
            bundleIdentifier: conversation.bundleIdentifier,
            pid: Int(conversation.pid ?? 0),
            isGUI: true
        )
        appActionTasks[key]?.cancel()
        setAppAction(key, .switching)

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            ConversationJumper.open(conversation)
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            self.clearAppAction(key)
        }
        appActionTasks[key] = task
    }

    func toggleIsland() {
        islandExpanded.toggle()
        userCollapsed = !islandExpanded
    }

    /// Expand the hardware-connected notch and switch to a tab (including Settings).
    func openNotchTab(_ tab: NotchTab, settingsPage: SettingsPage? = nil) {
        if let settingsPage { page = settingsPage }
        notchTab = tab
        islandExpanded = true
        userCollapsed = false
        if tab == .settings {
            makeNotchKey?()
        }
    }

    func openSettingsInNotch(page settingsPage: SettingsPage = .general) {
        openNotchTab(.settings, settingsPage: settingsPage)
    }

    func rebuildActivityFeed() {
        var items: [ActivityFeedItem] = []
        let now = Date()

        if hasTrack && playing {
            items.append(ActivityFeedItem(
                id: "media",
                symbol: "music.note",
                title: title,
                detail: artist.isEmpty ? "Playing" : artist,
                tint: "pink",
                urgent: false,
                timestamp: now
            ))
        }

        for timer in timers {
            let remaining = timer.remaining(at: now)
            items.append(ActivityFeedItem(
                id: "timer-\(timer.id.uuidString)",
                symbol: "timer",
                title: timer.firing ? "Timer done" : TimeFormat.clock(remaining),
                detail: timer.firing ? "Needs attention" : "Quick timer",
                tint: "orange",
                urgent: timer.firing,
                timestamp: timer.end
            ))
        }

        if portalProgress != nil || (portalRecentTransferUntil.map { $0 > now } ?? false) {
            items.append(ActivityFeedItem(
                id: "portal-transfer",
                symbol: "iphone",
                title: portalFileName.isEmpty ? "Portal transfer" : FriendlyName.format(portalFileName),
                detail: portalProgress.map { "\(Int($0 * 100))%" } ?? "Received",
                tint: "blue",
                urgent: portalProgress != nil,
                timestamp: now
            ))
        } else if portalConnected {
            items.append(ActivityFeedItem(
                id: "portal-link",
                symbol: "iphone",
                title: portalPeerName.isEmpty ? "Portal connected" : portalPeerName,
                detail: "Ready",
                tint: "blue",
                urgent: false,
                timestamp: now
            ))
        }

        for agent in aiAgents where agent.working || agent.state == "Thinking" {
            items.append(ActivityFeedItem(
                id: "ai-\(agent.id)",
                symbol: agent.symbol,
                title: agent.name,
                detail: agent.tokenTelemetryAvailable ? agent.tokenSummary : "\(agent.state) · \(String(format: "%.0f", agent.cpuPercent))% CPU",
                tint: "purple",
                urgent: agent.state == "Thinking" || agent.working,
                timestamp: agent.started ?? now
            ))
        }

        if let next = todayOverview.nextMeeting {
            let minutes = Int(next.start.timeIntervalSince(now) / 60)
            if minutes <= 60 {
                let detail = minutes <= 0 ? "Starting now" : "In \(minutes)m"
                items.append(ActivityFeedItem(
                    id: "meeting-\(next.id)",
                    symbol: "calendar",
                    title: next.title,
                    detail: detail,
                    tint: "green",
                    urgent: minutes <= 15,
                    timestamp: next.start
                ))
            }
        }

        for reminder in todayOverview.reminders.prefix(4) {
            items.append(ActivityFeedItem(
                id: "reminder-\(reminder.id)",
                symbol: "checklist",
                title: reminder.title,
                detail: reminder.due.map { TimeFormat.lockTime($0) } ?? "Due today",
                tint: "orange",
                urgent: reminder.priority > 0 && reminder.priority <= 4,
                timestamp: reminder.due ?? now
            ))
        }

        for app in topCPUApps.prefix(3) where app.cpuPercent >= 25 {
            items.append(ActivityFeedItem(
                id: "cpu-\(app.id)",
                symbol: "cpu",
                title: app.name,
                detail: String(format: "%.0f%% CPU · %.0f MB", app.cpuPercent, app.memoryMB),
                tint: app.spike ? "red" : "gray",
                urgent: app.spike,
                timestamp: now
            ))
        }

        activityFeed = items.sorted { lhs, rhs in
            if lhs.urgent != rhs.urgent { return lhs.urgent && !rhs.urgent }
            return lhs.timestamp > rhs.timestamp
        }
        refreshCategoryGroups()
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
                openSettingsInNotch(page: .lockScreen)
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

    // MARK: - Per-row Switch / Quit lifecycle

    func actionKey(bundleIdentifier: String?, pid: Int?, name: String?) -> String {
        if let bundleIdentifier, !bundleIdentifier.isEmpty {
            return AppFamily.key(name: name ?? "", bundleIdentifier: bundleIdentifier)
        }
        if let name, !name.isEmpty {
            return AppFamily.key(name: name, bundleIdentifier: nil)
        }
        if let pid {
            return "pid-\(pid)"
        }
        return "unknown"
    }

    func appActionState(for key: String) -> AppRowActionState? {
        appActionStates[key]
    }

    /// Live CPU rows plus any in-flight ghosts so Closed / Closing stay visible briefly.
    func displayedTopCPUApps(limit: Int = 20) -> [TopCPUApp] {
        var apps = topCPUApps
        let liveKeys = Set(apps.map(\.familyKey))
        for (key, state) in appActionStates {
            guard !liveKeys.contains(key) else { continue }
            switch state {
            case .closing, .closed, .needsAttention:
                if let snap = appActionSnapshots[key] {
                    var hasher = Hasher()
                    hasher.combine(key)
                    let stableID = abs(hasher.finalize())
                    apps.append(TopCPUApp(
                        id: stableID == 0 ? snap.primaryPID : stableID,
                        name: snap.name,
                        bundleIdentifier: snap.bundleIdentifier,
                        cpuPercent: 0,
                        memoryMB: 0,
                        isGUI: snap.isGUI,
                        primaryPID: snap.primaryPID,
                        familyKey: snap.familyKey,
                        smoothedEnergyImpact: 0
                    ))
                }
            case .switching:
                break
            }
        }
        return Array(apps.prefix(limit))
    }

    func switchToApp(
        key: String,
        bundleIdentifier: String?,
        pid: Int?,
        name: String? = nil
    ) {
        if let existing = appActionStates[key], existing.locksRow { return }
        rememberSnapshot(key: key, name: name ?? "App", bundleIdentifier: bundleIdentifier, pid: pid ?? 0, isGUI: true)
        appActionTasks[key]?.cancel()
        setAppAction(key, .switching)

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            AppIconLookup.activate(bundleIdentifier: bundleIdentifier, pid: pid)
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            self.clearAppAction(key)
        }
        appActionTasks[key] = task
    }

    func quitApp(
        key: String,
        bundleIdentifier: String?,
        pid: Int?,
        name: String,
        isGUI: Bool = true
    ) {
        if let existing = appActionStates[key], existing.locksRow { return }
        rememberSnapshot(key: key, name: name, bundleIdentifier: bundleIdentifier, pid: pid ?? 0, isGUI: isGUI)
        appActionTasks[key]?.cancel()
        setAppAction(key, .closing(progress: 0.2, stepLabel: "Requesting quit…"))

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            let targets = AppIconLookup.quitMatching(
                bundleIdentifier: bundleIdentifier,
                pid: pid,
                name: name
            )
            let trackedPIDs = targets.isEmpty && pid != nil ? [pid!] : targets

            let pollNanos: UInt64 = 150_000_000
            let maxTicks = 40 // ~6s
            struct CloseMilestone {
                var tick: Int
                var progress: Double
                var label: String
            }
            let milestones: [CloseMilestone] = [
                CloseMilestone(tick: 0, progress: 0.2, label: "Requesting quit…"),
                CloseMilestone(tick: 4, progress: 0.45, label: "Closing…"),
                CloseMilestone(tick: 12, progress: 0.7, label: "Closing…"),
                CloseMilestone(tick: 24, progress: 0.9, label: "Finishing…"),
                CloseMilestone(tick: 36, progress: 0.95, label: "Finishing…")
            ]

            for tick in 0..<maxTicks {
                guard !Task.isCancelled else { return }
                if let milestone = milestones.last(where: { $0.tick <= tick }) {
                    self.setAppAction(key, .closing(progress: milestone.progress, stepLabel: milestone.label))
                }
                if AppIconLookup.allTerminated(pids: trackedPIDs, bundleIdentifier: bundleIdentifier, name: name) {
                    self.setAppAction(key, .closed)
                    if self.selectedCPUAppKey == key {
                        self.selectCPUApp(nil)
                    }
                    self.topCPUMonitor.sampleNow()
                    try? await Task.sleep(nanoseconds: 800_000_000)
                    guard !Task.isCancelled else { return }
                    self.clearAppAction(key)
                    return
                }
                try? await Task.sleep(nanoseconds: pollNanos)
            }

            // Still alive — likely a save sheet / blocked quit.
            self.setAppAction(key, .needsAttention("Waiting on app…"))
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            self.clearAppAction(key)
        }
        appActionTasks[key] = task
    }

    func switchToAIAgent(_ agent: AIAgentStatus) {
        switchToApp(
            key: agent.id,
            bundleIdentifier: agent.bundleIdentifier,
            pid: nil,
            name: agent.name
        )
    }

    func quitAIAgent(_ agent: AIAgentStatus) {
        quitApp(
            key: agent.id,
            bundleIdentifier: agent.bundleIdentifier,
            pid: nil,
            name: agent.name,
            isGUI: true
        )
    }

    // MARK: - CPU icon-ring inspector (windows / profiles)

    func selectCPUApp(_ app: TopCPUApp?) {
        guard let app else {
            selectedCPUAppKey = nil
            inspectorWindowProfiles = []
            inspectorProfilesLoading = false
            inspectorLoadTask?.cancel()
            return
        }
        if selectedCPUAppKey == app.actionKey {
            selectedCPUAppKey = nil
            inspectorWindowProfiles = []
            inspectorProfilesLoading = false
            inspectorLoadTask?.cancel()
            return
        }
        selectedCPUAppKey = app.actionKey
        refreshInspectorProfiles(for: app)
    }

    func selectedCPUApp() -> TopCPUApp? {
        guard let key = selectedCPUAppKey else { return nil }
        return displayedTopCPUApps(limit: 20).first { $0.actionKey == key }
            ?? topCPUApps.first { $0.actionKey == key }
    }

    func refreshInspectorProfiles(for app: TopCPUApp) {
        inspectorLoadTask?.cancel()
        inspectorProfilesLoading = true
        let browserTabs = browserTabsEnabled
        let snapshot = app
        inspectorLoadTask = Task { @MainActor [weak self] in
            let profiles = await withCheckedContinuation { (cont: CheckedContinuation<[AppWindowProfile], Never>) in
                DispatchQueue.global(qos: .userInitiated).async {
                    cont.resume(returning: AppWindowProfileService.profiles(
                        for: snapshot,
                        browserTabsEnabled: browserTabs
                    ))
                }
            }
            guard let self, !Task.isCancelled else { return }
            // Drop stale results if the user selected a different app.
            guard self.selectedCPUAppKey == snapshot.actionKey else { return }
            self.inspectorWindowProfiles = profiles
            self.inspectorProfilesLoading = false
        }
    }

    func windowActionState(for id: String) -> AppRowActionState? {
        windowActionStates[id]
    }

    func focusWindowProfile(_ profile: AppWindowProfile) {
        if let existing = windowActionStates[profile.id], existing.locksRow { return }
        setWindowAction(profile.id, .switching)
        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            AppWindowProfileService.focus(profile)
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled else { return }
            self.setWindowAction(profile.id, nil)
        }
        windowActionTasks[profile.id] = task
    }

    func closeWindowProfile(_ profile: AppWindowProfile) {
        if let existing = windowActionStates[profile.id], existing.locksRow { return }
        setWindowAction(profile.id, .closing(progress: 0.35, stepLabel: "Closing…"))
        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            let ok = AppWindowProfileService.close(profile)
            if ok {
                self.setWindowAction(profile.id, .closing(progress: 0.85, stepLabel: "Closing…"))
                try? await Task.sleep(nanoseconds: 350_000_000)
                self.inspectorWindowProfiles.removeAll { $0.id == profile.id }
                self.setWindowAction(profile.id, .closed)
                try? await Task.sleep(nanoseconds: 500_000_000)
                self.setWindowAction(profile.id, nil)
                if let app = self.selectedCPUApp() {
                    self.refreshInspectorProfiles(for: app)
                }
            } else {
                self.setWindowAction(profile.id, .needsAttention("Couldn't close"))
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                self.setWindowAction(profile.id, nil)
            }
        }
        windowActionTasks[profile.id] = task
    }

    private func setWindowAction(_ key: String, _ state: AppRowActionState?) {
        var next = windowActionStates
        if let state {
            next[key] = state
        } else {
            next.removeValue(forKey: key)
        }
        windowActionStates = next
    }

    private func setAppAction(_ key: String, _ state: AppRowActionState?) {
        // Reassign the whole dictionary so @Published notifies observers.
        var next = appActionStates
        if let state {
            next[key] = state
        } else {
            next.removeValue(forKey: key)
        }
        appActionStates = next
    }

    private func rememberSnapshot(
        key: String,
        name: String,
        bundleIdentifier: String?,
        pid: Int,
        isGUI: Bool
    ) {
        appActionSnapshots[key] = AppActionSnapshot(
            key: key,
            name: name,
            bundleIdentifier: bundleIdentifier,
            primaryPID: pid,
            familyKey: key,
            isGUI: isGUI
        )
    }

    private func clearAppAction(_ key: String) {
        setAppAction(key, nil)
        appActionTasks[key] = nil
        appActionSnapshots[key] = nil
    }
}
