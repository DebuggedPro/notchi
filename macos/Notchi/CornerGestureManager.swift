import AppKit
import ApplicationServices
import Carbon.HIToolbox
import Foundation

struct AppChoice: Identifiable, Hashable {
    var id: String { bundleID }
    var bundleID: String
    var name: String
}

@MainActor
final class CornerGestureManager {
    unowned let model: AppModel
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var activeCorner: ScreenCorner?
    private var accumX: CGFloat = 0
    private var accumY: CGFloat = 0
    private var wheelTicks: CGFloat = 0
    private var lastScrollAt = Date.distantPast
    private var lastTriggerAt = Date.distantPast
    private var triggeredThisGesture = false

    private static let protectedBundleIDs: Set<String> = [
        "com.apple.finder",
        "com.apple.dock",
        "com.apple.loginwindow",
        "com.apple.SystemUIServer",
        "com.apple.WindowServer",
        "com.apple.notificationcenterui"
    ]

    init(model: AppModel) {
        self.model = model
    }

    static func isAccessibilityTrusted() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    /// Explicit user action — may show the Accessibility trust dialog.
    @discardableResult
    static func requestAccessibilityPrompt() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func availableApps() -> [AppChoice] {
        var byID: [String: AppChoice] = [:]
        let selfID = Bundle.main.bundleIdentifier ?? ""
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            guard let id = app.bundleIdentifier, !id.isEmpty, id != selfID, !protectedBundleIDs.contains(id) else { continue }
            let name = app.localizedName ?? id
            byID[id] = AppChoice(bundleID: id, name: name)
        }
        let appDirs = [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true)
        ]
        for dir in appDirs {
            guard let items = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { continue }
            for url in items where url.pathExtension.lowercased() == "app" {
                guard let bundle = Bundle(url: url),
                      let id = bundle.bundleIdentifier,
                      !id.isEmpty,
                      id != selfID,
                      !protectedBundleIDs.contains(id),
                      byID[id] == nil else { continue }
                let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? url.deletingPathExtension().lastPathComponent
                byID[id] = AppChoice(bundleID: id, name: name)
            }
        }
        return byID.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func start() {
        stop()
        refreshAccessibility()
        let mask: NSEvent.EventTypeMask = [.scrollWheel, .otherMouseDown, .leftMouseDown, .mouseMoved]
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            Task { @MainActor in self?.handle(event) }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            Task { @MainActor in self?.handle(event) }
            return event
        }
    }

    func stop() {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        globalMonitor = nil
        localMonitor = nil
        resetAccumulators()
    }

    func refreshAccessibility() {
        model.accessibilityGranted = Self.isAccessibilityTrusted()
    }

    private func handle(_ event: NSEvent) {
        let settings = model.settings.data
        guard settings.gesturesEnabled, !model.locked else { return }

        let mouse = NSEvent.mouseLocation
        let corner = cornerFor(point: mouse, size: CGFloat(max(24, min(120, settings.gestureCornerSize))))

        switch event.type {
        case .mouseMoved:
            if corner != activeCorner {
                activeCorner = corner
                resetAccumulators()
            }
        case .scrollWheel:
            guard settings.gestureSwipeScrollEnabled else { return }
            guard let corner else {
                resetAccumulators()
                return
            }
            handleScroll(event, in: corner, threshold: CGFloat(max(20, min(120, settings.gestureThreshold))))
        case .otherMouseDown:
            guard settings.gestureMouseClickEnabled, event.buttonNumber == 2, let corner else { return }
            trigger(corner: corner, via: "Middle-click")
        case .leftMouseDown:
            guard settings.gestureMouseClickEnabled,
                  event.modifierFlags.intersection([.option, .command, .control, .shift]) == .option,
                  let corner else { return }
            trigger(corner: corner, via: "⌥+Click")
        default:
            break
        }
    }

    private func handleScroll(_ event: NSEvent, in corner: ScreenCorner, threshold: CGFloat) {
        // Ignore inertial momentum so one flick never fires twice.
        if event.momentumPhase != [] { return }

        if event.phase == .began || corner != activeCorner {
            activeCorner = corner
            accumX = 0
            accumY = 0
            wheelTicks = 0
            triggeredThisGesture = false
        }

        if event.phase == .ended || event.phase == .cancelled {
            resetAccumulators()
            return
        }

        if triggeredThisGesture { return }

        if event.hasPreciseScrollingDeltas {
            // Trackpad two-finger swipe inside corner zone.
            accumX += event.scrollingDeltaX
            accumY += event.scrollingDeltaY
            let magnitude = hypot(accumX, accumY)
            if magnitude >= threshold {
                triggeredThisGesture = true
                trigger(corner: corner, via: "Trackpad swipe")
            }
        } else {
            // Stepped mouse scroll wheel flick inside corner zone.
            let now = Date()
            if now.timeIntervalSince(lastScrollAt) > 0.35 {
                wheelTicks = 0
            }
            lastScrollAt = now
            wheelTicks += abs(event.scrollingDeltaY) + abs(event.scrollingDeltaX)
            if wheelTicks >= 2.0 {
                triggeredThisGesture = true
                wheelTicks = 0
                trigger(corner: corner, via: "Mouse scroll")
            }
        }
    }

    private func resetAccumulators() {
        accumX = 0
        accumY = 0
        wheelTicks = 0
        triggeredThisGesture = false
    }

    private func cornerFor(point: NSPoint, size: CGFloat) -> ScreenCorner? {
        for screen in NSScreen.screens {
            let f = screen.frame
            guard f.insetBy(dx: -2, dy: -2).contains(point) else { continue }
            let nearLeft = point.x <= f.minX + size
            let nearRight = point.x >= f.maxX - size
            let nearTop = point.y >= f.maxY - size
            let nearBottom = point.y <= f.minY + size
            if nearTop && nearLeft { return .topLeft }
            if nearTop && nearRight { return .topRight }
            if nearBottom && nearLeft { return .bottomLeft }
            if nearBottom && nearRight { return .bottomRight }
        }
        return nil
    }

    private func trigger(corner: ScreenCorner, via source: String) {
        let now = Date()
        guard now.timeIntervalSince(lastTriggerAt) >= 1.1 else { return }
        let binding = model.settings.data.binding(for: corner)
        guard binding.action != .none else { return }
        lastTriggerAt = now
        Haptics.play(model.settings.data.haptic)
        execute(binding: binding, corner: corner, via: source)
    }

    func execute(binding: CornerBinding, corner: ScreenCorner? = nil, via source: String = "Manual") {
        let action = binding.action
        guard action != .none else { return }
        refreshAccessibility()

        if action.needsAccessibility && !model.accessibilityGranted {
            model.lastGestureStatus = "Accessibility permission needed for \(action.shortTitle)"
            model.showHUD(.gesture(symbol: "hand.raised.fill", title: "Enable Accessibility", target: "Settings → Gestures"))
            return
        }

        let frontApp = NSWorkspace.shared.frontmostApplication
        let frontName = frontApp?.localizedName ?? "Front App"
        let selfID = Bundle.main.bundleIdentifier ?? ""

        switch action {
        case .none:
            return

        case .closeTab:
            guard let frontApp, frontApp.bundleIdentifier != selfID else {
                model.showHUD(.gesture(symbol: action.symbol, title: "Close Tab", target: "Switch to target app"))
                return
            }
            sendShortcut(keyCode: CGKeyCode(kVK_ANSI_W), flags: .maskCommand)
            record(symbol: action.symbol, title: "Close Tab", target: frontName, corner: corner, via: source)

        case .closeWindow:
            guard let frontApp, frontApp.bundleIdentifier != selfID else {
                model.showHUD(.gesture(symbol: action.symbol, title: "Close Window", target: "Switch to target app"))
                return
            }
            if !pressWindowButton(pid: frontApp.processIdentifier, attribute: kAXCloseButtonAttribute as CFString) {
                sendShortcut(keyCode: CGKeyCode(kVK_ANSI_W), flags: [.maskCommand, .maskShift])
            }
            record(symbol: action.symbol, title: "Close Window", target: frontName, corner: corner, via: source)

        case .quitFrontApp:
            guard let frontApp,
                  let bundleID = frontApp.bundleIdentifier,
                  bundleID != selfID,
                  !Self.protectedBundleIDs.contains(bundleID) else {
                model.showHUD(.gesture(symbol: "shield.fill", title: "Protected App", target: frontName))
                return
            }
            // Graceful quit only — allows unsaved-document prompts, never forceTerminate().
            let ok = frontApp.terminate()
            let label = ok ? "Quit App" : "Quit Requested"
            record(symbol: action.symbol, title: label, target: frontName, corner: corner, via: source)

        case .quitSpecificApp:
            let targetID = binding.targetAppBundleID
            let targetName = binding.targetAppName
            guard !targetID.isEmpty else {
                model.showHUD(.gesture(symbol: action.symbol, title: "No App Selected", target: "Pick app in Gestures"))
                return
            }
            guard targetID != selfID, !Self.protectedBundleIDs.contains(targetID) else {
                model.showHUD(.gesture(symbol: "shield.fill", title: "Protected App", target: targetName))
                return
            }
            if let app = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == targetID }) {
                _ = app.terminate()
                record(symbol: action.symbol, title: "Quit App", target: app.localizedName ?? targetName, corner: corner, via: source)
            } else {
                let display = targetName.isEmpty ? targetID : targetName
                record(symbol: action.symbol, title: "Not Running", target: display, corner: corner, via: source)
            }

        case .dismissPopup:
            let target = dismissFrontDialogOrNotification(frontApp: frontApp)
            record(symbol: action.symbol, title: "Dismissed", target: target, corner: corner, via: source)

        case .hideFrontApp:
            guard let frontApp, frontApp.bundleIdentifier != selfID else { return }
            frontApp.hide()
            record(symbol: action.symbol, title: "Hide App", target: frontName, corner: corner, via: source)

        case .minimizeWindow:
            guard let frontApp, frontApp.bundleIdentifier != selfID else { return }
            if !pressWindowButton(pid: frontApp.processIdentifier, attribute: kAXMinimizeButtonAttribute as CFString) {
                sendShortcut(keyCode: CGKeyCode(kVK_ANSI_M), flags: .maskCommand)
            }
            record(symbol: action.symbol, title: "Minimize", target: frontName, corner: corner, via: source)

        case .toggleNotch:
            model.toggleIsland()
            record(symbol: action.symbol, title: model.islandExpanded ? "Notch Opened" : "Notch Closed", target: "Notchi", corner: corner, via: source)

        case .lockScreen:
            if model.lockNow(automatic: false) {
                model.lastGestureStatus = "Locked screen (\(source))"
            }
        }
    }

    private func record(symbol: String, title: String, target: String, corner: ScreenCorner?, via source: String) {
        let whereText = corner.map { "\($0.shortTitle) • \(source)" } ?? source
        model.lastGestureStatus = "\(title) → \(target) (\(whereText))"
        model.showHUD(.gesture(symbol: symbol, title: title, target: target))
    }

    private func sendShortcut(keyCode: CGKeyCode, flags: CGEventFlags) {
        guard let source = CGEventSource(stateID: .hidSystemState),
              let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) else { return }
        down.flags = flags
        up.flags = flags
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    private func pressWindowButton(pid: pid_t, attribute: CFString) -> Bool {
        let appElement = AXUIElementCreateApplication(pid)
        var windowObj: AnyObject?
        guard AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &windowObj) == .success,
              let windowObj else { return false }
        let windowElement = windowObj as! AXUIElement
        var buttonObj: AnyObject?
        guard AXUIElementCopyAttributeValue(windowElement, attribute, &buttonObj) == .success,
              let buttonObj else { return false }
        let buttonElement = buttonObj as! AXUIElement
        return AXUIElementPerformAction(buttonElement, kAXPressAction as CFString) == .success
    }

    private func dismissFrontDialogOrNotification(frontApp: NSRunningApplication?) -> String {
        // 1. Try NotificationCenter banners/alerts if visible.
        if let ncApp = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == "com.apple.notificationcenterui" }) {
            let ncElement = AXUIElementCreateApplication(ncApp.processIdentifier)
            var windowsObj: AnyObject?
            if AXUIElementCopyAttributeValue(ncElement, kAXWindowsAttribute as CFString, &windowsObj) == .success,
               let windows = windowsObj as? [AXUIElement], !windows.isEmpty {
                for win in windows {
                    if pressCancelOrClose(in: win) {
                        return "Notification"
                    }
                }
            }
        }

        // 2. Try focused sheet or dialog cancel button in frontmost app.
        if let frontApp {
            let appElement = AXUIElementCreateApplication(frontApp.processIdentifier)
            var windowObj: AnyObject?
            if AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &windowObj) == .success,
               let windowObj {
                let win = windowObj as! AXUIElement
                var sheetsObj: AnyObject?
                if AXUIElementCopyAttributeValue(win, "AXSheets" as CFString, &sheetsObj) == .success,
                   let sheets = sheetsObj as? [AXUIElement], let sheet = sheets.first {
                    if pressCancelOrClose(in: sheet) {
                        return "\(frontApp.localizedName ?? "App") Sheet"
                    }
                }
                if pressCancelOrClose(in: win) {
                    return "\(frontApp.localizedName ?? "App") Dialog"
                }
            }
        }

        // 3. Fallback: Escape key to dismiss active popover/dialog.
        sendShortcut(keyCode: CGKeyCode(kVK_Escape), flags: [])
        return frontApp?.localizedName ?? "Front Popup"
    }

    private func pressCancelOrClose(in element: AXUIElement) -> Bool {
        var cancelObj: AnyObject?
        if AXUIElementCopyAttributeValue(element, kAXCancelButtonAttribute as CFString, &cancelObj) == .success,
           let cancelObj {
            if AXUIElementPerformAction(cancelObj as! AXUIElement, kAXPressAction as CFString) == .success {
                return true
            }
        }
        return false
    }
}
