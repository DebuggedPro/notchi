import AppKit
import Combine
import NotchCore
import QuartzCore
import SwiftUI

private final class NotchPanel: NSPanel {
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

        let host = NSHostingView(rootView: IslandView(model: model, onTogglePin: { [weak self] in
            self?.togglePinned()
        }, onCollapse: { [weak self] in
            self?.collapse()
        }))
        host.wantsLayer = true
        panel.contentView = host
        panel.orderFrontRegardless()
        window = panel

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
    }

    private func handlePointerMoved() {
        guard model.settings.data.notchHoverToOpen, !model.locked, let window else { return }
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
            var h: CGFloat = topClearance + 40 // header
            if model.hasTrack {
                h += model.showLyrics ? 208 : 154
            } else {
                h += 54
            }
            if model.showOutputPicker {
                h += CGFloat(min(4, max(1, model.outputs.count)) * 24 + 28)
            }
            let extraPills = model.pills.filter { $0.id != "music" }
            if !extraPills.isEmpty {
                h += 44
            }
            h += 44 // quick actions footer
            size = CGSize(width: 446, height: h)
        } else if !model.pills.isEmpty {
            let wingWidth: CGFloat = model.pills.count >= 2 ? 128 : 104
            let totalWidth = metrics.collapsed.width + wingWidth * 2 + 24
            size = CGSize(width: min(screen.frame.width - 80, totalWidth), height: max(36, metrics.collapsed.height))
        } else {
            size = CGSize(width: max(140, metrics.collapsed.width), height: max(28, metrics.collapsed.height))
        }

        window?.hasShadow = expanded || hud
        widthSpring.target = size.width
        heightSpring.target = size.height
        link?.isPaused = false
        place(width: widthSpring.value, height: heightSpring.value)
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

    private var metrics: NotchMeasure {
        NotchMeasure.read(NotchScreen.screen(id: model.settings.data.displayID))
    }

    private var isActiveSurface: Bool {
        model.hud != nil || model.islandExpanded || !model.pills.isEmpty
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

    var body: some View {
        ZStack(alignment: .top) {
            if isActiveSurface || showSimulatedHousing {
                NotchShape(topEarRadius: earRadius, bottomRadius: bottomRadius)
                    .fill(Color.black)
                    .overlay {
                        if model.islandExpanded || model.hud != nil {
                            NotchShape(topEarRadius: earRadius, bottomRadius: bottomRadius)
                                .stroke(Color.white.opacity(0.11), lineWidth: 0.75)
                        }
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            if model.hud == nil && !model.islandExpanded {
                onTogglePin()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let hud = model.hud {
            hudSurface(hud)
        } else if model.islandExpanded {
            expandedDashboard
        } else if !model.pills.isEmpty {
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
        return HStack(spacing: 0) {
            if pills.count == 1, let pill = pills.first {
                // Single activity: icon + friendly title on left wing, status/progress on right wing.
                HStack(spacing: 6) {
                    Image(systemName: pill.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(accentColor(for: pill))
                    Text(pill.title)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 18)
                .padding(.trailing, 6)

                Color.clear.frame(width: notchGap)

                HStack(spacing: 6) {
                    if let progress = pill.progress {
                        Circle()
                            .trim(from: 0, to: max(0.06, progress))
                            .stroke(.white, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 12, height: 12)
                    }
                    Text(pill.detail)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.leading, 6)
                .padding(.trailing, 18)
            } else {
                // Multiple activities: first pill on left wing, second pill (+ count badge if 3+) on right wing.
                if let leftPill = pills.first {
                    wingItem(leftPill, alignRight: false)
                        .padding(.leading, 18)
                        .padding(.trailing, 6)
                }
                Color.clear.frame(width: notchGap)
                if pills.count >= 2 {
                    HStack(spacing: 5) {
                        wingItem(pills[1], alignRight: true)
                        if pills.count > 2 {
                            Text("+\(pills.count - 2)")
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(.white.opacity(0.16)))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                    }
                    .padding(.leading, 6)
                    .padding(.trailing, 18)
                }
            }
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
        return .white
    }

    private var expandedDashboard: some View {
        let topPad: CGFloat = metrics.hasHardwareNotch ? max(30, metrics.collapsed.height) : 12
        let extraPills = model.pills.filter { $0.id != "music" }

        return VStack(alignment: .leading, spacing: 10) {
            // Top clearance for physical camera notch
            Spacer().frame(height: topPad - 4)

            // Status & header bar
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(model.portalConnected ? Color.green : Color.white.opacity(0.45))
                        .frame(width: 6, height: 6)
                    Text("Notchi")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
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
                    onCollapse()
                    model.openSettings?()
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.75))
                        .frame(width: 24, height: 22)
                        .background(Capsule().fill(.white.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .help("Open Settings")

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

            // Media Player or compact Now Playing row
            if model.hasTrack {
                PlayerCard(model: model, style: .island)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "music.note")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.65))
                        .frame(width: 30, height: 30)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.white.opacity(0.09)))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Nothing Playing")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(model.outputName)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                    }
                    Spacer()
                    Button { model.player.toggle() } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(.white.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                    Button { model.showOutputPicker.toggle() } label: {
                        Image(systemName: model.outputSymbol)
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.85))
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(.white.opacity(0.1)))
                    }
                    .buttonStyle(.plain)
                    .help("Audio Output")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.07)))

                if model.showOutputPicker {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(model.outputs.prefix(4)) { device in
                            Button { model.player.selectOutput(id: device.id) } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: device.symbol).font(.system(size: 11))
                                    Text(device.name).font(.system(size: 11.5)).lineLimit(1)
                                    Spacer()
                                    if device.name == model.outputName {
                                        Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                                    }
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.08)))
                }
            }

            // Live Activities strip (Portal, Timers, AirPods, active Coding)
            if !extraPills.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(extraPills) { pill in
                            HStack(spacing: 6) {
                                Button { model.activities.open(pill.id) } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: pill.symbol)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(accentColor(for: pill))
                                        Text(pill.title)
                                            .font(.system(size: 11, weight: .semibold))
                                            .lineLimit(1)
                                        Text(pill.detail)
                                            .font(.system(size: 10))
                                            .foregroundStyle(.white.opacity(0.65))
                                            .lineLimit(1)
                                    }
                                }
                                .buttonStyle(.plain)

                                if pill.id == "portal" {
                                    Button { model.portal.revealFolder() } label: {
                                        Image(systemName: "folder")
                                            .font(.system(size: 10))
                                            .foregroundStyle(.white.opacity(0.75))
                                    }
                                    .buttonStyle(.plain)
                                    .help("Open Received Folder")
                                }

                                if pill.id.hasPrefix("timer-"),
                                   let uuid = UUID(uuidString: String(pill.id.dropFirst(6))) {
                                    Button { model.activities.dismiss(uuid) } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.white.opacity(0.7))
                                    }
                                    .buttonStyle(.plain)
                                    .help("Dismiss Timer")
                                }
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(.white.opacity(0.1)))
                        }
                    }
                }
                .frame(height: 32)
            }

            // Quick Actions Footer: Timers, Gestures status, Lock
            HStack(spacing: 6) {
                quickChip("+1m") { model.activities.addTimer(minutes: 1) }
                quickChip("+5m") { model.activities.addTimer(minutes: 5) }
                quickChip("+15m") { model.activities.addTimer(minutes: 15) }

                Spacer()

                Button {
                    onCollapse()
                    model.page = .gestures
                    model.openSettings?()
                } label: {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(model.settings.data.gesturesEnabled ? Color.green : Color.gray)
                            .frame(width: 5, height: 5)
                        Image(systemName: "hand.draw")
                            .font(.system(size: 10))
                        Text("Gestures")
                            .font(.system(size: 10.5, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(.white.opacity(0.1)))
                }
                .buttonStyle(.plain)

                Button {
                    onCollapse()
                    model.lockNow(automatic: false)
                } label: {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(.white.opacity(0.1)))
                }
                .buttonStyle(.plain)
                .help("Lock Screen")
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 14)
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

    private func quickChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Capsule().fill(.white.opacity(0.1)))
        }
        .buttonStyle(.plain)
    }
}
