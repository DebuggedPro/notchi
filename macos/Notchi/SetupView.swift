import AVFoundation
import NotchCore
import SwiftUI

struct SetupView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: SettingsStore
    @State private var step = 0
    @State private var permissionIndex = 0
    @State private var permissionNote = ""
    @AppStorage(GlassStyle.storageKey) private var glassStyleRaw: String = GlassStyle.defaultRawValue
    var onDone: () -> Void

    private let permissionSteps: [SetupPermission] = [
        .notifications,
        .bluetooth,
        .location,
        .accessibility,
        .focus,
        .camera,
        .localNetwork
    ]

    var body: some View {
        VStack(spacing: 18) {
            switch step {
            case 0:
                HelloTitle()
                Text("Welcome to Notchi").font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.82))
                Text("Permissions are asked one at a time — never all at once on launch.")
                    .font(.footnote).foregroundStyle(.white.opacity(0.55)).multilineTextAlignment(.center)
                Button("Get Started") { step = 1 }
                    .buttonStyle(SetupPrimaryButtonStyle())
            case 1:
                Text("Two looks").font(.title2.bold())
                Picker("Appearance", selection: $settings.data.appearance) {
                    ForEach(AppearanceKind.notchChoices) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                if settings.data.appearance == .liquidGlass {
                    Picker("Glass style", selection: $glassStyleRaw) {
                        ForEach(GlassStyle.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }
                PlayerCard(model: model, style: .menu)
                next("Continue")
            case 2:
                Text("Now Playing").font(.title2.bold())
                Text("Music and Spotify use AppleScript when media is enabled. macOS may ask for Automation access the first time you control a player — not during this setup step.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Picker("Source", selection: $settings.data.mediaSource) {
                    ForEach(MediaSourcePreference.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle("Media player", isOn: $settings.data.mediaEnabled)
                next("Continue")
            case 3:
                Text("Portal").font(.title2.bold())
                Text("Portal stays off until you enable it. Turning it on later may ask for Local Network access so the iPhone companion can find this Mac.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Toggle("Enable Portal", isOn: $settings.data.portalEnabled)
                if let image = QRCodeImage.make(PairingCode.make(deviceID: settings.data.deviceID, name: settings.data.macName, secret: settings.data.pairSecret)) {
                    Image(nsImage: image).resizable().interpolation(.none).scaledToFit().frame(width: 180, height: 180)
                        .opacity(settings.data.portalEnabled ? 1 : 0.35)
                }
                next("Continue")
            case 4:
                Text("Lock screen").font(.title2.bold())
                Text("Lock Screen and Face Unlock stay off by default. Set a password in Settings before enabling them — Notchi will never lock without a password you chose.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Toggle("Enable Lock Screen", isOn: $settings.data.lockScreenEnabled)
                    .disabled(!PasswordVault.isSet && !settings.data.passwordIsSet)
                if !PasswordVault.isSet && !settings.data.passwordIsSet {
                    Text("Optional for now. You can set a lock password in Settings → Lock Screen later.")
                        .font(.caption).foregroundStyle(.white.opacity(0.55)).multilineTextAlignment(.center)
                }
                Toggle("Enable Face Unlock", isOn: $settings.data.faceUnlockEnabled)
                    .disabled(!settings.data.lockScreenEnabled || (!PasswordVault.isSet && !settings.data.passwordIsSet))
                next("Continue to permissions")
            default:
                permissionStep
            }
        }
        .padding(28)
        .frame(width: 460)
        .foregroundStyle(.white)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(.black))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    @ViewBuilder
    private var permissionStep: some View {
        if permissionIndex >= permissionSteps.count {
            Text("You're ready").font(.title2.bold())
            Text("You can grant or change any permission later in Settings. Features stay quiet until you turn them on.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button("Done") {
                settings.data.setupComplete = true
                if settings.data.portalEnabled {
                    model.portal.restart()
                }
                onDone()
            }
            .buttonStyle(SetupPrimaryButtonStyle())
        } else {
            let item = permissionSteps[permissionIndex]
            Text("Permissions").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.45))
            Text("\(permissionIndex + 1) of \(permissionSteps.count)").font(.caption).foregroundStyle(.white.opacity(0.4))
            Image(systemName: item.symbol)
                .font(.system(size: 36))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.top, 4)
            Text(item.title).font(.title2.bold())
            Text(item.explanation)
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if !permissionNote.isEmpty {
                Text(permissionNote)
                    .font(.caption).foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
            }
            Button("Grant \(item.shortName)") {
                grant(item)
            }
            .buttonStyle(SetupPrimaryButtonStyle())
            Button("Skip for now") {
                permissionNote = ""
                permissionIndex += 1
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func next(_ title: String) -> some View {
        Button(title) {
            permissionNote = ""
            step += 1
        }
        .buttonStyle(SetupPrimaryButtonStyle())
    }

    private func grant(_ item: SetupPermission) {
        permissionNote = ""
        switch item {
        case .notifications:
            model.system.requestNotificationAccess { granted in
                permissionNote = granted ? "Notifications allowed." : "Notifications were not allowed. You can retry in Settings → Battery."
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    permissionNote = ""
                    permissionIndex += 1
                }
            }
        case .bluetooth:
            settings.data.showAirPods = true
            model.system.refreshAirPodsFromSettings()
            permissionNote = "If macOS asks for Bluetooth, allow it for AirPods battery."
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                permissionNote = ""
                permissionIndex += 1
            }
        case .location:
            settings.data.showWeather = true
            model.system.requestLocationWeather()
            permissionNote = "If macOS asks for Location, allow it for weather — or skip and enter a city later."
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                permissionNote = ""
                permissionIndex += 1
            }
        case .accessibility:
            _ = CornerGestureManager.requestAccessibilityPrompt()
            model.gestures.refreshAccessibility()
            if !model.accessibilityGranted {
                CornerGestureManager.openAccessibilitySettings()
                permissionNote = "Turn on Notchi in Privacy & Security → Accessibility, then continue."
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                permissionNote = ""
                permissionIndex += 1
            }
        case .focus:
            model.system.requestFocusAccess()
            permissionNote = "If macOS asks for Focus status, allow it for the Focus pill."
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                permissionNote = ""
                permissionIndex += 1
            }
        case .camera:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                Task { @MainActor in
                    permissionNote = granted
                        ? "Camera allowed. Face Unlock stays off until you enable it in Settings."
                        : "Camera was not allowed. Face Unlock stays off."
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        permissionNote = ""
                        permissionIndex += 1
                    }
                }
            }
        case .localNetwork:
            settings.data.portalEnabled = true
            model.portal.restart()
            permissionNote = "If macOS asks for Local Network, allow it so Portal can find your iPhone."
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                permissionNote = ""
                permissionIndex += 1
            }
        }
    }
}

