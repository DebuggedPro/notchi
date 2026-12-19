import Combine
import Foundation
import NotchCore
import Security

struct SettingsData: Codable, Equatable {
    var appearance: AppearanceKind = .liquidGlass
    var simulateNotch: Bool = false
    var notchHoverToOpen: Bool = true
    var displayID: String = ""
    var launchAtLogin: Bool = false
    var haptic: HapticStrength = .light
    var roundCorners: Bool = false
    var cornerRadius: Double = 18
    var keepAwake: Bool = false
    var mediaEnabled: Bool = true
    var mediaSource: MediaSourcePreference = .auto
    var leftSlot: LeftSlot = .lyrics
    var syllableTiming: Bool = true
    var repeatMode: RepeatMode = .off
    var shuffle: Bool = false
    var eqEnabled: Bool = false
    var eqRouteExperimental: Bool = false
    var eqCurves: [String: EQCurve] = [:]
    var eqApp: String = "default"
    var portalEnabled: Bool = false
    var portalEffect: PortalEffect = .glass
    var shareClipboard: Bool = true
    var pairedDeviceIDs: [String] = []
    var deviceID: String = ""
    var pairSecret: String = ""
    var macName: String = ""
    var gesturesEnabled: Bool = true
    var gestureSwipeScrollEnabled: Bool = true
    var gestureMouseClickEnabled: Bool = true
    var gestureCornerSize: Double = 56
    var gestureThreshold: Double = 42
    var topLeftCorner: CornerBinding = CornerBinding(action: .closeTab)
    var topRightCorner: CornerBinding = CornerBinding(action: .closeWindow)
    var bottomLeftCorner: CornerBinding = CornerBinding(action: .quitFrontApp)
    var bottomRightCorner: CornerBinding = CornerBinding(action: .dismissPopup)
    var showVolumeHUD: Bool = true
    var showBrightnessHUD: Bool = true
    var showBattery: Bool = true
    var chargingAlerts: Bool = true
    var lowBatteryAlerts: Bool = true
    var lowBatteryThreshold: Double = 20
    var showFocus: Bool = true
    var focusManual: Bool = false
    var showWeather: Bool = false
    var weatherUnits: WeatherUnits = .celsius
    var weatherCity: String = ""
    var preferWeatherKit: Bool = false
    /// Master switch for the in-app lock screen. Off until the user enables it after setting a password.
    var lockScreenEnabled: Bool = false
    var autoLock: AutoLockChoice = .never
    var faceUnlockEnabled: Bool = false
    var lockWidgets: Bool = true
    var cardPosition: CardPosition = .bottom
    var clockStyle: ClockStyle = .auto
    var depthEffect: Bool = true
    var motionArt: Bool = true
    var motionFolder: String = ""
    var wallpaperSource: WallpaperSource = .abstract
    var showAirPods: Bool = false
    var listeningMode: String = "Off"
    var updateURL: String = ""
    var setupComplete: Bool = false
    var demoMode: Bool = false
    var passwordIsSet: Bool = false
    /// User opted into notification prompts (battery alerts, etc.). Never requested at launch.
    var notificationsEnabled: Bool = false

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SettingsData()
        appearance = try c.decodeIfPresent(AppearanceKind.self, forKey: .appearance) ?? d.appearance
        simulateNotch = try c.decodeIfPresent(Bool.self, forKey: .simulateNotch) ?? d.simulateNotch
        notchHoverToOpen = try c.decodeIfPresent(Bool.self, forKey: .notchHoverToOpen) ?? d.notchHoverToOpen
        displayID = try c.decodeIfPresent(String.self, forKey: .displayID) ?? d.displayID
        launchAtLogin = try c.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? d.launchAtLogin
        haptic = try c.decodeIfPresent(HapticStrength.self, forKey: .haptic) ?? d.haptic
        roundCorners = try c.decodeIfPresent(Bool.self, forKey: .roundCorners) ?? d.roundCorners
        cornerRadius = try c.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? d.cornerRadius
        keepAwake = try c.decodeIfPresent(Bool.self, forKey: .keepAwake) ?? d.keepAwake
        mediaEnabled = try c.decodeIfPresent(Bool.self, forKey: .mediaEnabled) ?? d.mediaEnabled
        mediaSource = try c.decodeIfPresent(MediaSourcePreference.self, forKey: .mediaSource) ?? d.mediaSource
        leftSlot = try c.decodeIfPresent(LeftSlot.self, forKey: .leftSlot) ?? d.leftSlot
        syllableTiming = try c.decodeIfPresent(Bool.self, forKey: .syllableTiming) ?? d.syllableTiming
        repeatMode = try c.decodeIfPresent(RepeatMode.self, forKey: .repeatMode) ?? d.repeatMode
        shuffle = try c.decodeIfPresent(Bool.self, forKey: .shuffle) ?? d.shuffle
        eqEnabled = try c.decodeIfPresent(Bool.self, forKey: .eqEnabled) ?? d.eqEnabled
        eqRouteExperimental = try c.decodeIfPresent(Bool.self, forKey: .eqRouteExperimental) ?? d.eqRouteExperimental
        eqCurves = try c.decodeIfPresent([String: EQCurve].self, forKey: .eqCurves) ?? d.eqCurves
        eqApp = try c.decodeIfPresent(String.self, forKey: .eqApp) ?? d.eqApp
        portalEnabled = try c.decodeIfPresent(Bool.self, forKey: .portalEnabled) ?? d.portalEnabled
        portalEffect = try c.decodeIfPresent(PortalEffect.self, forKey: .portalEffect) ?? d.portalEffect
        shareClipboard = try c.decodeIfPresent(Bool.self, forKey: .shareClipboard) ?? d.shareClipboard
        pairedDeviceIDs = try c.decodeIfPresent([String].self, forKey: .pairedDeviceIDs) ?? d.pairedDeviceIDs
        deviceID = try c.decodeIfPresent(String.self, forKey: .deviceID) ?? d.deviceID
        pairSecret = try c.decodeIfPresent(String.self, forKey: .pairSecret) ?? d.pairSecret
        macName = try c.decodeIfPresent(String.self, forKey: .macName) ?? d.macName
        gesturesEnabled = try c.decodeIfPresent(Bool.self, forKey: .gesturesEnabled) ?? d.gesturesEnabled
        gestureSwipeScrollEnabled = try c.decodeIfPresent(Bool.self, forKey: .gestureSwipeScrollEnabled) ?? d.gestureSwipeScrollEnabled
        gestureMouseClickEnabled = try c.decodeIfPresent(Bool.self, forKey: .gestureMouseClickEnabled) ?? d.gestureMouseClickEnabled
        gestureCornerSize = try c.decodeIfPresent(Double.self, forKey: .gestureCornerSize) ?? d.gestureCornerSize
        gestureThreshold = try c.decodeIfPresent(Double.self, forKey: .gestureThreshold) ?? d.gestureThreshold
        topLeftCorner = try c.decodeIfPresent(CornerBinding.self, forKey: .topLeftCorner) ?? d.topLeftCorner
        topRightCorner = try c.decodeIfPresent(CornerBinding.self, forKey: .topRightCorner) ?? d.topRightCorner
        bottomLeftCorner = try c.decodeIfPresent(CornerBinding.self, forKey: .bottomLeftCorner) ?? d.bottomLeftCorner
        bottomRightCorner = try c.decodeIfPresent(CornerBinding.self, forKey: .bottomRightCorner) ?? d.bottomRightCorner
        showVolumeHUD = try c.decodeIfPresent(Bool.self, forKey: .showVolumeHUD) ?? d.showVolumeHUD
        showBrightnessHUD = try c.decodeIfPresent(Bool.self, forKey: .showBrightnessHUD) ?? d.showBrightnessHUD
        showBattery = try c.decodeIfPresent(Bool.self, forKey: .showBattery) ?? d.showBattery
        chargingAlerts = try c.decodeIfPresent(Bool.self, forKey: .chargingAlerts) ?? d.chargingAlerts
        lowBatteryAlerts = try c.decodeIfPresent(Bool.self, forKey: .lowBatteryAlerts) ?? d.lowBatteryAlerts
        lowBatteryThreshold = try c.decodeIfPresent(Double.self, forKey: .lowBatteryThreshold) ?? d.lowBatteryThreshold
        showFocus = try c.decodeIfPresent(Bool.self, forKey: .showFocus) ?? d.showFocus
        focusManual = try c.decodeIfPresent(Bool.self, forKey: .focusManual) ?? d.focusManual
        showWeather = try c.decodeIfPresent(Bool.self, forKey: .showWeather) ?? d.showWeather
        weatherUnits = try c.decodeIfPresent(WeatherUnits.self, forKey: .weatherUnits) ?? d.weatherUnits
        weatherCity = try c.decodeIfPresent(String.self, forKey: .weatherCity) ?? d.weatherCity
        preferWeatherKit = try c.decodeIfPresent(Bool.self, forKey: .preferWeatherKit) ?? d.preferWeatherKit
        if let modern = try c.decodeIfPresent(Bool.self, forKey: .lockScreenEnabled) {
            lockScreenEnabled = modern
        } else {
            enum LegacyLockKey: String, CodingKey { case lockEnabled }
            let legacy = try decoder.container(keyedBy: LegacyLockKey.self)
            lockScreenEnabled = try legacy.decodeIfPresent(Bool.self, forKey: .lockEnabled) ?? d.lockScreenEnabled
        }
        autoLock = try c.decodeIfPresent(AutoLockChoice.self, forKey: .autoLock) ?? d.autoLock
        faceUnlockEnabled = try c.decodeIfPresent(Bool.self, forKey: .faceUnlockEnabled) ?? d.faceUnlockEnabled
        lockWidgets = try c.decodeIfPresent(Bool.self, forKey: .lockWidgets) ?? d.lockWidgets
        cardPosition = try c.decodeIfPresent(CardPosition.self, forKey: .cardPosition) ?? d.cardPosition
        clockStyle = try c.decodeIfPresent(ClockStyle.self, forKey: .clockStyle) ?? d.clockStyle
        depthEffect = try c.decodeIfPresent(Bool.self, forKey: .depthEffect) ?? d.depthEffect
        motionArt = try c.decodeIfPresent(Bool.self, forKey: .motionArt) ?? d.motionArt
        motionFolder = try c.decodeIfPresent(String.self, forKey: .motionFolder) ?? d.motionFolder
        wallpaperSource = try c.decodeIfPresent(WallpaperSource.self, forKey: .wallpaperSource) ?? d.wallpaperSource
        showAirPods = try c.decodeIfPresent(Bool.self, forKey: .showAirPods) ?? d.showAirPods
        listeningMode = try c.decodeIfPresent(String.self, forKey: .listeningMode) ?? d.listeningMode
        updateURL = try c.decodeIfPresent(String.self, forKey: .updateURL) ?? d.updateURL
        setupComplete = try c.decodeIfPresent(Bool.self, forKey: .setupComplete) ?? d.setupComplete
        demoMode = try c.decodeIfPresent(Bool.self, forKey: .demoMode) ?? d.demoMode
        passwordIsSet = try c.decodeIfPresent(Bool.self, forKey: .passwordIsSet) ?? d.passwordIsSet
        notificationsEnabled = try c.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? d.notificationsEnabled
    }

    func binding(for corner: ScreenCorner) -> CornerBinding {
        switch corner {
        case .topLeft: return topLeftCorner
        case .topRight: return topRightCorner
        case .bottomLeft: return bottomLeftCorner
        case .bottomRight: return bottomRightCorner
        }
    }

    mutating func setBinding(_ binding: CornerBinding, for corner: ScreenCorner) {
        switch corner {
        case .topLeft: topLeftCorner = binding
        case .topRight: topRightCorner = binding
        case .bottomLeft: bottomLeftCorner = binding
        case .bottomRight: bottomRightCorner = binding
        }
    }
}

