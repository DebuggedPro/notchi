import AppKit
import CoreImage
import NotchCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: SettingsStore
    var embedded: Bool = false
    @State private var query = ""
    @State private var password = ""
    @State private var passwordAgain = ""
    @State private var appChoices: [AppChoice] = []
    @AppStorage(GlassStyle.storageKey) private var glassStyleRaw: String = GlassStyle.defaultRawValue

    var body: some View {
        Group {
            if embedded {
                embeddedBody
            } else {
                HStack(spacing: 0) {
                    sidebar.frame(width: 232)
                    Rectangle().fill(.white.opacity(0.08)).frame(width: 1)
                    ScrollView { detail.padding(28).frame(maxWidth: .infinity, alignment: .leading) }
                }
                .frame(minWidth: 920, minHeight: 640)
                .background {
                    SettingsWindowBackdrop(appearance: settings.data.appearance, glassStyleRaw: glassStyleRaw)
                }
            }
        }
        .preferredColorScheme(settings.data.appearance == .light ? .light : .dark)
    }

    private var embeddedBody: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(SettingsPage.allCases) { page in
                        Button {
                            model.page = page
                            query = ""
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: page.symbol)
                                    .font(.system(size: 9, weight: .semibold))
                                Text(page.title)
                                    .font(.system(size: 10, weight: .semibold))
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .foregroundStyle(model.page == page ? .white : .white.opacity(0.55))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(model.page == page ? .white.opacity(0.16) : .white.opacity(0.05)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.trailing, 8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 30)

            detail
                .font(.system(size: 12))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipped()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: "magnifyingglass")
                TextField("Search", text: $query)
                    .textFieldStyle(.plain)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.white.opacity(0.08)))
            .padding(.bottom, 8)
            row(.general)
            row(.media)
            row(.portal)
            row(.gestures)
            Text("Overlays").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary).padding(.top, 10).padding(.leading, 8)
            row(.sensory)
            row(.battery)
            row(.focus)
            row(.weather)
            row(.lockScreen)
            row(.face)
            row(.accessories)
            Spacer(minLength: 12)
            row(.license)
            row(.update)
            row(.diagnostics)
        }
        .padding(14)
        .foregroundStyle(.primary)
    }

    private func row(_ page: SettingsPage) -> some View {
        Button {
            model.page = page
            query = ""
        } label: {
            HStack(spacing: 8) {
                Image(systemName: page.symbol).frame(width: 22)
                Text(page.title)
                Spacer()
            }
            .font(.system(size: 13, weight: .medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(model.page == page && query.isEmpty ? .white.opacity(0.14) : .clear))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var detail: some View {
        if !query.trimmingCharacters(in: .whitespaces).isEmpty {
            searchResults
        } else {
            switch model.page {
            case .general: general
            case .media: media
            case .portal: portal
            case .gestures: gestures
            case .sensory: sensory
            case .battery: battery
            case .focus: focus
            case .weather: weather
            case .lockScreen: lock
            case .face: face
            case .accessories: accessories
            case .license: license
            case .update: update
            case .diagnostics: diagnostics
            }
        }
    }

    private var searchResults: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Search").font(.title2.bold())
            let hits = SettingIndex.match(query)
            if hits.isEmpty { Text("No settings match.").foregroundStyle(.secondary) }
            ForEach(hits) { hit in
                Button {
                    model.page = hit.page
                    query = ""
                } label: {
                    HStack {
                        Image(systemName: hit.page.symbol)
                        Text(hit.title)
                        Spacer()
                        Text(hit.page.title).foregroundStyle(.secondary)
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.06)))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var general: some View {
        form("General", symbol: "gearshape") {
            toggle("Launch at login", $settings.data.launchAtLogin) { model.system.refreshLoginItem() }
            VStack(alignment: .leading, spacing: 6) {
                Text("Appearance").font(embedded ? .subheadline.weight(.semibold) : .headline)
                Picker("Appearance", selection: $settings.data.appearance) {
                    ForEach(AppearanceKind.notchChoices) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            if settings.data.appearance == .liquidGlass {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Glass style").font(embedded ? .subheadline.weight(.semibold) : .headline)
                    Picker("Glass style", selection: $glassStyleRaw) {
                        ForEach(GlassStyle.allCases) { style in
                            Text(style.title).tag(style.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    Text(glassStyleRaw == GlassStyle.clear.rawValue
                         ? "Crystal-clear iOS Liquid Glass — wallpaper refracts through the notch."
                         : "Deeper obsidian tint over Liquid Glass material.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            toggle("Simulate notch", $settings.data.simulateNotch)
            toggle("Hover notch to open", $settings.data.notchHoverToOpen)
            Picker("Display", selection: $settings.data.displayID) {
                Text("Main display").tag("")
                ForEach(NotchScreen.all(), id: \.id) { screen in Text(screen.name).tag(screen.id) }
            }
            picker("Haptic strength", selection: $settings.data.haptic) { Text($0.title).tag($0) }
            toggle("Round bottom corners", $settings.data.roundCorners) { model.system.syncCorners() }
            Slider(value: $settings.data.cornerRadius, in: 8...40, step: 1) { Text("Corner radius") }
            toggle("Keep display awake while music plays", $settings.data.keepAwake)
            toggle("Demo track", $settings.data.demoMode)
            Button("Show setup again") { model.openSetup?() }
            Text(BuildInfo.unofficial).font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var media: some View {
        form("Media", symbol: "play.fill") {
            toggle("Media Player", $settings.data.mediaEnabled)
            Text("Source").font(.headline)
            HStack(spacing: 10) {
                ForEach(MediaSourcePreference.allCases) { source in
                    Button { settings.data.mediaSource = source } label: {
                        VStack(spacing: 8) {
                            Image(systemName: source == .spotify ? "dot.radiowaves.left.and.right" : source == .music ? "music.note" : "person.crop.rectangle")
                                .font(.title2)
                            Text(source.title).font(.system(size: 12, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 78)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(sourceColor(source).opacity(settings.data.mediaSource == source ? 0.95 : 0.45)))
                        .overlay(alignment: .bottom) {
                            if settings.data.mediaSource == source {
                                Circle().fill(.white).frame(width: 6, height: 6).padding(.bottom, 8)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                }
            }
            picker("Left button", selection: $settings.data.leftSlot) { Text($0.title).tag($0) }
            PlayerCard(model: model, style: .menu)
                .frame(maxWidth: embedded ? .infinity : 420)
                .clipped()
            toggle("Syllable timing", $settings.data.syllableTiming)
            HStack {
                Button("Repeat: \(settings.data.repeatMode.rawValue)") { model.player.cycleRepeat() }
                Button(settings.data.shuffle ? "Shuffle on" : "Shuffle off") { model.player.toggleShuffle() }
            }
            toggle("EQ", $settings.data.eqEnabled) { model.refreshEQ() }
            toggle("Experimental per-app route", $settings.data.eqRouteExperimental) { model.refreshEQ() }
            Text("Experimental route tries to mute the chosen app and play it back through the equalizer. If audio drops out, turn it off.").font(.footnote).foregroundStyle(.secondary)
            Picker("Editing EQ for", selection: $settings.data.eqApp) {
                Text("Current").tag("default")
                Text("Spotify").tag("spotify")
                Text("Music").tag("music")
                Text("TIDAL").tag("tidal")
                Text("Browser").tag("browser")
            }
            EQChart(points: model.eqResponse).frame(height: 90)
            HStack(alignment: .bottom, spacing: 16) {
                fader(0, "Sub")
                fader(1, "Low")
                fader(2, "Mid")
                fader(3, "Pres")
                fader(4, "Air")
            }
            .frame(height: 230)
            Button("Reset EQ") { settings.resetCurve(for: settings.data.eqApp); model.refreshEQ() }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
            HStack {
                Button("Play preview") { model.equalizer.playPreview(); model.eqStatus = model.equalizer.status }
                Button("Stop preview") { model.equalizer.stopPreview(); model.eqStatus = model.equalizer.status }
                Text(model.eqStatus).font(.footnote).foregroundStyle(.secondary)
            }
            Text("Shape how your music sounds — tune the lows, mids, and presence for each app.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var portal: some View {
        form("Portal", symbol: "iphone") {
            toggle("Portal", $settings.data.portalEnabled) { model.portal.restart() }
            picker("Transition", selection: $settings.data.portalEffect) { Text($0.title).tag($0) }
            toggle("Share clipboard", $settings.data.shareClipboard)
            Text(model.portalStatus).foregroundStyle(.secondary)
            if let image = QRCodeImage.make(PairingCode.make(deviceID: settings.data.deviceID, name: settings.data.macName, secret: settings.data.pairSecret)) {
                Image(nsImage: image).resizable().interpolation(.none).scaledToFit().frame(width: 160, height: 160)
            }
            Text("Scan this from the iPhone app. The Mac still asks before a new phone can connect.")
                .font(.footnote).foregroundStyle(.secondary)
            ForEach(settings.data.pairedDeviceIDs, id: \.self) { id in
                HStack {
                    Text(id).lineLimit(1).font(.caption.monospaced())
                    Spacer()
                    Button("Forget") { model.portal.forget(id) }
                }
            }
            Button("Show incoming folder") { model.portal.revealFolder() }
            TextField("Name shown to iPhone", text: $settings.data.macName)
        }
    }

    private var gestures: some View {
        form("Corner Gestures", symbol: "hand.draw") {
            toggle("Enable corner gestures", $settings.data.gesturesEnabled)
            Text("Move the pointer into any screen corner, then do a deliberate two-finger trackpad swipe, mouse wheel flick, middle-click, or ⌥+Click. Plain pointer movement never triggers an action, and Quit always asks about unsaved work (never force quits).")
                .font(.footnote)
                .foregroundStyle(.secondary)

            // Accessibility status card
            HStack(spacing: 12) {
                Image(systemName: model.accessibilityGranted ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .font(.title2)
                    .foregroundStyle(model.accessibilityGranted ? Color.green : Color.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.accessibilityGranted ? "Accessibility permission granted" : "Accessibility permission needed")
                        .font(.system(size: 13, weight: .semibold))
                    Text(model.accessibilityGranted
                         ? "Close Tab, Close Window, Minimize, and Dismiss Dialog are ready."
                         : "Required for Close Tab, Close Window, Minimize, and Dismiss Dialog. Quit App and Hide App work without it.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Grant Accessibility") {
                    _ = CornerGestureManager.requestAccessibilityPrompt()
                    model.gestures.refreshAccessibility()
                }
                Button("Open Accessibility Settings") {
                    CornerGestureManager.openAccessibilitySettings()
                }
                Button("Refresh") {
                    model.gestures.refreshAccessibility()
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.07)))

            // Trigger options
            VStack(alignment: .leading, spacing: 10) {
                Text("Trigger Methods").font(.headline)
                toggle("Trackpad two-finger swipe & mouse scroll wheel in corner", $settings.data.gestureSwipeScrollEnabled)
                toggle("Mouse middle-click or ⌥+Left-click in corner", $settings.data.gestureMouseClickEnabled)
                HStack {
                    Text("Corner zone size: \(Int(settings.data.gestureCornerSize)) pt")
                        .font(.system(size: 12.5))
                        .frame(width: 170, alignment: .leading)
                    Slider(value: $settings.data.gestureCornerSize, in: 32...96, step: 4)
                }
                HStack {
                    Text("Swipe threshold: \(Int(settings.data.gestureThreshold)) pt")
                        .font(.system(size: 12.5))
                        .frame(width: 170, alignment: .leading)
                    Slider(value: $settings.data.gestureThreshold, in: 24...90, step: 2)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.05)))

            // 2x2 Visual Screen Corner Grid
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Corner Actions").font(.headline)
                    Spacer()
                    Button("Reset Defaults") { settings.resetCornerGestures() }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.accentColor)
                }
                HStack(spacing: 12) {
                    cornerCard(.topLeft)
                    cornerCard(.topRight)
                }
                HStack(spacing: 12) {
                    cornerCard(.bottomLeft)
                    cornerCard(.bottomRight)
                }
            }

            // Visible Gesture-to-Action Mapping Summary
            VStack(alignment: .leading, spacing: 6) {
                Text("Active Gesture Mapping").font(.headline)
                ForEach(ScreenCorner.allCases) { corner in
                    let binding = settings.data.binding(for: corner)
                    HStack(spacing: 10) {
                        Image(systemName: corner.symbol)
                            .frame(width: 20)
                            .foregroundStyle(.secondary)
                        Text(corner.title)
                            .font(.system(size: 12.5, weight: .medium))
                            .frame(width: 140, alignment: .leading)
                        Image(systemName: binding.action.symbol)
                            .font(.system(size: 11.5))
                            .foregroundStyle(binding.action == .none ? Color.secondary : Color.accentColor)
                        Text(binding.summary)
                            .font(.system(size: 12.5))
                            .foregroundStyle(binding.action == .none ? .secondary : .primary)
                        Spacer()
                        if binding.action.needsAccessibility && !model.accessibilityGranted {
                            Text("Needs Accessibility")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(.vertical, 3)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.05)))

            if !model.lastGestureStatus.isEmpty {
                Text("Last triggered: \(model.lastGestureStatus)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            model.gestures.refreshAccessibility()
            appChoices = CornerGestureManager.availableApps()
        }
    }

    private func cornerCard(_ corner: ScreenCorner) -> some View {
        let current = settings.data.binding(for: corner)
        let actionBinding = Binding<CornerAction>(
            get: { settings.data.binding(for: corner).action },
            set: { newAction in
                var copy = settings.data.binding(for: corner)
                copy.action = newAction
                if newAction == .quitSpecificApp && copy.targetAppBundleID.isEmpty, let first = appChoices.first {
                    copy.targetAppBundleID = first.bundleID
                    copy.targetAppName = first.name
                }
                settings.data.setBinding(copy, for: corner)
            }
        )
        let appBinding = Binding<String>(
            get: { settings.data.binding(for: corner).targetAppBundleID },
            set: { newID in
                var copy = settings.data.binding(for: corner)
                copy.targetAppBundleID = newID
                copy.targetAppName = appChoices.first(where: { $0.bundleID == newID })?.name ?? newID
                settings.data.setBinding(copy, for: corner)
            }
        )

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: corner.symbol)
                    .foregroundStyle(Color.accentColor)
                Text(corner.shortTitle)
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
            }
            Picker("Action", selection: actionBinding) {
                ForEach(CornerAction.allCases) { action in
                    Text(action.title).tag(action)
                }
            }
            .labelsHidden()

            if current.action == .quitSpecificApp {
                Picker("App", selection: appBinding) {
                    if appChoices.isEmpty {
                        Text("No apps found").tag("")
                    } else {
                        if !current.targetAppBundleID.isEmpty && !appChoices.contains(where: { $0.bundleID == current.targetAppBundleID }) {
                            Text(current.targetAppName.isEmpty ? current.targetAppBundleID : current.targetAppName)
                                .tag(current.targetAppBundleID)
                        }
                        ForEach(appChoices) { app in
                            Text(app.name).tag(app.bundleID)
                        }
                    }
                }
                .labelsHidden()
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.07)))
    }

    private var sensory: some View {
        form("Sensory", symbol: "speaker.wave.2") {
            toggle("Volume indicator", $settings.data.showVolumeHUD)
            toggle("Brightness indicator", $settings.data.showBrightnessHUD)
            Text("Indicators appear in the notch when the system volume or display brightness changes. Reading them does not need Accessibility access.").font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var battery: some View {
        form("Battery", symbol: "bolt") {
            toggle("Show battery", $settings.data.showBattery)
            toggle("Charging alerts", $settings.data.chargingAlerts) {
                if settings.data.chargingAlerts { model.system.requestNotificationAccess() }
            }
            toggle("Low battery alerts", $settings.data.lowBatteryAlerts) {
                if settings.data.lowBatteryAlerts { model.system.requestNotificationAccess() }
            }
            if !settings.data.notificationsEnabled {
                Button("Grant Notifications") { model.system.requestNotificationAccess() }
                Text("Notifications are only requested when you grant them here or enable an alert above — never at launch.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Slider(value: $settings.data.lowBatteryThreshold, in: 5...50, step: 1) { Text("Low battery threshold") }
            Text(model.batteryPercent.map { "\($0)% \(model.charging ? "charging" : "on battery") \(model.lowPower ? "· Low Power Mode" : "")" } ?? "No battery")
                .foregroundStyle(.secondary)
        }
    }

    private var focus: some View {
        form("Focus", symbol: "moon") {
            toggle("Show Focus", $settings.data.showFocus)
            toggle("Manual Focus flag", $settings.data.focusManual)
            Button("Grant Focus access") { model.system.requestFocusAccess() }
            Text(model.focusAuthorized ? "Focus status is available." : "Focus status needs permission. Until then the manual flag is what the widget shows. The system prompt appears only when you tap Grant.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var weather: some View {
        form("Weather", symbol: "cloud") {
            toggle("Show weather", $settings.data.showWeather)
            picker("Units", selection: $settings.data.weatherUnits) { Text($0.title).tag($0) }
            toggle("Try WeatherKit first (optional)", $settings.data.preferWeatherKit)
            TextField("City (recommended — uses Open-Meteo geocoding, no Location permission)", text: $settings.data.weatherCity)
            HStack {
                Button("Refresh") {
                    if settings.data.weatherCity.trimmingCharacters(in: .whitespaces).isEmpty {
                        model.system.requestLocationWeather()
                    } else {
                        model.system.requestWeather()
                    }
                }
                Button("Grant Location") { model.system.requestLocationWeather() }
            }
            Text("\(model.weatherText) · \(model.weatherDetail)").foregroundStyle(.secondary)
            Text("Weather is powered by Open-Meteo (free, no API key). Enter a city to fetch forecasts with zero macOS Location permission. Location is only requested if you refresh with an empty city or tap Grant Location — never at launch.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var lock: some View {
        form("Lock Screen", symbol: "lock") {
            let passwordReady = PasswordVault.isSet || settings.data.passwordIsSet
            if !passwordReady {
                Text("Set a lock password first to enable Lock Screen and Face Unlock.")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.orange)
            }
            Toggle("Enable Lock Screen", isOn: Binding(
                get: { settings.data.lockScreenEnabled },
                set: { newValue in
                    guard passwordReady || !newValue else { return }
                    settings.data.lockScreenEnabled = newValue
                    if !newValue {
                        settings.data.faceUnlockEnabled = false
                        settings.data.autoLock = .never
                    }
                }
            ))
            .disabled(!passwordReady)
            Picker("Auto-lock", selection: $settings.data.autoLock) {
                ForEach(AutoLockChoice.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(!passwordReady || !settings.data.lockScreenEnabled)
            toggle("Widgets", $settings.data.lockWidgets)
            picker("Card position", selection: $settings.data.cardPosition) { Text($0.title).tag($0) }
            picker("Clock", selection: $settings.data.clockStyle) { Text($0.title).tag($0) }
            toggle("Depth effect", $settings.data.depthEffect)
            toggle("Motion art", $settings.data.motionArt)
            TextField("Motion art folder", text: $settings.data.motionFolder)
            picker("Wallpaper", selection: $settings.data.wallpaperSource) { Text($0.title).tag($0) }
            Button("Lock now") { model.lockNow(automatic: false) }
                .disabled(!model.canLockScreen)
            SecureField("New lock password", text: $password)
            SecureField("Repeat password", text: $passwordAgain)
            Button("Save password") { savePassword() }
            Text("This password only unlocks the in-app lock screen. It is stored as a PBKDF2 hash in the Keychain. Touch ID and the Mac password stay available. Notchi never locks without a password you set here.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var face: some View {
        form("Face ID", symbol: "faceid") {
            let passwordReady = PasswordVault.isSet || settings.data.passwordIsSet
            if !passwordReady || !settings.data.lockScreenEnabled {
                Text("Set a lock password first to enable Lock Screen and Face Unlock.")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.orange)
            }
            Toggle("Enable Face Unlock", isOn: Binding(
                get: { settings.data.faceUnlockEnabled },
                set: { newValue in
                    guard passwordReady, settings.data.lockScreenEnabled else { return }
                    settings.data.faceUnlockEnabled = newValue
                    if !newValue { model.face.stop() }
                }
            ))
            .disabled(!passwordReady || !settings.data.lockScreenEnabled)
            Text(model.face.status)
            Text(model.face.challenge).foregroundStyle(.secondary)
            if settings.data.faceUnlockEnabled {
                CameraPreview(session: model.face.camera.session).frame(width: 220, height: 140).clipShape(RoundedRectangle(cornerRadius: 16))
                HStack {
                    Button(model.face.isEnrolled ? "Retrain" : "Enroll") { model.face.startEnrollment() }
                    Button("Stop") { model.face.stop() }
                    Button("Delete face data") { model.face.delete() }
                }
            }
            Text("Camera access is requested only when you enroll. Only a Vision feature print is kept in the Keychain. After auto-lock, Touch ID or a password is required before Face ID works again.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var accessories: some View {
        form("Accessories", symbol: "airpodspro") {
            toggle("Show headphones", $settings.data.showAirPods) {
                if settings.data.showAirPods {
                    model.system.refreshAirPodsFromSettings()
                }
            }
            Text("Bluetooth is queried only after you enable Show headphones — never at launch.")
                .font(.footnote).foregroundStyle(.secondary)
            Text(model.airpodsName ?? "No AirPods or Beats device found").font(.headline)
            Text(model.airpods?.summary ?? "").foregroundStyle(.secondary)
            HStack {
                ForEach(["Off", "Transparency", "Noise Cancellation", "Adaptive"], id: \.self) { mode in
                    Button(mode) { model.system.setListeningMode(mode) }
                        .buttonStyle(.bordered)
                        .tint(settings.data.listeningMode == mode ? Color.accentColor : nil)
                }
            }
            Text("macOS does not publish a stable API for AirPods listening mode. The choice is saved here, and the app opens a Shortcut named Notchi AirPods Mode when one exists.").font(.footnote).foregroundStyle(.secondary)
            Text("Output").font(.headline).padding(.top, 8)
            ForEach(model.outputs) { device in
                Button { model.player.selectOutput(id: device.id) } label: {
                    HStack {
                        Image(systemName: device.symbol)
                        Text(device.name)
                        Spacer()
                        if device.name == model.outputName { Image(systemName: "checkmark") }
                    }
                }
                .buttonStyle(.plain)
            }
            Button("Refresh outputs") { model.player.refreshDevices() }
        }
    }

    private var license: some View {
        form("License", symbol: "key") {
            Text("Devices are tracked locally on this Mac (up to 3 entries) with no external license server.")
            Text("This Mac").font(.headline)
            Text(model.license.thisMac).font(.caption.monospaced()).textSelection(.enabled)
            Button("Add this Mac") { model.licenseMessage = model.license.addThisMac() }
            ForEach(model.license.devices) { device in
                HStack {
                    VStack(alignment: .leading) {
                        Text(device.name)
                        Text(device.id).font(.caption2.monospaced()).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Remove") { model.license.remove(device.id) }
                }
            }
            HStack {
                Button("Export") { exportDevices() }
                Button("Import") { importDevices() }
            }
            Text(model.licenseMessage).foregroundStyle(.secondary)
        }
    }

    private var update: some View {
        form("Update", symbol: "arrow.down.circle") {
            Text("Version \(BuildInfo.version)").font(.title3.bold())
            TextField("https manifest URL", text: $settings.data.updateURL)
            Button("Check") { Task { await model.updates.check(urlString: settings.data.updateURL) } }
            Button("Install into Applications") { model.updates.status = model.updates.installIntoApplications() }
            Text(model.updates.status).foregroundStyle(.secondary)
            Text(model.updates.notes).font(.footnote)
        }
    }

    private var diagnostics: some View {
        form("Diagnostics", symbol: "stethoscope") {
            Text(model.diagnostics).font(.system(size: 12, design: .monospaced)).textSelection(.enabled)
            HStack {
                Button("Refresh") { model.refreshDiagnostics() }
                Button("Copy") { model.copyDiagnostics() }
            }
        }
    }

    private func form<Content: View>(_ title: String, symbol: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: embedded ? 10 : 14) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                Text(title).font(.system(size: embedded ? 16 : 28, weight: .semibold))
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, embedded ? 8 : 0)
        .clipped()
    }

    private func toggle(_ title: String, _ binding: Binding<Bool>, action: (() -> Void)? = nil) -> some View {
        Toggle(title, isOn: Binding(get: { binding.wrappedValue }, set: { newValue in
            binding.wrappedValue = newValue
            action?()
        }))
    }

    private func picker<Selection: Hashable, Label: View>(_ title: String, selection: Binding<Selection>, @ViewBuilder labels: @escaping (Selection) -> Label) -> some View where Selection: CaseIterable, Selection.AllCases: RandomAccessCollection {
        Picker(title, selection: selection) {
            ForEach(Array(Selection.allCases), id: \.self) { value in labels(value) }
        }
        .pickerStyle(.segmented)
    }

    private func fader(_ index: Int, _ label: String) -> some View {
        let binding = Binding<Double>(
            get: { settings.curve(for: settings.data.eqApp).gains[index] },
            set: { newValue in
                var curve = settings.curve(for: settings.data.eqApp)
                switch index {
                case 0: curve.sub = newValue
                case 1: curve.low = newValue
                case 2: curve.mid = newValue
                case 3: curve.presence = newValue
                default: curve.air = newValue
                }
                settings.updateCurve(curve, for: settings.data.eqApp)
                model.refreshEQ()
            }
        )
        return VerticalFader(value: binding, label: label)
    }

    private func sourceColor(_ source: MediaSourcePreference) -> Color {
        switch source {
        case .auto: return Color(white: 0.22)
        case .spotify: return Color(red: 0.11, green: 0.73, blue: 0.33)
        case .music: return Color(red: 0.98, green: 0.18, blue: 0.29)
        }
    }

    private func savePassword() {
        guard password.count >= 4, password == passwordAgain else {
            model.licenseMessage = "Use at least 4 characters and match both fields."
            return
        }
        PasswordVault.set(password: password)
        settings.data.passwordIsSet = true
        password = ""
        passwordAgain = ""
        model.showHUD(.message("Lock password saved"))
    }

    private func exportDevices() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "notchi-devices.json"
        if panel.runModal() == .OK, let url = panel.url {
            try? model.license.exportData().write(to: url)
        }
    }

    private func importDevices() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url, let data = try? Data(contentsOf: url) {
            model.licenseMessage = model.license.importData(data)
        }
    }
}

private struct SettingsWindowBackdrop: View {
    var appearance: AppearanceKind
    var glassStyleRaw: String = GlassStyle.defaultRawValue

    var body: some View {
        let glassStyle = GlassStyle(rawStored: glassStyleRaw)
        let chrome = Chrome.forAppearance(appearance, glassStyle: glassStyle)
        ZStack {
            if chrome.useMaterial {
                LiquidGlassBackdrop(
                    material: .hudWindow,
                    blendingMode: .behindWindow,
                    isEmphasized: glassStyle == .obsidian || chrome.isLight
                )
            }
            chrome.panelFill
            if chrome.isClearCrystal {
                chrome.crystalSheen
                    .allowsHitTesting(false)
            }
        }
    }
}

struct VerticalFader: View {
    @Binding var value: Double
    var label: String

    var body: some View {
        VStack(spacing: 8) {
            Text(TimeFormat.gain(value)).font(.system(size: 12, weight: .medium, design: .rounded))
            GeometryReader { proxy in
                ZStack {
                    Capsule().fill(.white.opacity(0.22)).frame(width: 4)
                    Circle().fill(.white).frame(width: 16, height: 16).offset(y: knob(in: proxy.size.height))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    let ratio = 1 - min(1, max(0, drag.location.y / max(proxy.size.height, 1)))
                    let raw = ratio * 24 - 12
                    value = (raw * 2).rounded() / 2
                })
            }
            .frame(width: 44, height: 160)
            Text(label).font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func knob(in height: CGFloat) -> CGFloat {
        let ratio = (value + 12) / 24
        return (0.5 - ratio) * (height - 16)
    }
}

struct EQChart: View {
    var points: [(Double, Double)]
    var body: some View {
        Canvas { context, size in
            guard points.count > 1 else { return }
            var path = Path()
            for (index, point) in points.enumerated() {
                let x = size.width * CGFloat(index) / CGFloat(points.count - 1)
                let db = min(12, max(-12, point.1))
                let y = size.height * CGFloat(1 - (db + 12) / 24)
                let point = CGPoint(x: x, y: y)
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            context.stroke(path, with: .color(.white.opacity(0.9)), lineWidth: 2)
        }
        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.05)))
    }
}

enum SettingIndex {
    static let entries: [(String, SettingsPage)] = [
        ("Appearance Liquid Glass Clear iOS Glass Obsidian Matte Black", .general),
        ("Glass style clear crystal translucent", .general),
        ("Simulate notch external display hover notch to open", .general),
        ("Launch at login", .general),
        ("Haptic strength light hard", .general),
        ("Round bottom corners", .general),
        ("Keep display awake", .general),
        ("Demo track", .general),
        ("Media player Spotify Music Auto source", .media),
        ("Left button lyrics output repeat equalizer", .media),
        ("Syllable timing lyrics", .media),
        ("Repeat shuffle", .media),
        ("Equalizer Sub Low Mid Pres Air reset", .media),
        ("Experimental audio route", .media),
        ("Portal clipboard pairing QR transition rainbow paper plane volcano", .portal),
        ("Corner gestures trackpad mouse swipe scroll middle click close tab window quit app dismiss dialog accessibility", .gestures),
        ("Volume brightness indicator sensory", .sensory),
        ("Battery charging low power alert", .battery),
        ("Focus Do Not Disturb", .focus),
        ("Weather city units Open-Meteo WeatherKit", .weather),
        ("Lock screen widgets card position clock depth motion art wallpaper auto-lock", .lockScreen),
        ("Lock password", .lockScreen),
        ("Face ID enroll delete retrain liveness", .face),
        ("AirPods listening mode Transparency Noise Cancellation Adaptive output HomePod", .accessories),
        ("License devices local", .license),
        ("Update install Applications", .update),
        ("Diagnostics CPU memory copy", .diagnostics)
    ]

    static func match(_ query: String) -> [SearchHit] {
        let needle = query.lowercased()
        return entries.enumerated().compactMap { index, entry in
            guard entry.0.lowercased().contains(needle) || entry.1.title.lowercased().contains(needle) else { return nil }
            return SearchHit(id: "\(index)", title: entry.0, page: entry.1)
        }
    }
}

struct SearchHit: Identifiable {
    var id: String
    var title: String
    var page: SettingsPage
}

enum QRCodeImage {
    static func make(_ string: String) -> NSImage? {
        guard let data = string.data(using: .utf8), let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        let rep = NSCIImageRep(ciImage: scaled)
        let image = NSImage(size: rep.size)
        image.addRepresentation(rep)
        return image
    }
}
