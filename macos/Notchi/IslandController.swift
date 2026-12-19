import AppKit
import Combine
import NotchCore
import QuartzCore
import SwiftUI

private final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

@MainActor
final class IslandController: NSObject {
    unowned let model: AppModel
    private var window: NSPanel?
    private var widthSpring = SpringSolver.Spring1D(value: 186, target: 186, stiffness: 260, damping: 28)
    private var heightSpring = SpringSolver.Spring1D(value: 34, target: 34, stiffness: 260, damping: 28)
    private var link: CADisplayLink?
    private var linkScreenID: String = ""
    private var clickMonitor: Any?
    private var moveMonitor: Any?
    private var cancellable: AnyCancellable?
    private var hoverOpenTask: Task<Void, Never>?
    private var hoverCloseTask: Task<Void, Never>?
    private var pinnedOpen = false
    private var hoverOpen = false

    init(model: AppModel) {
        self.model = model
        super.init()
    }

    func start() {
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        let metrics = NotchMeasure.read(screen)
        widthSpring = SpringSolver.Spring1D(value: metrics.collapsed.width, target: metrics.collapsed.width, stiffness: 260, damping: 28)
        heightSpring = SpringSolver.Spring1D(value: metrics.collapsed.height, target: metrics.collapsed.height, stiffness: 260, damping: 28)

        let panel = NotchPanel(
            contentRect: NSRect(x: 0, y: 0, width: metrics.collapsed.width, height: metrics.collapsed.height),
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

        let host = NSHostingView(rootView: IslandView(model: model, onTogglePin: { [weak self] in
            self?.togglePinned()
        }, onCollapse: { [weak self] in
            self?.collapse()
        }))
        host.wantsLayer = true
        panel.contentView = host
        panel.orderFrontRegardless()
        window = panel

        model.makeNotchKey = { [weak self] in
            self?.makeKeyForInput()
        }

        attachDisplayLink(for: screen)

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
            DispatchQueue.main.async { self?.retarget() }
        }
        retarget()
    }

