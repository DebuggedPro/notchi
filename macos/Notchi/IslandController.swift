import AppKit
import Combine
import SwiftUI

// MARK: - Panel

private final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

/// Shared live notch geometry for AppKit hit-testing / hover (screen + window coords).
@MainActor
final class NotchHitBridge {
    weak var panel: NSPanel?
    /// Animated / target notch size used for click-through and hover.
    var notchWidth: CGFloat = 186
    var notchHeight: CGFloat = 34

    /// Notch rect in screen coordinates (AppKit, origin bottom-left).
    var screenRect: CGRect {
        guard let panel else { return .zero }
        let midX = panel.frame.midX
        let topY = panel.frame.maxY
        return CGRect(
            x: midX - notchWidth / 2,
            y: topY - notchHeight,
            width: notchWidth,
            height: notchHeight
        )
    }

    /// Notch rect in the panel contentView's coordinate space.
    var windowRect: CGRect {
        guard let panel else { return .zero }
        let midX = panel.frame.width / 2
        let topY = panel.frame.height
        return CGRect(
            x: midX - notchWidth / 2,
            y: topY - notchHeight,
            width: notchWidth,
            height: notchHeight
        )
    }
}

/// Published size targets for SwiftUI spring animation (window frame stays fixed).
@MainActor
final class NotchLayoutState: ObservableObject {
    @Published var targetWidth: CGFloat = 186
    @Published var targetHeight: CGFloat = 34
    @Published var targetExpandedWidth: CGFloat = 480
    @Published var surface: NotchSurfaceKind = .idle

    enum NotchSurfaceKind: Equatable {
        case idle
        case wings
        case hud
        case expanded
    }
}

/// `NSHostingView` that ignores hits outside the live notch silhouette.
/// Tracking area + mouse-moved forwarding keeps SwiftUI `.onHover` reliable on a non-activating panel.
@MainActor
private final class PassthroughHostingView<Content: View>: NSHostingView<Content> {
    var hitBridge: NotchHitBridge?
    private var hoverTrackingArea: NSTrackingArea?

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let bridge = hitBridge else { return super.hitTest(point) }
        let live = bridge.windowRect.insetBy(dx: -4, dy: -4)
        guard live.width > 1, live.height > 1, live.contains(point) else { return nil }
        return super.hitTest(point)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.acceptsMouseMovedEvents = true
        window?.ignoresMouseEvents = false
        refreshHoverTracking()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        refreshHoverTracking()
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        // Ensure nested SwiftUI hover targets receive continuous mouse-moved while the panel is non-activating.
        self.nextResponder?.mouseMoved(with: event)
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        NotchPointerCursor.reset()
    }

    private func refreshHoverTracking() {
        if let hoverTrackingArea {
            removeTrackingArea(hoverTrackingArea)
            self.hoverTrackingArea = nil
        }
        let options: NSTrackingArea.Options = [
            .activeAlways,
            .mouseMoved,
            .mouseEnteredAndExited,
            .inVisibleRect,
            .enabledDuringMouseDrag
        ]
        let area = NSTrackingArea(rect: .zero, options: options, owner: self, userInfo: nil)
        addTrackingArea(area)
        hoverTrackingArea = area
    }
}

// MARK: - Size math

private enum NotchMotion {
    static let expand = Animation.spring(response: 0.42, dampingFraction: 0.82, blendDuration: 0.12)
    static let collapse = Animation.spring(response: 0.34, dampingFraction: 0.88, blendDuration: 0.10)
    static let tabOrHUD = Animation.spring(response: 0.32, dampingFraction: 0.86, blendDuration: 0.08)
    static let hoverGlow = Animation.interactiveSpring(response: 0.22, dampingFraction: 0.86)

    static let panelWidthMargin: CGFloat = 64
    static let panelHeightMargin: CGFloat = 56
    static let maxNotchWidth: CGFloat = 520
    static let maxNotchHeight: CGFloat = 640
}

private struct NotchLayoutFingerprint: Equatable {
    var expanded: Bool
    var hudKey: String?
    var tab: NotchTab
    var pillCount: Int
    var hasWingsSignal: Bool
    var hasTrack: Bool
    var showLyrics: Bool
    var showOutputPicker: Bool
    var outputCount: Int
    var topCPUCount: Int
    var activeAICount: Int
    var aiAgentCount: Int
    var activityFeedCount: Int
    var usageRowCount: Int
    var calendarAuthorized: Bool
    var meetingCount: Int
    var remindersAuthorized: Bool
    var reminderCount: Int
    var portalProgress: Bool
    var displayID: String
    var simulateNotch: Bool
    var activityScope: AppUsageScope
    var selectedCPUAppKey: String?
    var inspectorProfileCount: Int
}

