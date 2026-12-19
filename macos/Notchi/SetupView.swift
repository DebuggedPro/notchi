import NotchCore
import SwiftUI

struct SetupView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: SettingsStore
    @State private var step = 0
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            switch step {
            case 0:
                HelloTitle()
                Text("Welcome to Notchi").font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.82))
                Button("Get Started") { step = 1 }
                    .buttonStyle(SetupPrimaryButtonStyle())
            case 1:
                Text("Three looks").font(.title2.bold())
                Picker("Appearance", selection: $settings.data.appearance) {
                    ForEach(AppearanceKind.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                PlayerCard(model: model, style: .menu)
                next("Continue")
            case 2:
                Text("Now Playing").font(.title2.bold())
                Text("Music and Spotify are controlled with AppleScript. Other players are read from the window title and the media keys.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Picker("Source", selection: $settings.data.mediaSource) {
                    ForEach(MediaSourcePreference.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle("Media player", isOn: $settings.data.mediaEnabled)
                next("Continue")
            case 3:
                Text("Portal").font(.title2.bold())
                Text("Scan with the iPhone app. This code pairs the companion included with this project. It does not open another company's App Store listing.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                if let image = QRCodeImage.make(PairingCode.make(deviceID: settings.data.deviceID, name: settings.data.macName, secret: settings.data.pairSecret)) {
                    Image(nsImage: image).resizable().interpolation(.none).scaledToFit().frame(width: 180, height: 180)
                }
                next("Continue")
            default:
                Text("Lock screen").font(.title2.bold())
                Text("Face ID stays on this Mac. Touch ID and a password remain available, and auto-lock asks for one of them before Face ID works again.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Toggle("Enable lock screen", isOn: $settings.data.lockEnabled)
                Button("Done") {
                    settings.data.setupComplete = true
                    onDone()
                }
                .buttonStyle(SetupPrimaryButtonStyle())
            }
        }
        .padding(28)
        .frame(width: 460)
        .foregroundStyle(.white)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(.black))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private func next(_ title: String) -> some View {
        Button(title) { step += 1 }
            .buttonStyle(SetupPrimaryButtonStyle())
    }
}

/// White capsule with black label so setup actions stay readable on the black card.
struct SetupPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 22)
            .padding(.vertical, 8)
            .background(Capsule(style: .continuous).fill(Color.white.opacity(configuration.isPressed ? 0.8 : 1)))
            .contentShape(Capsule(style: .continuous))
    }
}
