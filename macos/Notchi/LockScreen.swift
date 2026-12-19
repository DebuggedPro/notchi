import AppKit
import Combine
import LocalAuthentication
import SwiftUI

@MainActor
final class LockScreenController: NSObject, NSWindowDelegate {
    unowned let model: AppModel
    private var window: NSWindow?
    private var cancellable: AnyCancellable?

    init(model: AppModel) {
        self.model = model
        super.init()
    }

    func start() {
        cancellable = model.$locked.sink { [weak self] locked in
            if locked { self?.show() } else { self?.hide() }
        }
    }

    private func show() {
        guard window == nil else {
            window?.makeKeyAndOrderFront(nil)
            return
        }
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.isOpaque = true
        window.backgroundColor = .black
        window.hasShadow = false
        window.isMovable = false
        window.delegate = self
        let host = NSHostingView(rootView: LockScreenView(model: model))
        window.contentView = host
        window.setFrame(screen.frame, display: true)
        window.makeKeyAndOrderFront(nil)
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
        self.window = window
        if model.settings.data.faceUnlockEnabled, !model.faceSuspended, model.face.isEnrolled {
            model.face.startUnlock()
        }
    }

    private func hide() {
        model.face.stop()
        window?.orderOut(nil)
        window = nil
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool { false }
}

struct LockScreenView: View {
    @ObservedObject var model: AppModel
    @State private var password = ""
    @State private var message = ""
    @State private var now = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            backdrop
            if model.movieMode {
                MotionStage(model: model, playing: model.playing)
            }
            VStack(spacing: 18) {
                if model.settings.data.cardPosition == .bottom || model.settings.data.cardPosition == .center {
                    clockBlock
                    if model.showLyrics { lyricBlock }
                    if model.settings.data.cardPosition == .bottom { Spacer() }
                }
                if model.hasTrack {
                    if model.movieMode {
                        movieControls
                    }
                    PlayerCard(model: model, style: model.movieMode ? .mini : .lock)
                        .frame(maxWidth: 460)
                }
                if model.settings.data.cardPosition == .top {
                    Spacer()
                    clockBlock
                }
                if model.settings.data.cardPosition == .center { Spacer() }
                unlockBlock
            }
            .padding(.top, 72)
            .padding(.bottom, 36)
            .padding(.horizontal, 40)
        }
        .onReceive(ticker) { now = $0 }
    }

    @ViewBuilder private var backdrop: some View {
        switch model.settings.data.wallpaperSource {
        case .album:
            if let image = model.artwork {
                Image(nsImage: image).resizable().scaledToFill().blur(radius: 28).overlay(Color.black.opacity(0.25))
            } else { AbstractField() }
        case .abstract:
            AbstractField()
        case .desktop:
            if let image = model.desktopWallpaper {
                Image(nsImage: image).resizable().scaledToFill()
            } else { AbstractField() }
        }
    }

    private var clockBlock: some View {
        VStack(spacing: 8) {
            Text(TimeFormat.lockDate(now))
                .font(.system(size: 22, weight: .medium))
            clockFace
            if model.settings.data.lockWidgets { widgets }
        }
        .foregroundStyle(model.lightWallpaper ? Color.black.opacity(0.88) : Color.white)
    }

    @ViewBuilder private var clockFace: some View {
        let text = TimeFormat.lockTime(now)
        let outline = model.settings.data.clockStyle == .outline || (model.settings.data.clockStyle == .auto && model.lightWallpaper)
        if outline {
            OutlineClock(text: text, size: 132, color: model.lightWallpaper ? .black : .white)
                .frame(height: 150)
        } else {
            Text(text)
                .font(.system(size: 128, weight: .light, design: .rounded))
                .shadow(color: .white.opacity(0.35), radius: 0, y: 1)
                .overlay {
                    Text(text)
                        .font(.system(size: 128, weight: .light, design: .rounded))
                        .foregroundStyle(.white.opacity(0.18))
                        .blur(radius: 0.4)
                        .offset(y: 2)
                }
        }
    }

    private var widgets: some View {
        HStack(spacing: 16) {
            if model.settings.data.showWeather {
                widget(model.weatherSymbol, model.weatherText)
            }
            if model.settings.data.showBattery, let percent = model.batteryPercent {
                widget(model.charging ? "bolt.fill" : "battery.100", "\(percent)%")
            }
            if model.settings.data.showAirPods, let percent = model.airpods?.widgetPercent {
                widget("headphones", "\(percent)%")
            } else if model.airpodsName != nil && model.settings.data.showAirPods {
                widget("headphones", model.airpods?.summary ?? "")
            }
            if model.settings.data.showFocus && model.focusOn {
                widget("person.fill", model.focusLabel)
            }
        }
        .font(.system(size: 14, weight: .medium))
    }

    private func widget(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
            Text(text)
        }
    }

    private var lyricBlock: some View {
        VStack(spacing: 8) {
            if let line = model.displayLyrics[safe: model.lyricIndex ?? -1] {
                WordLine(line: line, time: model.position, ink: .white, secondary: .white.opacity(0.4))
                    .font(.system(size: 28, weight: .semibold))
            }
        }
        .frame(maxWidth: 760)
    }

    private var movieControls: some View {
        HStack(spacing: 18) {
            glassButton("xmark") { model.movieMode = false }
            glassButton(model.showLyrics ? "quote.bubble.fill" : "quote.bubble") { model.showLyrics.toggle() }
            glassButton("rectangle.inset.filled") { model.movieMode.toggle() }
        }
        .padding(.bottom, 4)
    }

    private func glassButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 36, height: 28)
                .background(.ultraThinMaterial, in: Capsule())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
    }

    private var unlockBlock: some View {
        VStack(spacing: 8) {
            if !message.isEmpty {
                Text(message).font(.system(size: 12)).foregroundStyle(.white.opacity(0.8))
            }
            if !model.face.challenge.isEmpty {
                Text(model.face.challenge).font(.system(size: 12)).foregroundStyle(.white.opacity(0.75))
                CameraPreview(session: model.face.camera.session)
                    .frame(width: 120, height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            HStack(spacing: 8) {
                SecureField("Enter Password", text: $password)
                    .textFieldStyle(.plain)
                    .frame(width: 220)
                    .onSubmit { submitPassword() }
                Button { submitPassword() } label: { Image(systemName: "arrow.right") }
                    .buttonStyle(.plain)
                Button { touchID() } label: { Image(systemName: "touchid") }.buttonStyle(.plain)
                Button { macPassword() } label: { Image(systemName: "questionmark") }.buttonStyle(.plain)
                    .help("Use the Mac password")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .foregroundStyle(.white)
            Text(model.faceSuspended ? "Touch ID or password is required before Face ID" : "Touch ID or Enter Password")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.7))
            if model.settings.data.faceUnlockEnabled, model.face.isEnrolled, !model.faceSuspended, model.face.challenge.isEmpty {
                Button("Use Face ID") { model.face.startUnlock() }
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .semibold))
            }
        }
    }

    private func submitPassword() {
        guard PasswordVault.verify(password: password) else {
            message = PasswordVault.isSet ? "Wrong password" : "Set a lock password in Settings, or use Touch ID"
            password = ""
            return
        }
        password = ""
        message = ""
        model.grantUnlock(clearFaceSuspension: true)
    }

    private func touchID() {
        let context = LAContext()
        context.localizedCancelTitle = "Use Password"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            message = "Touch ID is not available"
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock the Notchi lock screen") { ok, _ in
            Task { @MainActor in
                if ok {
                    self.message = ""
                    self.model.grantUnlock(clearFaceSuspension: true)
                } else {
                    self.message = "Touch ID did not unlock the screen"
                }
            }
        }
    }

    private func macPassword() {
        let context = LAContext()
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock the Notchi lock screen with Touch ID or your Mac password") { ok, _ in
            Task { @MainActor in
                if ok {
                    self.message = ""
                    self.model.grantUnlock(clearFaceSuspension: true)
                } else {
                    self.message = "Mac authentication did not succeed"
                }
            }
        }
    }
}

struct OutlineClock: NSViewRepresentable {
    var text: String
    var size: CGFloat
    var color: NSColor

    func makeNSView(context: Context) -> OutlineText { OutlineText() }
    func updateNSView(_ nsView: OutlineText, context: Context) {
        nsView.text = text
        nsView.fontSize = size
        nsView.color = color
        nsView.needsDisplay = true
    }
}

final class OutlineText: NSView {
    var text = ""
    var fontSize: CGFloat = 120
    var color: NSColor = .white
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let font = NSFont.systemFont(ofSize: fontSize, weight: .ultraLight)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.clear,
            .strokeColor: color,
            .strokeWidth: 2.2
        ]
        let string = NSAttributedString(string: text, attributes: attributes)
        let bounds = string.size()
        string.draw(at: NSPoint(x: (self.bounds.width - bounds.width) / 2, y: (self.bounds.height - bounds.height) / 2))
    }
}