@MainActor
private enum NotchSizeCalculator {
    static func fingerprint(model: AppModel) -> NotchLayoutFingerprint {
        let overview = model.todayOverview
        let hudKey: String?
        switch model.hud {
        case .none:
            hudKey = nil
        case .message(let text):
            hudKey = "message:\(text.count)"
        case .gesture:
            hudKey = "gesture"
        default:
            hudKey = "meter"
        }
        return NotchLayoutFingerprint(
            expanded: model.islandExpanded,
            hudKey: hudKey,
            tab: model.notchTab,
            pillCount: model.pills.count,
            hasWingsSignal: !model.pills.isEmpty || !model.topCPUApps.isEmpty || !model.activeAIAgents.isEmpty,
            hasTrack: model.hasTrack,
            showLyrics: model.showLyrics,
            showOutputPicker: model.showOutputPicker,
            outputCount: model.outputs.count,
            topCPUCount: min(20, model.topCPUApps.count),
            activeAICount: model.activeAIAgents.count,
            aiAgentCount: min(8, model.aiAgents.count),
            activityFeedCount: min(1, model.appCategoryGroups.count),
            usageRowCount: min(8, max(model.appUsage24h.rows.count, model.appUsageLive.rows.count)),
            calendarAuthorized: overview.calendarAuthorized,
            meetingCount: min(2, overview.meetings.filter { !$0.isAllDay && $0.end > Date() }.count),
            remindersAuthorized: overview.remindersAuthorized,
            reminderCount: min(1, overview.reminders.count),
            portalProgress: model.portalProgress != nil,
            displayID: model.settings.data.displayID,
            simulateNotch: model.settings.data.simulateNotch,
            activityScope: model.activityScope,
            selectedCPUAppKey: model.selectedCPUAppKey,
            inspectorProfileCount: min(8, model.inspectorWindowProfiles.count)
        )
    }

    static func targetSize(model: AppModel, screen: NSScreen, metrics: NotchMeasure) -> (size: CGSize, expandedWidth: CGFloat, surface: NotchLayoutState.NotchSurfaceKind) {
        let topClearance: CGFloat = metrics.hasHardwareNotch ? max(30, metrics.collapsed.height) : 14

        if model.hud != nil {
            let hudWidth: CGFloat
            switch model.hud {
            case .gesture: hudWidth = max(metrics.collapsed.width + 130, 324)
            case .message(let text): hudWidth = max(metrics.collapsed.width + 110, min(360, CGFloat(text.count) * 8 + 110))
            default: hudWidth = max(metrics.collapsed.width + 110, 290)
            }
            return (CGSize(width: hudWidth, height: topClearance + 46), 480, .hud)
        }

        if model.islandExpanded {
            let expanded = expandedSize(model: model, topClearance: topClearance, screen: screen)
            return (expanded.size, expanded.width, .expanded)
        }

        if !model.pills.isEmpty || !model.topCPUApps.isEmpty || !model.activeAIAgents.isEmpty {
            let wingWidth: CGFloat = 132
            let totalWidth = metrics.collapsed.width + wingWidth * 2 + 28
            let size = CGSize(
                width: min(screen.frame.width - 80, max(metrics.collapsed.width + 80, totalWidth)),
                height: max(36, metrics.collapsed.height)
            )
            return (size, 480, .wings)
        }

        let idle = CGSize(width: max(140, metrics.collapsed.width), height: max(28, metrics.collapsed.height))
        return (idle, 480, .idle)
    }

    static func expandedSize(model: AppModel, topClearance: CGFloat, screen: NSScreen) -> (size: CGSize, width: CGFloat) {
        var h: CGFloat = topClearance + 36 // brand/status
        h += 34 // segmented tab bar
        switch model.notchTab {
        case .today:
            // Energy+upcoming (~96) + icon halo runtime (~78) + optional connect (~32) + happening now (~90) + share (~40) + tip (~28)
            h += 172
            if !model.appUsage24h.rows.isEmpty || !model.appUsage7d.rows.isEmpty { h += 78 }
            if !model.todayOverview.calendarAuthorized || !model.todayOverview.remindersAuthorized { h += 34 }
            if !model.activeConversations.isEmpty { h += 28 + CGFloat(min(2, model.activeConversations.count) * 40) }
            if !model.appCategoryGroups.isEmpty { h += 42 }
        case .activity:
            // Live: grouped bar (~64) + 5-col icon ring (up to 4 rows) + optional inspector + tip
            // 24h/7d: halo (~70) + chart (~110) + usage rows
            if model.activityScope == .live {
                h += 64 // grouped consumption
                let appCount = max(1, min(20, model.displayedTopCPUApps(limit: 20).count))
                let gridRows = CGFloat((appCount + 4) / 5)
                h += gridRows * 72
                if model.selectedCPUAppKey != nil {
                    let profileRows = min(8, max(0, model.inspectorWindowProfiles.count))
                    h += 92 + CGFloat(profileRows) * 34
                }
                h += 28 // tip
            } else {
                h += 70 + 110 + CGFloat(min(5, max(1, model.appUsage24h.rows.count)) * 38) + 28
            }
        case .ai:
            // Compact header (~74) + 2-col tiles (~78 each row with Switch/Quit) + active conversations + tip (~28)
            let rows = CGFloat((min(8, max(1, model.aiAgents.count)) + 1) / 2)
            h += 74 + rows * 78 + 28
            if model.aiAgents.isEmpty { h += 20 }
            // Active Conversations section: header + up to 4 compact rows
            let convoCount = min(4, max(1, model.activeConversations.isEmpty ? 1 : model.activeConversations.count))
            h += 34 + CGFloat(convoCount) * 48
        case .media:
            h += model.hasTrack ? (model.showLyrics ? 230 : 180) : 96
            if model.showOutputPicker { h += CGFloat(min(4, max(1, model.outputs.count)) * 24 + 20) }
            h += 40
        case .portal:
            h += 140
            if model.portalProgress != nil { h += 36 }
        case .settings:
            h += 380
        }
        h += 16 // bottom padding
        // Keep Today / CPU / AI crisp while Settings/Media can still grow.
        // AI grows for Active Conversations; panel content scrolls when capped.
        let tabCap: CGFloat
        switch model.notchTab {
        case .today:
            tabCap = 440
        case .activity:
            tabCap = 560
        case .ai:
            tabCap = 520
        default:
            tabCap = NotchMotion.maxNotchHeight
        }
        let maxHeight = min(screen.visibleFrame.height * 0.72, tabCap)
        let width: CGFloat = model.notchTab == .settings ? 520 : 480
        let clampedWidth = min(screen.frame.width - 40, width)
        return (CGSize(width: clampedWidth, height: min(maxHeight, max(220, h))), clampedWidth)
    }