private enum SetupPermission {
    case notifications, bluetooth, location, accessibility, focus, camera, localNetwork

    var title: String {
        switch self {
        case .notifications: return "Notifications"
        case .bluetooth: return "Bluetooth"
        case .location: return "Location"
        case .accessibility: return "Accessibility"
        case .focus: return "Focus"
        case .camera: return "Camera"
        case .localNetwork: return "Local Network"
        }
    }

    var shortName: String { title }

    var symbol: String {
        switch self {
        case .notifications: return "bell.badge"
        case .bluetooth: return "airpodspro"
        case .location: return "location"
        case .accessibility: return "hand.raised"
        case .focus: return "moon"
        case .camera: return "camera"
        case .localNetwork: return "wifi"
        }
    }

    var explanation: String {
        switch self {
        case .notifications:
            return "Notchi uses notifications for charging and low-battery alerts. Nothing is sent until you allow this."
        case .bluetooth:
            return "Needed to read AirPods or Beats battery levels in the notch. You can skip if you do not use headphones widgets."
        case .location:
            return "Optional for Weather near you. Prefer skipping and typing a city in Settings — Open-Meteo geocoding needs no Location permission."
        case .accessibility:
            return "Required for corner gestures such as Close Tab and Close Window. Quit App and Hide App work without it."
        case .focus:
            return "Lets the Focus pill reflect Do Not Disturb / Focus modes. Until then you can use the manual Focus flag."
        case .camera:
            return "Only for optional Face Unlock enrollment. Frames are not saved — only a Vision embedding goes in the Keychain."
        case .localNetwork:
            return "Lets the iPhone Portal companion discover this Mac on your Wi‑Fi. Skip if you are not using Portal yet."
        }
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