    func stop() {
        hoverOpenTask?.cancel()
        hoverCloseTask?.cancel()
        link?.invalidate()
        link = nil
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

    private func attachDisplayLink(for screen: NSScreen) {
        let id = NotchScreen.id(screen)
        if link != nil && linkScreenID == id { return }
        link?.invalidate()
        let displayLink = screen.displayLink(target: self, selector: #selector(step(_:)))
        displayLink.add(to: .main, forMode: .common)
        link = displayLink
        linkScreenID = id
    }

    @objc private func screensChanged() {
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        attachDisplayLink(for: screen)
        retarget()
    }

    @objc private func step(_ link: CADisplayLink) {
        let dt = min(0.05, max(0.001, link.targetTimestamp - link.timestamp))
        widthSpring.step(dt: dt)
        heightSpring.step(dt: dt)
        place(width: widthSpring.value, height: heightSpring.value)
        if widthSpring.settled && heightSpring.settled {
            link.isPaused = true
        }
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

    private func handlePointerMoved() {
        guard model.settings.data.notchHoverToOpen, !model.locked, let window else { return }
        // Keep Settings / input tabs pinned open — don't auto-collapse while editing.
        if model.islandExpanded && (model.notchTab == .settings || pinnedOpen) { return }
        let mouse = NSEvent.mouseLocation
        let hitRect = model.islandExpanded
            ? window.frame.insetBy(dx: -16, dy: -16)
            : window.frame.insetBy(dx: -10, dy: -6)
        let inside = hitRect.contains(mouse)

        if inside {
            hoverCloseTask?.cancel()
            hoverCloseTask = nil
            if !model.islandExpanded && hoverOpenTask == nil {
                hoverOpenTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 180_000_000)
                    guard let self, !Task.isCancelled else { return }
                    let nowMouse = NSEvent.mouseLocation
                    if let frame = self.window?.frame, frame.insetBy(dx: -10, dy: -6).contains(nowMouse) {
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
                    try? await Task.sleep(nanoseconds: 420_000_000)
                    guard let self, !Task.isCancelled else { return }
                    let nowMouse = NSEvent.mouseLocation
                    if let frame = self.window?.frame, !frame.insetBy(dx: -16, dy: -16).contains(nowMouse) {
                        self.hoverOpen = false
                        self.model.islandExpanded = false
                    }
                    self.hoverCloseTask = nil
                }
            }
        }
    }

    private func retarget() {
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        attachDisplayLink(for: screen)
        let metrics = NotchMeasure.read(screen)
        let expanded = model.islandExpanded
        let hud = model.hud != nil
        let topClearance: CGFloat = metrics.hasHardwareNotch ? max(30, metrics.collapsed.height) : 14

        var size = metrics.collapsed
        if hud {
            let hudWidth: CGFloat
            switch model.hud {
            case .gesture: hudWidth = max(metrics.collapsed.width + 130, 324)
            case .message(let text): hudWidth = max(metrics.collapsed.width + 110, min(360, CGFloat(text.count) * 8 + 110))
            default: hudWidth = max(metrics.collapsed.width + 110, 290)
            }
            size = CGSize(width: hudWidth, height: topClearance + 46)
        } else if expanded {
            size = expandedSize(topClearance: topClearance, screen: screen)
        } else if !model.pills.isEmpty || !model.topCPUApps.isEmpty || !model.activeAIAgents.isEmpty {
            let wingWidth: CGFloat = 132
            let totalWidth = metrics.collapsed.width + wingWidth * 2 + 28
            size = CGSize(width: min(screen.frame.width - 80, max(metrics.collapsed.width + 80, totalWidth)), height: max(36, metrics.collapsed.height))
        } else {
            size = CGSize(width: max(140, metrics.collapsed.width), height: max(28, metrics.collapsed.height))
        }

        window?.hasShadow = expanded || hud
        widthSpring.target = size.width
        heightSpring.target = size.height
        link?.isPaused = false
        place(width: widthSpring.value, height: heightSpring.value)
    }

    private func expandedSize(topClearance: CGFloat, screen: NSScreen) -> CGSize {
        var h: CGFloat = topClearance + 36 // brand/status
        h += 34 // segmented tab bar
        switch model.notchTab {
        case .today:
            h += 280
            if model.todayOverview.calendarAuthorized { h += 56 }
            if !model.todayOverview.meetings.isEmpty { h += 48 }
            if model.todayOverview.remindersAuthorized { h += CGFloat(min(4, model.todayOverview.reminders.count) * 22) }
            else { h += 36 }
        case .activity:
            h += 170 + CGFloat(min(6, max(1, model.topCPUApps.count)) * 34)
            h += 28 + CGFloat(min(5, max(1, model.activityFeed.count)) * 28)
        case .ai:
            h += 150 + CGFloat(min(5, max(1, model.aiAgents.count)) * 86)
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
        let maxHeight = min(screen.visibleFrame.height * 0.72, 640)
        let width: CGFloat = model.notchTab == .settings ? 520 : 480
        return CGSize(width: min(screen.frame.width - 40, width), height: min(maxHeight, max(220, h)))
    }

    private func place(width: Double, height: Double) {
        guard let window else { return }
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        let w = max(120, width)
        let h = max(26, height)
        // Always anchored flush with the top edge of the display (0pt gap) so the island merges with the hardware notch.
        let frame = NSRect(x: screen.frame.midX - w / 2, y: screen.frame.maxY - h, width: w, height: h)
        window.setFrame(frame, display: true)
    }

    private func collapseIfOutside() {
        guard model.islandExpanded, let window else { return }
        // Don't dismiss Settings mid-edit from an incidental click if the panel is key.
        if model.notchTab == .settings, window.isKeyWindow { return }
        let mouse = NSEvent.mouseLocation
        if !window.frame.insetBy(dx: -12, dy: -12).contains(mouse) {
            collapse()
        }
    }
}

/// Unified hardware-notch-joined Dynamic Island silhouette with concave top ears and continuous bottom corners.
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
        let ear = min(topEarRadius, rect.width * 0.12, rect.height * 0.35)
        let br = min(bottomRadius, (rect.width - ear * 2) * 0.5, rect.height * 0.65)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        // Top-left concave ear curving inward and down
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + ear, y: rect.minY + ear),
            control: CGPoint(x: rect.minX + ear, y: rect.minY)
        )
        // Left edge down to bottom-left corner
        path.addLine(to: CGPoint(x: rect.minX + ear, y: rect.maxY - br))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + ear + br, y: rect.maxY),
            control: CGPoint(x: rect.minX + ear, y: rect.maxY)
        )
        // Bottom edge
        path.addLine(to: CGPoint(x: rect.maxX - ear - br, y: rect.maxY))
        // Bottom-right corner
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - ear, y: rect.maxY - br),
            control: CGPoint(x: rect.maxX - ear, y: rect.maxY)
        )
        // Right edge up to top-right ear
        path.addLine(to: CGPoint(x: rect.maxX - ear, y: rect.minY + ear))
        // Top-right concave ear curving outward to top-right edge
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.maxX - ear, y: rect.minY)
        )
        path.closeSubpath()
        return path
    }
}