    static func panelSize(for screen: NSScreen) -> CGSize {
        let maxW = min(screen.frame.width - 40, NotchMotion.maxNotchWidth) + NotchMotion.panelWidthMargin
        let maxH = min(screen.visibleFrame.height * 0.72, NotchMotion.maxNotchHeight) + NotchMotion.panelHeightMargin
        return CGSize(width: maxW, height: max(120, maxH))
    }
}

// MARK: - Controller

@MainActor
final class IslandController: NSObject {
    unowned let model: AppModel
    private var window: NSPanel?
    private let layout = NotchLayoutState()
    private let hitBridge = NotchHitBridge()
    private var clickMonitor: Any?
    private var moveMonitor: Any?
    private var cancellable: AnyCancellable?
    private var hoverOpenTask: Task<Void, Never>?
    private var hoverCloseTask: Task<Void, Never>?
    private var pinnedOpen = false
    private var hoverOpen = false
    private var lastFingerprint: NotchLayoutFingerprint?

    init(model: AppModel) {
        self.model = model
        super.init()
    }

    func start() {
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        let metrics = NotchMeasure.read(screen)
        layout.targetWidth = metrics.collapsed.width
        layout.targetHeight = metrics.collapsed.height
        hitBridge.notchWidth = metrics.collapsed.width
        hitBridge.notchHeight = metrics.collapsed.height

        let panelSize = NotchSizeCalculator.panelSize(for: screen)
        let panel = NotchPanel(
            contentRect: NSRect(x: 0, y: 0, width: panelSize.width, height: panelSize.height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 3)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isMovable = false
        panel.becomesKeyOnlyIfNeeded = true
        // Required for SwiftUI `.onHover` / luminous action pills inside a non-activating panel.
        panel.acceptsMouseMovedEvents = true
        panel.ignoresMouseEvents = false

        let host = PassthroughHostingView(rootView: IslandView(
            model: model,
            layout: layout,
            hitBridge: hitBridge,
            onTogglePin: { [weak self] in self?.togglePinned() },
            onCollapse: { [weak self] in self?.collapse() }
        ))
        host.hitBridge = hitBridge
        host.wantsLayer = true
        panel.contentView = host
        hitBridge.panel = panel
        panel.orderFrontRegardless()
        window = panel

        model.makeNotchKey = { [weak self] in
            self?.makeKeyForInput()
        }

        placeFixedPanel(on: screen)

        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.collapseIfOutside() }
        }
        moveMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            Task { @MainActor in self?.handlePointerMoved() }
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        cancellable = model.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.retargetIfNeeded() }
        }
        retargetIfNeeded(force: true)
    }

    func stop() {
        hoverOpenTask?.cancel()
        hoverCloseTask?.cancel()
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        if let moveMonitor { NSEvent.removeMonitor(moveMonitor) }
        NotificationCenter.default.removeObserver(self)
        window?.orderOut(nil)
    }

    func makeKeyForInput() {
        guard let window else { return }
        // Drop nonactivating behavior so toggles/text fields inside Settings work.
        window.styleMask = [.borderless]
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
        window.makeKeyAndOrderFront(nil)
    }

    @objc private func screensChanged() {
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        placeFixedPanel(on: screen)
        retargetIfNeeded(force: true)
    }

    /// Stable, oversized transparent panel — repositioned only on startup / display change.
    private func placeFixedPanel(on screen: NSScreen) {
        guard let window else { return }
        let size = NotchSizeCalculator.panelSize(for: screen)
        let frame = NSRect(
            x: screen.frame.midX - size.width / 2,
            y: screen.frame.maxY - size.height,
            width: size.width,
            height: size.height
        )
        window.setFrame(frame, display: true)
    }

    private func togglePinned() {
        hoverOpenTask?.cancel()
        hoverCloseTask?.cancel()
        if model.islandExpanded {
            collapse()
        } else {
            pinnedOpen = true
            hoverOpen = false
            if model.notchTab == .settings {
                model.notchTab = .today
            }
            model.islandExpanded = true
            model.userCollapsed = false
        }
    }

    private func collapse() {
        hoverOpenTask?.cancel()
        hoverCloseTask?.cancel()
        pinnedOpen = false
        hoverOpen = false
        model.islandExpanded = false
        model.userCollapsed = true
        // Restore nonactivating panel when collapsed so the island stays out of the way.
        window?.styleMask = [.borderless, .nonactivatingPanel]
    }

    private func liveHitRect(expandedPadding: Bool) -> CGRect {
        let inset: CGFloat = expandedPadding ? -16 : -10
        let dy: CGFloat = expandedPadding ? -16 : -6
        return hitBridge.screenRect.insetBy(dx: inset, dy: dy)
    }

    private func handlePointerMoved() {
        guard model.settings.data.notchHoverToOpen, !model.locked else { return }
        // Keep Settings / input tabs pinned open — don't auto-collapse while editing.
        if model.islandExpanded && (model.notchTab == .settings || pinnedOpen) { return }
        let mouse = NSEvent.mouseLocation
        let inside = liveHitRect(expandedPadding: model.islandExpanded).contains(mouse)

        if inside {
            hoverCloseTask?.cancel()
            hoverCloseTask = nil
            if !model.islandExpanded && hoverOpenTask == nil {
                hoverOpenTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 120_000_000)
                    guard let self, !Task.isCancelled else { return }
                    let nowMouse = NSEvent.mouseLocation
                    if self.liveHitRect(expandedPadding: false).contains(nowMouse) {
                        self.hoverOpen = true
                        self.model.islandExpanded = true
                        self.model.userCollapsed = false
                    }
                    self.hoverOpenTask = nil
                }
            }
        } else {
            hoverOpenTask?.cancel()
            hoverOpenTask = nil
            if model.islandExpanded && hoverOpen && !pinnedOpen && hoverCloseTask == nil {
                hoverCloseTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 340_000_000)
                    guard let self, !Task.isCancelled else { return }
                    let nowMouse = NSEvent.mouseLocation
                    if !self.liveHitRect(expandedPadding: true).contains(nowMouse) {
                        self.hoverOpen = false
                        self.model.islandExpanded = false
                    }
                    self.hoverCloseTask = nil
                }
            }
        }
    }

    private func retargetIfNeeded(force: Bool = false) {
        let fingerprint = NotchSizeCalculator.fingerprint(model: model)
        if !force, fingerprint == lastFingerprint { return }
        lastFingerprint = fingerprint

        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        let metrics = NotchMeasure.read(screen)
        let target = NotchSizeCalculator.targetSize(model: model, screen: screen, metrics: metrics)

        layout.targetExpandedWidth = target.expandedWidth
        layout.surface = target.surface
        layout.targetWidth = max(120, target.size.width)
        layout.targetHeight = max(26, target.size.height)

        // Seed hit-testing immediately to the target silhouette (visual springs catch up in SwiftUI).
        hitBridge.notchWidth = layout.targetWidth
        hitBridge.notchHeight = layout.targetHeight
    }

    private func collapseIfOutside() {
        guard model.islandExpanded else { return }
        // Don't dismiss Settings mid-edit from an incidental click if the panel is key.
        if model.notchTab == .settings, window?.isKeyWindow == true { return }
        let mouse = NSEvent.mouseLocation
        if !liveHitRect(expandedPadding: true).insetBy(dx: 4, dy: 4).contains(mouse) {
            collapse()
        }
    }
}