@MainActor
final class SettingsStore: ObservableObject {
    @Published var data: SettingsData {
        didSet { persist() }
    }

    private let defaultsKey = "notchi.settings.v1"

    init() {
        if let stored = UserDefaults.standard.data(forKey: defaultsKey),
           let decoded = try? JSONDecoder().decode(SettingsData.self, from: stored) {
            var copy = decoded
            if copy.deviceID.isEmpty { copy.deviceID = UUID().uuidString }
            if copy.pairSecret.isEmpty { copy.pairSecret = Self.makeSecret() }
            if copy.macName.isEmpty { copy.macName = Host.current().localizedName ?? "Mac" }
            data = copy
        } else {
            var fresh = SettingsData()
            fresh.deviceID = UUID().uuidString
            fresh.pairSecret = Self.makeSecret()
            fresh.macName = Host.current().localizedName ?? "Mac"
            data = fresh
        }
        if PasswordVault.isSet {
            data.passwordIsSet = true
        } else if data.passwordIsSet && !PasswordVault.isSet {
            // Stale flag without a Keychain password — never treat lock as ready.
            data.passwordIsSet = false
            data.lockScreenEnabled = false
            data.faceUnlockEnabled = false
            data.autoLock = .never
        }
        persist()
    }

    func curve(for key: String) -> EQCurve {
        (data.eqCurves[key] ?? .flat).clamped()
    }

    func updateCurve(_ curve: EQCurve, for key: String) {
        var next = data
        next.eqCurves[key] = curve.clamped()
        data = next
    }

    func resetCurve(for key: String) {
        updateCurve(.flat, for: key)
    }

    func resetCornerGestures() {
        var next = data
        next.topLeftCorner = CornerBinding(action: .closeTab)
        next.topRightCorner = CornerBinding(action: .closeWindow)
        next.bottomLeftCorner = CornerBinding(action: .quitFrontApp)
        next.bottomRightCorner = CornerBinding(action: .dismissPopup)
        next.gestureCornerSize = 56
        next.gestureThreshold = 42
        data = next
    }

    private func persist() {
        guard let encoded = try? JSONEncoder().encode(data) else { return }
        UserDefaults.standard.set(encoded, forKey: defaultsKey)
    }

    private static func makeSecret() -> String {
        var bytes = [UInt8](repeating: 0, count: 18)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        if status != errSecSuccess {
            return UUID().uuidString.replacingOccurrences(of: "-", with: "")
        }
        return bytes.map { String(format: "%02x", $0) }.joined()
    }
}
