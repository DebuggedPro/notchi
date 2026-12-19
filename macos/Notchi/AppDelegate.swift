import AppKit
import Combine
import CoreText
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings: SettingsStore
    let model: AppModel
    private var status: NSStatusItem!
    private var island: IslandController!
    private var lock: LockScreenController!
    private var settingsWindow: NSWindow?
    private var setupWindow: NSWindow?
    private var menuPanel: MenuPanelController!
    private var arrival: NSWindow?
    private var arrivalWatch: AnyCancellable?

    override init() {
        let settings = SettingsStore()
        self.settings = settings
        model = AppModel(settings: settings)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        registerFont()
        model.openSettings = { [weak self] in self?.showSettings() }
        model.openSetup = { [weak self] in self?.showSetup() }
        model.start()
        island = IslandController(model: model)
        island.start()
        lock = LockScreenController(model: model)
        lock.start()
        menuPanel = MenuPanelController(model: model)
        installStatusItem()
        arrivalWatch = model.$showArrival.sink { [weak self] show in
            if show { self?.showArrival() } else { self?.arrival?.orderOut(nil) }
        }
        if !settings.data.setupComplete { showSetup() }
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.stop()
    }

    private func installStatusItem() {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = status.button {
            button.image = MenuIcon.image()
            button.target = self
            button.action = #selector(statusClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc private func statusClicked() {
        guard let button = status.button else { return }
        if NSApp.currentEvent?.type == .rightMouseUp {
            let menu = NSMenu()
            menu.addItem(withTitle: "Lock Screen", action: #selector(lockScreen), keyEquivalent: "l")
            menu.addItem(withTitle: "Settings", action: #selector(openSettingsItem), keyEquivalent: ",")
            menu.addItem(withTitle: "Setup", action: #selector(openSetupItem), keyEquivalent: "")
            menu.addItem(.separator())
            menu.addItem(withTitle: "Quit Notchi", action: #selector(quit), keyEquivalent: "q")
            menu.items.forEach { $0.target = self }
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
        } else {
            menuPanel.toggle(relativeTo: button)
        }
    }

    @objc private func lockScreen() { model.lockNow(automatic: false) }
    @objc private func openSettingsItem() { showSettings() }
    @objc private func openSetupItem() { showSetup() }
    @objc private func quit() { NSApp.terminate(nil) }

    private func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 980, height: 680), styleMask: [.titled, .closable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            window.title = "Notchi"
            window.titlebarAppearsTransparent = true
            window.isOpaque = false
            window.backgroundColor = .clear
            window.contentView = NSHostingView(rootView: SettingsView(model: model, settings: settings))
            window.center()
            window.isReleasedWhenClosed = false
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
    }

    private func showSetup() {
        if setupWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 500, height: 560), styleMask: [.borderless], backing: .buffered, defer: false)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.level = .floating
            window.contentView = NSHostingView(rootView: SetupView(model: model, settings: settings, onDone: { [weak self] in
                self?.setupWindow?.orderOut(nil)
            }))
            window.center()
            window.isReleasedWhenClosed = false
            setupWindow = window
        }
        setupWindow?.makeKeyAndOrderFront(nil)
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
    }

    private func showArrival() {
        let screen = NotchScreen.screen(id: settings.data.displayID)
        if arrival == nil {
            let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
            window.level = .statusBar
            window.isOpaque = false
            window.backgroundColor = .clear
            window.ignoresMouseEvents = true
            window.hasShadow = false
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
            arrival = window
        }
        arrival?.contentView = NSHostingView(rootView: ArrivalOverlay(model: model))
        arrival?.setFrame(screen.frame, display: true)
        arrival?.orderFrontRegardless()
    }

    private func registerFont() {
        let url = Bundle.main.url(forResource: "GreatVibes-Regular", withExtension: "ttf")
            ?? Bundle.main.url(forResource: "GreatVibes-Regular", withExtension: "ttf", subdirectory: "Fonts")
        if let url {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

enum AppHolder {
    static var delegate: AppDelegate?
}

@main
enum NotchiMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        AppHolder.delegate = delegate
        app.delegate = delegate
        app.run()
    }
}