// MARK: - Shape

/// Unified hardware-notch-joined Dynamic Island silhouette with concave top ears and continuous bottom corners.
/// Expanded bottom corners target 24–28pt continuous squircles for an Apple-grade top-notch silhouette.
struct NotchShape: Shape {
    var topEarRadius: CGFloat = 10
    var bottomRadius: CGFloat = 18

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topEarRadius, bottomRadius) }
        set {
            topEarRadius = newValue.first
            bottomRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        // Keep ears symmetrical and flush with the menu-bar edge; clamp so short HUDs stay crisp.
        let ear = min(max(topEarRadius, 0), rect.width * 0.118, max(rect.height * 0.34, 6))
        let br = min(max(bottomRadius, 0), (rect.width - ear * 2) * 0.5, max(rect.height * 0.62, 8))
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        // Top-left concave ear — seamless join into the MacBook menu bar / hardware notch.
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + ear, y: rect.minY + ear),
            control: CGPoint(x: rect.minX + ear, y: rect.minY)
        )
        // Left edge down to bottom-left continuous corner
        path.addLine(to: CGPoint(x: rect.minX + ear, y: rect.maxY - br))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + ear + br, y: rect.maxY),
            control: CGPoint(x: rect.minX + ear, y: rect.maxY)
        )
        // Bottom edge
        path.addLine(to: CGPoint(x: rect.maxX - ear - br, y: rect.maxY))
        // Bottom-right continuous corner
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - ear, y: rect.maxY - br),
            control: CGPoint(x: rect.maxX - ear, y: rect.maxY)
        )
        // Right edge up to top-right ear
        path.addLine(to: CGPoint(x: rect.maxX - ear, y: rect.minY + ear))
        // Top-right concave ear curving outward to the top edge
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.maxX - ear, y: rect.minY)
        )
        path.closeSubpath()
        return path
    }
}

// MARK: - Island view