struct IslandView: View {
    @ObservedObject var model: AppModel
    var onTogglePin: () -> Void
    var onCollapse: () -> Void

    /// Cursor-tracking ambient glass light (smoothly interpolated).
    @State private var cursorInside = false
    @State private var glowUnit = UnitPoint(x: 0.5, y: 0.12)
    @State private var glowStrength: CGFloat = 0.28

    private static let restGlowUnit = UnitPoint(x: 0.5, y: 0.12)

    private var metrics: NotchMeasure {
        NotchMeasure.read(NotchScreen.screen(id: model.settings.data.displayID))
    }

    private var isActiveSurface: Bool {
        model.hud != nil || model.islandExpanded || !model.pills.isEmpty || !model.topCPUApps.isEmpty || !model.activeAIAgents.isEmpty
    }

    private var showSimulatedHousing: Bool {
        model.settings.data.simulateNotch || !metrics.hasHardwareNotch
    }

    private var earRadius: CGFloat {
        model.islandExpanded ? 14 : 10
    }

    private var bottomRadius: CGFloat {
        model.islandExpanded ? 24 : 16
    }

    private var chrome: Chrome {
        Chrome.forAppearance(model.settings.data.appearance)
    }

    /// Matte Black stays stealth — ambient glow is off / near-invisible.
    private var ambientGlowEnabled: Bool {
        model.settings.data.appearance != .matteBlack
    }

    private var ambientGlowMaxStrength: CGFloat {
        switch model.settings.data.appearance {
        case .matteBlack: return 0.04
        case .light: return 0.22
        case .liquidGlass: return 0.55
        }
    }