struct IslandView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var layout: NotchLayoutState
    var hitBridge: NotchHitBridge
    var onTogglePin: () -> Void
    var onCollapse: () -> Void

    /// Clear iOS Glass (default) vs optional Obsidian Liquid Glass tint.
    @AppStorage(GlassStyle.storageKey) private var glassStyleRaw: String = GlassStyle.defaultRawValue

    /// Cursor-tracking ambient glass light (smoothly interpolated).
    @State private var cursorInside = false
    @State private var glowUnit = UnitPoint(x: 0.5, y: 0.12)
    @State private var glowStrength: CGFloat = 0.22

    /// Local animated silhouette (GPU-composited; window frame stays fixed).
    @State private var animWidth: CGFloat = 186
    @State private var animHeight: CGFloat = 34
    @State private var earRadius: CGFloat = 10
    @State private var bottomRadius: CGFloat = 16
    @State private var contentScale: CGFloat = 1
    @State private var contentOpacity: CGFloat = 1

    @Namespace private var tabNamespace

    private static let restGlowUnit = UnitPoint(x: 0.5, y: 0.12)
    /// Expanded continuous bottom corners (24–28pt Apple-grade squircle).
    private static let expandedBottomRadius: CGFloat = 26
    private static let expandedEarRadius: CGFloat = 14
    private static let collapsedBottomRadius: CGFloat = 16
    private static let collapsedEarRadius: CGFloat = 10

    private var glassStyle: GlassStyle {
        GlassStyle(rawStored: glassStyleRaw)
    }

    private var metrics: NotchMeasure {
        NotchMeasure.read(NotchScreen.screen(id: model.settings.data.displayID))
    }

    private var isActiveSurface: Bool {
        layout.surface != .idle
    }

    private var showSimulatedHousing: Bool {
        model.settings.data.simulateNotch || !metrics.hasHardwareNotch
    }

    private var chrome: Chrome {
        Chrome.forAppearance(model.settings.data.appearance, glassStyle: glassStyle)
    }

    /// Matte Black stays stealth — ambient glow is off / near-invisible.
    private var ambientGlowEnabled: Bool {
        model.settings.data.appearance != .matteBlack
    }

    private var ambientGlowMaxStrength: CGFloat {
        switch model.settings.data.appearance {
        case .matteBlack: return 0.04
        case .light: return 0.22
        case .liquidGlass:
            return glassStyle == .clear ? 0.38 : 0.55
        }
    }

    private var ambientRestStrength: CGFloat {
        switch model.settings.data.appearance {
        case .matteBlack: return 0
        case .light: return 0.08
        case .liquidGlass:
            return glassStyle == .clear ? 0.18 : 0.28
        }
    }

    private var sizeAnimation: Animation {
        switch layout.surface {
        case .expanded:
            // Expanding from a smaller surface uses the expand spring; in-tab resizes stay snappier.
            if model.islandExpanded && animHeight > 80 {
                return NotchMotion.tabOrHUD
            }
            return NotchMotion.expand
        case .hud:
            return NotchMotion.tabOrHUD
        case .wings, .idle:
            return NotchMotion.collapse
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.clear

            notchBody
                .frame(width: animWidth, height: animHeight, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear {
            animWidth = layout.targetWidth
            animHeight = layout.targetHeight
            earRadius = model.islandExpanded ? Self.expandedEarRadius : Self.collapsedEarRadius
            bottomRadius = model.islandExpanded ? Self.expandedBottomRadius : Self.collapsedBottomRadius
            glowStrength = ambientRestStrength
            syncHitBridge()
        }
        .onChange(of: layout.targetWidth) { _, _ in animateToTargets() }
        .onChange(of: layout.targetHeight) { _, _ in animateToTargets() }
        .onChange(of: layout.surface) { _, surface in
            animateToTargets()
            animateContentPresence(for: surface)
        }
        .onChange(of: model.settings.data.appearance) { _, _ in
            refreshAmbientForChrome()
        }
        .onChange(of: glassStyleRaw) { _, _ in
            refreshAmbientForChrome()
        }
        .onChange(of: animWidth) { _, _ in syncHitBridge() }
        .onChange(of: animHeight) { _, _ in syncHitBridge() }
    }

    private func refreshAmbientForChrome() {
        withAnimation(.easeOut(duration: 0.22)) {
            glowStrength = cursorInside ? ambientGlowMaxStrength : ambientRestStrength
            if !cursorInside { glowUnit = Self.restGlowUnit }
        }
    }

    private var notchBody: some View {
        let shape = NotchShape(topEarRadius: earRadius, bottomRadius: bottomRadius)
        return GeometryReader { geo in
            ZStack(alignment: .top) {
                if isActiveSurface || showSimulatedHousing {
                    shape
                        .fill(Color.clear)
                        .background {
                            ZStack {
                                // 1) Native Liquid Glass (macOS 26) or clear translucent hudWindow stack
                                NotchLiquidGlassSurface(
                                    chrome: chrome,
                                    glassStyle: glassStyle,
                                    shape: shape
                                )

                                // 2) Cursor-tracking specular ambient light (refined for clear glass)
                                if ambientGlowEnabled {
                                    ambientLightLayer(in: geo.size)
                                }
                            }
                            .clipShape(shape)
                        }
                        .overlay {
                            // Outer 1px specular glass border
                            shape
                                .stroke(
                                    cursorRimStroke(in: geo.size),
                                    lineWidth: layout.surface == .expanded || layout.surface == .hud ? 1.0 : 0.8
                                )
                        }
                        .overlay {
                            // Inner 0.5px rim inset ~1px — curved-glass thickness
                            if chrome.isClearCrystal {
                                shape
                                    .stroke(Color.white.opacity(0.14), lineWidth: 0.5)
                                    .padding(1)
                                    .allowsHitTesting(false)
                            }
                        }
                        .shadow(
                            color: (layout.surface == .expanded || layout.surface == .hud)
                                ? chrome.shadow.opacity(chrome.isClearCrystal ? 0.42 : 0.55)
                                : .clear,
                            radius: chrome.isClearCrystal ? 16 : 18,
                            y: chrome.isClearCrystal ? 8 : 10
                        )
                } else {
                    // Invisible hit target directly over the hardware notch for hover/click.
                    NotchShape(topEarRadius: 8, bottomRadius: 14)
                        .fill(Color.black.opacity(0.001))
                }

                surfaceContent
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                    .clipShape(shape)
                    .clearGlassLegibility(chrome.needsLegibilityShadow && (layout.surface == .expanded || layout.surface == .hud))
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(shape)
            .onContinuousHover(coordinateSpace: .local) { phase in
                handleContinuousHover(phase, in: geo.size)
            }
            .onTapGesture {
                if model.hud == nil && !model.islandExpanded {
                    onTogglePin()
                }
            }
        }
    }

    // MARK: - Motion helpers

    private func animateToTargets() {
        let expanding = layout.targetWidth > animWidth + 8 || layout.targetHeight > animHeight + 8
        let animation: Animation = {
            switch layout.surface {
            case .expanded:
                return expanding ? NotchMotion.expand : NotchMotion.tabOrHUD
            case .hud:
                return NotchMotion.tabOrHUD
            case .wings, .idle:
                return NotchMotion.collapse
            }
        }()

        withAnimation(animation) {
            animWidth = layout.targetWidth
            animHeight = layout.targetHeight
            earRadius = (layout.surface == .expanded) ? Self.expandedEarRadius : Self.collapsedEarRadius
            bottomRadius = (layout.surface == .expanded) ? Self.expandedBottomRadius : Self.collapsedBottomRadius
        }
        syncHitBridge()
    }

    private func animateContentPresence(for surface: NotchLayoutState.NotchSurfaceKind) {
        switch surface {
        case .expanded:
            contentScale = 0.96
            contentOpacity = 0
            withAnimation(NotchMotion.expand) {
                contentScale = 1
                contentOpacity = 1
            }
        case .hud, .wings:
            withAnimation(NotchMotion.tabOrHUD) {
                contentScale = 1
                contentOpacity = 1
            }
        case .idle:
            withAnimation(NotchMotion.collapse) {
                contentOpacity = 1
                contentScale = 1
            }
        }
    }

    private func syncHitBridge() {
        hitBridge.notchWidth = animWidth
        hitBridge.notchHeight = animHeight
    }

    // MARK: - Ambient glass light (no Gaussian blur — multi-stop soft gradients)

    private func ambientLightLayer(in size: CGSize) -> some View {
        let cyan = Color(red: 0.22, green: 0.74, blue: 0.97) // #38BDF8
        let indigo = Color(red: 0.39, green: 0.40, blue: 0.95) // #6366F1
        let coreWhite = Color.white
        let radius = max(size.width, size.height) * 0.72
        // Clear glass: softer specular glance; Obsidian keeps the richer bloom.
        let colorScale: CGFloat = chrome.isClearCrystal ? 0.55 : 1.0
        let whiteScale: CGFloat = chrome.isClearCrystal ? 1.15 : 1.0

        return ZStack {
            // Soft indigo wash
            RadialGradient(
                stops: [
                    .init(color: indigo.opacity(0.50 * glowStrength * colorScale), location: 0),
                    .init(color: indigo.opacity(0.22 * glowStrength * colorScale), location: 0.28),
                    .init(color: indigo.opacity(0.08 * glowStrength * colorScale), location: 0.55),
                    .init(color: indigo.opacity(0.02 * glowStrength * colorScale), location: 0.78),
                    .init(color: .clear, location: 1)
                ],
                center: glowUnit,
                startRadius: 0,
                endRadius: radius * 1.15
            )

            // Cyan electric bloom
            RadialGradient(
                stops: [
                    .init(color: cyan.opacity(0.42 * glowStrength * colorScale), location: 0),
                    .init(color: cyan.opacity(0.18 * glowStrength * colorScale), location: 0.32),
                    .init(color: cyan.opacity(0.06 * glowStrength * colorScale), location: 0.58),
                    .init(color: cyan.opacity(0.015 * glowStrength * colorScale), location: 0.8),
                    .init(color: .clear, location: 1)
                ],
                center: glowUnit,
                startRadius: 0,
                endRadius: radius * 0.85
            )

            // Soft white specular core — light glancing across clear glass
            RadialGradient(
                stops: [
                    .init(color: coreWhite.opacity(0.28 * glowStrength * whiteScale), location: 0),
                    .init(color: coreWhite.opacity(0.12 * glowStrength * whiteScale), location: 0.25),
                    .init(color: coreWhite.opacity(0.04 * glowStrength * whiteScale), location: 0.55),
                    .init(color: coreWhite.opacity(0.01 * glowStrength * whiteScale), location: 0.78),
                    .init(color: .clear, location: 1)
                ],
                center: glowUnit,
                startRadius: 0,
                endRadius: radius * (chrome.isClearCrystal ? 0.32 : 0.38)
            )
        }
        .allowsHitTesting(false)
        .opacity(chrome.isLight ? 0.55 : 1)
        .animation(NotchMotion.hoverGlow, value: glowUnit)
        .animation(NotchMotion.hoverGlow, value: glowStrength)
    }

    private func cursorRimStroke(in size: CGSize) -> some ShapeStyle {
        let rimRadius = max(size.width, size.height) * 0.95

        if chrome.isClearCrystal {
            let highlight = Color.white.opacity(0.55)
            let ice = Color(red: 0.72, green: 0.92, blue: 1.0).opacity(0.32)
            if !ambientGlowEnabled || glowStrength < 0.05 {
                return AnyShapeStyle(chrome.specularRim)
            }
            return AnyShapeStyle(
                RadialGradient(
                    colors: [
                        highlight.opacity(min(1, glowStrength * 1.25)),
                        ice,
                        Color.white.opacity(0.18)
                    ],
                    center: glowUnit,
                    startRadius: 0,
                    endRadius: rimRadius
                )
            )
        }

        let base = chrome.stroke
        let highlight = chrome.isLight
            ? Color.black.opacity(0.18)
            : Color(red: 0.70, green: 0.88, blue: 1.0).opacity(0.28)

        if !ambientGlowEnabled || glowStrength < 0.05 {
            return AnyShapeStyle(base)
        }

        return AnyShapeStyle(
            RadialGradient(
                colors: [
                    highlight.opacity(min(1, glowStrength * 1.15)),
                    base,
                    base.opacity(0.85)
                ],
                center: glowUnit,
                startRadius: 0,
                endRadius: rimRadius
            )
        )
    }

    private func handleContinuousHover(_ phase: HoverPhase, in size: CGSize) {
        switch phase {
        case .active(let point):
            let unit = UnitPoint(
                x: min(1, max(0, point.x / max(size.width, 1))),
                y: min(1, max(0, point.y / max(size.height, 1)))
            )
            cursorInside = true
            glowUnit = unit
            glowStrength = ambientGlowMaxStrength
        case .ended:
            cursorInside = false
            withAnimation(.easeOut(duration: 0.45)) {
                glowUnit = Self.restGlowUnit
                glowStrength = ambientRestStrength
            }
        }
    }

    // MARK: - Surfaces

    @ViewBuilder
    private var surfaceContent: some View {
        ZStack(alignment: .top) {
            if layout.surface == .hud, let hud = model.hud {
                hudSurface(hud)
                    .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
            } else if layout.surface == .expanded {
                expandedDashboard
                    .frame(width: layout.targetExpandedWidth, alignment: .top)
                    .scaleEffect(contentScale, anchor: .top)
                    .opacity(contentOpacity)
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            } else if layout.surface == .wings {
                collapsedWings
                    .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
            } else {
                idleHousing
                    .transition(.opacity)
            }
        }
        .animation(sizeAnimation, value: layout.surface)
    }

    private var idleHousing: some View {
        Group {
            if showSimulatedHousing {
                Circle()
                    .fill(.white.opacity(0.16))
                    .frame(width: 7, height: 7)
                    .padding(.top, max(8, (metrics.collapsed.height - 7) / 2))
            } else {
                Color.clear
            }
        }
    }

    private func hudSurface(_ kind: HUDKind) -> some View {
        let topPad: CGFloat = metrics.hasHardwareNotch ? max(28, metrics.collapsed.height - 2) : 10
        return VStack(spacing: 0) {
            Spacer().frame(height: topPad)
            HUDView(kind: kind, embeddedInNotch: true)
                .padding(.horizontal, 18)
            Spacer(minLength: 4)
        }
    }

    /// Unified single-island wing layout wrapping left and right around the physical camera notch.
    private var collapsedWings: some View {
        let notchGap = max(120, metrics.collapsed.width)
        let pills = model.pills
        let cpuApps = Array(model.topCPUApps.prefix(3))
        return HStack(spacing: 0) {
            // Left wing: live activity or CPU icons
            HStack(spacing: 6) {
                if !cpuApps.isEmpty {
                    HStack(spacing: -4) {
                        ForEach(cpuApps) { app in
                            NotchAppIcon(bundleIdentifier: app.bundleIdentifier, pid: app.primaryPID, name: app.name, size: 14)
                                .overlay {
                                    if app.spike {
                                        Circle()
                                            .stroke(Color.orange, lineWidth: 1.2)
                                            .frame(width: 16, height: 16)
                                    }
                                }
                        }
                    }
                    if model.cpuSpike {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 5, height: 5)
                            .shadow(color: .orange.opacity(0.8), radius: 3)
                    }
                } else if let leftPill = pills.first {
                    Image(systemName: leftPill.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(accentColor(for: leftPill))
                    Text(leftPill.title)
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 16)
            .padding(.trailing, 6)

            Color.clear.frame(width: notchGap)

            // Right wing: AI pulse / meeting / activity detail
            HStack(spacing: 6) {
                if let agent = model.activeAIAgents.first {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(agent.state == "Thinking" ? Color.orange : Color(red: 0.72, green: 0.55, blue: 1.0))
                            .frame(width: 5, height: 5)
                        Text(agent.name)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white.opacity(0.9))
                } else if pills.count >= 2 {
                    wingItem(pills[1], alignRight: true)
                    if pills.count > 2 {
                        Text("+\(pills.count - 2)")
                            .font(.system(size: 9.5, weight: .bold, design: .rounded))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(.white.opacity(0.16)))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                } else if let next = model.todayOverview.nextMeeting {
                    let minutes = Int(next.start.timeIntervalSinceNow / 60)
                    if minutes <= 45 {
                        Image(systemName: "calendar")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.green)
                        Text(minutes <= 0 ? "Now" : "\(minutes)m")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                } else if let pill = pills.first {
                    Text(pill.detail)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.leading, 6)
            .padding(.trailing, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func wingItem(_ pill: LivePill, alignRight: Bool) -> some View {
        Button { model.activities.open(pill.id) } label: {
            HStack(spacing: 5) {
                if !alignRight {
                    Image(systemName: pill.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(accentColor(for: pill))
                }
                VStack(alignment: alignRight ? .trailing : .leading, spacing: 0) {
                    Text(pill.title)
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                    Text(pill.detail)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(1)
                }
                if alignRight {
                    Image(systemName: pill.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(accentColor(for: pill))
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: alignRight ? .trailing : .leading)
        }
        .buttonStyle(.plain)
    }

    private func accentColor(for pill: LivePill) -> Color {
        if pill.id == "portal" { return Color(red: 0.45, green: 0.78, blue: 1.0) }
        if pill.id.hasPrefix("timer") { return Color.orange }
        if pill.id == "music" { return Color(red: 0.98, green: 0.42, blue: 0.62) }
        if pill.id == "airpods" { return Color.green }
        if pill.id.hasPrefix("ai-") { return Color(red: 0.72, green: 0.55, blue: 1.0) }
        if pill.id.hasPrefix("cpu") { return Color.orange }
        if pill.id.hasPrefix("meeting") { return Color.green }
        return .white
    }

    /// Laid out at fixed `targetExpandedWidth` so text never reflows while the clip unfurls.
    private var expandedDashboard: some View {
        let topPad: CGFloat = metrics.hasHardwareNotch ? max(30, metrics.collapsed.height) : 12

        return VStack(alignment: .leading, spacing: 8) {
            Spacer().frame(height: topPad - 4)

            headerBar

            tabBar

            ScrollView(.vertical, showsIndicators: false) {
                tabContent
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 4)
                    .id(model.notchTab)
                    .transition(.opacity.combined(with: .offset(y: 4)))
            }
            .animation(NotchMotion.tabOrHUD, value: model.notchTab)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .frame(width: layout.targetExpandedWidth, alignment: .topLeading)
    }

    private var headerBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(model.portalConnected ? Color.green : Color.white.opacity(0.45))
                    .frame(width: 6, height: 6)
                Text("Notchi")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
            }

            if model.settings.data.showBattery, let pct = model.batteryPercent {
                statusBadge(
                    symbol: model.charging ? "bolt.fill" : "battery.75",
                    text: "\(pct)%",
                    tint: model.charging ? .green : (pct <= 20 ? .orange : .white.opacity(0.8))
                )
            }

            if model.settings.data.showWeather, model.weatherText != "--" {
                statusBadge(symbol: model.weatherSymbol, text: model.weatherText, tint: .white.opacity(0.85))
            }

            if model.pendingActivityCount > 0 {
                statusBadge(symbol: "bell.fill", text: "\(model.pendingActivityCount)", tint: .orange)
            }

            if !model.activeAIAgents.isEmpty {
                statusBadge(symbol: "sparkles", text: "\(model.activeAIAgents.count)", tint: Color(red: 0.72, green: 0.55, blue: 1.0))
            }

            Spacer()

            if model.settings.data.showFocus {
                FocusTogglePill(isOn: model.focusOn) {
                    model.settings.data.focusManual.toggle()
                    model.system.refreshFocus()
                }
            }

            Button {
                model.openSettingsInNotch()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(model.notchTab == .settings ? .white : .white.opacity(0.75))
                    .frame(width: 24, height: 22)
                    .background(Capsule().fill(.white.opacity(model.notchTab == .settings ? 0.18 : 0.08)))
            }
            .buttonStyle(.plain)
            .help("Settings")

            Button { onCollapse() } label: {
                Image(systemName: "chevron.up")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 24, height: 22)
                    .background(Capsule().fill(.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .help("Collapse Notch")
        }
    }

    private var tabBar: some View {
        HStack(spacing: 3) {
            ForEach(NotchTab.allCases) { tab in
                Button {
                    withAnimation(NotchMotion.tabOrHUD) {
                        model.notchTab = tab
                    }
                    if tab == .settings {
                        model.makeNotchKey?()
                    }
                } label: {
                    HStack(spacing: 4) {
                        // Settings uses label only — header already has the gear.
                        if tab.showsSymbolInTabBar {
                            Image(systemName: tab.symbol)
                                .font(.system(size: 9, weight: .bold))
                        }
                        Text(tab.shortTitle)
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(model.notchTab == tab ? .white : .white.opacity(0.5))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background {
                        if model.notchTab == tab {
                            Capsule()
                                .fill(chrome.activePillFill)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(chrome.activePillRim, lineWidth: chrome.isClearCrystal ? 0.9 : 0)
                                )
                                .shadow(
                                    color: chrome.isClearCrystal ? Color.black.opacity(0.28) : .clear,
                                    radius: 3,
                                    y: 1
                                )
                                .matchedGeometryEffect(id: "notchTabPill", in: tabNamespace)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(
            Capsule()
                .fill(chrome.isClearCrystal ? Color.white.opacity(0.08) : Color.white.opacity(0.06))
        )
    }

    @ViewBuilder
    private var tabContent: some View {
        switch model.notchTab {
        case .today:
            NotchTodayTab(model: model)
        case .activity:
            NotchActivityTab(model: model)
        case .ai:
            NotchAITab(model: model)
        case .media:
            NotchMediaTab(model: model)
        case .portal:
            NotchPortalTab(model: model)
        case .settings:
            NotchSettingsTab(model: model, settings: model.settings)
        }
    }

    private func statusBadge(symbol: String, text: String, tint: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.system(size: 10))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Capsule().fill(.white.opacity(0.08)))
    }
}