    private var ambientRestStrength: CGFloat {
        switch model.settings.data.appearance {
        case .matteBlack: return 0
        case .light: return 0.08
        case .liquidGlass: return 0.28
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                if isActiveSurface || showSimulatedHousing {
                    NotchShape(topEarRadius: earRadius, bottomRadius: bottomRadius)
                        .fill(Color.clear)
                        .background {
                            ZStack {
                                // 1) Native frosted material (Liquid Glass / Light only)
                                if chrome.useMaterial {
                                    LiquidGlassBackdrop(material: .hudWindow, blendingMode: .behindWindow)
                                }

                                // 2) Cursor-tracking ambient light *behind* the solid glass tint
                                if ambientGlowEnabled {
                                    ambientLightLayer(in: geo.size)
                                }

                                // 3) One cohesive solid glass tint (obsidian / black / frosted white)
                                chrome.panelFill
                            }
                            .clipShape(NotchShape(topEarRadius: earRadius, bottomRadius: bottomRadius))
                        }
                        .overlay {
                            NotchShape(topEarRadius: earRadius, bottomRadius: bottomRadius)
                                .stroke(cursorRimStroke(in: geo.size), lineWidth: model.islandExpanded || model.hud != nil ? 0.95 : 0.75)
                        }
                } else {
                    // Invisible hit target directly over the hardware notch for hover/click.
                    NotchShape(topEarRadius: 8, bottomRadius: 14)
                        .fill(Color.black.opacity(0.001))
                }

                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .clipShape(NotchShape(topEarRadius: earRadius, bottomRadius: bottomRadius))
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .onContinuousHover(coordinateSpace: .local) { phase in
                handleContinuousHover(phase, in: geo.size)
            }
            .onTapGesture {
                if model.hud == nil && !model.islandExpanded {
                    onTogglePin()
                }
            }
            .onAppear {
                glowStrength = ambientRestStrength
                if !cursorInside { glowUnit = Self.restGlowUnit }
            }
            .onChange(of: model.settings.data.appearance) { _, _ in
                withAnimation(.easeOut(duration: 0.22)) {
                    glowStrength = cursorInside ? ambientGlowMaxStrength : ambientRestStrength
                    if !cursorInside { glowUnit = Self.restGlowUnit }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.spring(response: 0.38, dampingFraction: 0.86), value: model.notchTab)
        .animation(.spring(response: 0.38, dampingFraction: 0.86), value: model.islandExpanded)
        .animation(.easeInOut(duration: 0.25), value: model.settings.data.appearance)
    }

    // MARK: - Ambient glass light

    private func ambientLightLayer(in size: CGSize) -> some View {
        let cyan = Color(red: 0.22, green: 0.74, blue: 0.97) // #38BDF8
        let indigo = Color(red: 0.39, green: 0.40, blue: 0.95) // #6366F1
        let coreWhite = Color.white
        let radius = max(size.width, size.height) * 0.72

        return ZStack {
            // Soft indigo wash
            RadialGradient(
                colors: [
                    indigo.opacity(0.55 * glowStrength),
                    indigo.opacity(0.12 * glowStrength),
                    Color.clear
                ],
                center: glowUnit,
                startRadius: 0,
                endRadius: radius * 1.15
            )
            .blur(radius: 28)

            // Cyan electric bloom
            RadialGradient(
                colors: [
                    cyan.opacity(0.48 * glowStrength),
                    cyan.opacity(0.10 * glowStrength),
                    Color.clear
                ],
                center: glowUnit,
                startRadius: 0,
                endRadius: radius * 0.85
            )
            .blur(radius: 18)

            // Soft white core
            RadialGradient(
                colors: [
                    coreWhite.opacity(0.32 * glowStrength),
                    coreWhite.opacity(0.06 * glowStrength),
                    Color.clear
                ],
                center: glowUnit,
                startRadius: 0,
                endRadius: radius * 0.38
            )
            .blur(radius: 10)
        }
        .allowsHitTesting(false)
        .opacity(chrome.isLight ? 0.55 : 1)
    }

    private func cursorRimStroke(in size: CGSize) -> some ShapeStyle {
        let base = chrome.stroke
        let highlight = chrome.isLight
            ? Color.black.opacity(0.18)
            : Color(red: 0.70, green: 0.88, blue: 1.0).opacity(0.28)
        let rimRadius = max(size.width, size.height) * 0.95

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
            withAnimation(.easeOut(duration: 0.18)) {
                glowUnit = unit
                glowStrength = ambientGlowMaxStrength
            }
        case .ended:
            cursorInside = false
            withAnimation(.easeOut(duration: 0.45)) {
                glowUnit = Self.restGlowUnit
                glowStrength = ambientRestStrength
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let hud = model.hud {
            hudSurface(hud)
        } else if model.islandExpanded {
            expandedDashboard
        } else if !model.pills.isEmpty || !model.topCPUApps.isEmpty || !model.activeAIAgents.isEmpty {
            collapsedWings
        } else {
            idleHousing
        }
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
                            NotchAppIcon(bundleIdentifier: app.bundleIdentifier, pid: app.id, name: app.name, size: 14)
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
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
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
                Button {
                    model.settings.data.focusManual.toggle()
                    model.system.refreshFocus()
                } label: {
                    Image(systemName: model.focusOn ? "moon.fill" : "moon")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(model.focusOn ? Color.purple : .white.opacity(0.65))
                        .frame(width: 24, height: 22)
                        .background(Capsule().fill(.white.opacity(model.focusOn ? 0.18 : 0.08)))
                }
                .buttonStyle(.plain)
                .help("Toggle Focus")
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
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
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
                    .background(
                        Capsule()
                            .fill(model.notchTab == tab ? .white.opacity(0.16) : .clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Capsule().fill(.white.opacity(0.06)))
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
