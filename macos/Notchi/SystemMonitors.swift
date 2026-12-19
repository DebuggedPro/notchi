import AppKit
import CoreLocation
import Foundation
import IOBluetooth
import IOKit
import IOKit.ps
import IOKit.pwr_mgt
import Intents
import ServiceManagement
import UserNotifications
#if canImport(WeatherKit)
import WeatherKit
#endif

@MainActor
final class SystemMonitors: NSObject {
    unowned let model: AppModel
    private var timers: [Timer] = []
    private var volumeListener: AudioListener?
    private var deviceListener: AudioListener?
    private var lastVolume: Float?
    private var lastBrightness: Float?
    private var lastCharging = false
    private var announcedLowBattery = false
    private var awakeAssertion: IOPMAssertionID = 0
    private let location = LocationBox()
    private var corners = CornerMaskController()
    private var startedAt = Date()
    private var nextWeather = Date.distantPast

    init(model: AppModel) {
        self.model = model
        super.init()
    }

    func start() {
        startedAt = Date()
        // Do not request Notifications / Location / Bluetooth / folder access here.
        // Permissions are granted one-by-one in Setup or when the user enables a feature.
        location.onLocation = { [weak self] location in
            Task { @MainActor in await self?.loadWeather(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude) }
        }
        location.onDenied = { [weak self] in
            Task { @MainActor in self?.model.weatherDetail = "Location unavailable. Enter a city in Weather settings." }
        }
        refreshLoginItem()
        refreshBattery()
        refreshAirPods()
        refreshFocus()
        refreshBrightness(announce: false)
        if model.settings.data.wallpaperSource != .desktop {
            refreshWallpaper()
        }
        volumeListener = AudioSystem.observeVolume { [weak self] in
            Task { @MainActor in self?.noteVolume() }
        }
        deviceListener = AudioSystem.observeDefaultDevice { [weak self] in
            Task { @MainActor in
                self?.model.player.refreshDevices()
                self?.noteVolume(force: false)
            }
        }
        let timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.periodic() }
        }
        timers.append(timer)
        periodic()
    }

    /// Explicit user action — triggers the single Notifications system prompt.
    func requestNotificationAccess(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            Task { @MainActor in
                if granted {
                    self.model.settings.data.notificationsEnabled = true
                }
                completion?(granted)
            }
        }
    }

    /// Explicit user action — may show the Location prompt when no city is set.
    func requestLocationWeather() {
        location.request()
    }

    func stop() {
        timers.forEach { $0.invalidate() }
        volumeListener?.cancel()
        deviceListener?.cancel()
        releaseAwake()
        corners.clear()
    }

    func requestWeather() {
        guard model.settings.data.showWeather else { return }
        let city = model.settings.data.weatherCity.trimmingCharacters(in: .whitespaces)
        if !city.isEmpty {
            Task { await geocode(city) }
            return
        }
        // Location prompt only when the user explicitly refreshes with an empty city
        // (Settings / Setup "Grant Location"), never automatically at launch.
        location.request()
    }

    func requestFocusAccess() {
        INFocusStatusCenter.default.requestAuthorization { _ in
            Task { @MainActor in self.refreshFocus() }
        }
    }

    func setListeningMode(_ mode: String) {
        model.settings.data.listeningMode = mode
        Haptics.play(model.settings.data.haptic)
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=?")
        let text = mode.addingPercentEncoding(withAllowedCharacters: allowed) ?? mode
        if let url = URL(string: "shortcuts://run-shortcut?name=Notchi%20AirPods%20Mode&input=text&text=\(text)") {
            NSWorkspace.shared.open(url)
        }
        model.showHUD(.message("\(mode) saved. A Shortcut named Notchi AirPods Mode runs if you added one."))
    }

    func refreshLoginItem() {
        do {
            if model.settings.data.launchAtLogin {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            model.playerError = "Login item: \(error.localizedDescription)"
        }
    }

    func syncCorners() {
        corners.sync(enabled: model.settings.data.roundCorners, radius: CGFloat(model.settings.data.cornerRadius), screenID: model.settings.data.displayID)
    }

    private func periodic() {
        refreshBattery()
        refreshAirPods()
        refreshFocus()
        refreshBrightness(announce: true)
        refreshWallpaper()
        syncCorners()
        updateAwake()
        noteIdle()
        // Weather: only refresh when enabled and a city is set (no silent Location prompt).
        let city = model.settings.data.weatherCity.trimmingCharacters(in: .whitespaces)
        if model.settings.data.showWeather, !city.isEmpty,
           Date() > nextWeather && (model.weatherText == "--" || Int(Date().timeIntervalSince(startedAt)) % 1200 < 5) {
            nextWeather = Date().addingTimeInterval(model.weatherText == "--" ? 45 : 1200)
            Task { await geocode(city) }
        }
    }

    private func noteVolume(force: Bool = true) {
        guard let volume = AudioSystem.readVolume() else { return }
        let previous = lastVolume
        lastVolume = volume
        guard force, let previous, abs(previous - volume) > 0.01, model.settings.data.showVolumeHUD else { return }
        model.showHUD(.volume(volume))
    }

    private func refreshBrightness(announce: Bool) {
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        guard let display = number?.uint32Value, let value = DisplayBrightness.read(display) else { return }
        let previous = lastBrightness
        lastBrightness = value
        guard announce, let previous, abs(previous - value) > 0.015, model.settings.data.showBrightnessHUD else { return }
        model.showHUD(.brightness(value))
    }

    private func refreshBattery() {
        let reading = BatteryReader.read()
        model.batteryPercent = reading.percent
        model.charging = reading.charging
        model.onBattery = reading.onBattery
        model.lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        if reading.charging && !lastCharging && model.settings.data.chargingAlerts {
            notify(title: "Charging", body: "Mac is plugged in.")
            model.showHUD(.message("Charging"))
        }
        lastCharging = reading.charging
        if let percent = reading.percent, model.settings.data.lowBatteryAlerts, reading.onBattery {
            if Double(percent) <= model.settings.data.lowBatteryThreshold {
                if !announcedLowBattery {
                    announcedLowBattery = true
                    notify(title: "Low battery", body: "\(percent)% remaining.")
                    model.showHUD(.message("Low battery \(percent)%"))
                }
            } else {
                announcedLowBattery = false
            }
        }
    }

    private var airPodsScanInFlight = false

    /// Explicit Settings / Setup action after the user enables accessories.
    func refreshAirPodsFromSettings() {
        refreshAirPods()
    }

    private func refreshAirPods() {
        guard model.settings.data.showAirPods else {
            model.airpodsName = nil
            model.airpods = nil
            return
        }
        // IOBluetoothDevice.pairedDevices() blocks while the Bluetooth permission
        // prompt is unanswered, so scan off the main thread.
        guard !airPodsScanInFlight else { return }
        airPodsScanInFlight = true
        Task.detached(priority: .utility) { [weak self] in
            let hit = AirPodsScanner.scan()
            await self?.applyAirPods(hit)
        }
    }

    private func applyAirPods(_ hit: AirPodsHit?) {
        airPodsScanInFlight = false
        guard model.settings.data.showAirPods else { return }
        if let hit = hit {
            model.airpodsName = hit.name
            model.airpods = hit.battery
        } else {
            model.airpodsName = nil
            model.airpods = nil
        }
    }

    func refreshFocus() {
        let center = INFocusStatusCenter.default
        model.focusAuthorized = center.authorizationStatus == .authorized
        if center.authorizationStatus == .authorized {
            model.focusOn = center.focusStatus.isFocused == true
            model.focusLabel = model.focusOn ? "Focus" : "Available"
        } else {
            model.focusOn = model.settings.data.focusManual
            model.focusLabel = model.focusOn ? "Focus" : "Focus"
        }
    }

    private var wallpaperLoadInFlight = false

    private func refreshWallpaper() {
        let screen = NotchScreen.screen(id: model.settings.data.displayID)
        switch model.settings.data.wallpaperSource {
        case .album:
            model.lightWallpaper = false
            model.desktopWallpaper = nil
        case .abstract:
            model.lightWallpaper = false
            model.desktopWallpaper = nil
        case .desktop:
            // Reading the wallpaper file can prompt for folder access. Only do this
            // after setup, and never at cold launch before the user opts in.
            guard model.settings.data.setupComplete else { return }
            guard !wallpaperLoadInFlight, let url = NSWorkspace.shared.desktopImageURL(for: screen) else { return }
            wallpaperLoadInFlight = true
            Task.detached(priority: .utility) { [weak self] in
                let data = try? Data(contentsOf: url)
                await self?.applyWallpaper(data)
            }
        }
    }

    private func applyWallpaper(_ data: Data?) {
        wallpaperLoadInFlight = false
        guard model.settings.data.wallpaperSource == .desktop, let data, let image = NSImage(data: data) else { return }
        model.lightWallpaper = WallpaperLuma.isLight(image)
        model.desktopWallpaper = image
    }

    private func updateAwake() {
        let shouldHold = model.settings.data.keepAwake && model.playing
        if shouldHold && awakeAssertion == 0 {
            var assertion: IOPMAssertionID = 0
            let result = IOPMAssertionCreateWithName(
                kIOPMAssertionTypeNoDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Music is playing" as CFString,
                &assertion
            )
            if result == kIOReturnSuccess { awakeAssertion = assertion }
        } else if !shouldHold {
            releaseAwake()
        }
    }

    private func releaseAwake() {
        if awakeAssertion != 0 {
            IOPMAssertionRelease(awakeAssertion)
            awakeAssertion = 0
        }
    }

    private func noteIdle() {
        guard model.settings.data.lockScreenEnabled, PasswordVault.isSet,
              model.settings.data.setupComplete, !model.locked else { return }
        guard Date().timeIntervalSince(startedAt) > 12 else { return }
        guard let limit = model.settings.data.autoLock.seconds else { return }
        let kinds: [CGEventType] = [.mouseMoved, .leftMouseDown, .rightMouseDown, .keyDown, .scrollWheel]
        let idle = kinds.map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }.min() ?? 0
        if idle >= limit {
            model.lockNow(automatic: true)
        }
    }

    private func geocode(_ city: String) async {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [URLQueryItem(name: "name", value: city), URLQueryItem(name: "count", value: "1")]
        guard let url = components?.url else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(GeoResponse.self, from: data)
            guard let place = decoded.results?.first else {
                model.weatherDetail = "No match for \(city)"
                return
            }
            await loadWeather(latitude: place.latitude, longitude: place.longitude)
        } catch {
            model.weatherDetail = error.localizedDescription
        }
    }

    private func loadWeather(latitude: Double, longitude: Double) async {
        if model.settings.data.preferWeatherKit, let kit = await weatherKit(latitude: latitude, longitude: longitude) {
            model.weatherText = "\(Int(kit.temp.rounded()))°"
            model.weatherSymbol = kit.symbol
            model.weatherDetail = "WeatherKit"
            return
        }
        await openMeteo(latitude: latitude, longitude: longitude)
    }

    private func weatherKit(latitude: Double, longitude: Double) async -> (temp: Double, symbol: String)? {
        #if canImport(WeatherKit)
        do {
            let location = CLLocation(latitude: latitude, longitude: longitude)
            let weather = try await WeatherService.shared.weather(for: location)
            let unit: UnitTemperature = model.settings.data.weatherUnits == .celsius ? .celsius : .fahrenheit
            let temp = weather.currentWeather.temperature.converted(to: unit).value
            return (temp, weather.currentWeather.symbolName)
        } catch {
            model.weatherDetail = "WeatherKit unavailable, using Open-Meteo"
            return nil
        }
        #else
        return nil
        #endif
    }

    private func openMeteo(latitude: Double, longitude: Double) async {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "temperature_unit", value: model.settings.data.weatherUnits.queryValue)
        ]
        guard let url = components?.url else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(ForecastResponse.self, from: data)
            model.weatherText = "\(Int(decoded.current.temperature_2m.rounded()))°"
            model.weatherSymbol = WeatherSymbols.symbol(for: decoded.current.weather_code)
            if model.weatherDetail.isEmpty || model.weatherDetail.hasPrefix("WeatherKit") {
                model.weatherDetail = "Open-Meteo"
            } else if !model.weatherDetail.contains("Open-Meteo") {
                model.weatherDetail = "Open-Meteo"
            }
        } catch {
            model.weatherDetail = error.localizedDescription
        }
    }

    private func notify(title: String, body: String) {
        guard model.settings.data.notificationsEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }
}

private struct ForecastResponse: Decodable {
    struct Current: Decodable {
        var temperature_2m: Double
        var weather_code: Int
    }
    var current: Current
}

private struct GeoResponse: Decodable {
    struct Place: Decodable {
        var latitude: Double
        var longitude: Double
    }
    var results: [Place]?
}

enum WeatherSymbols {
    static func symbol(for code: Int) -> String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55, 61, 63, 65, 80, 81, 82: return "cloud.rain.fill"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow.fill"
        case 95, 96, 99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }
}

final class LocationBox: NSObject, CLLocationManagerDelegate {
    let manager = CLLocationManager()
    var onLocation: ((CLLocation) -> Void)?
    var onDenied: (() -> Void)?

    func request() {
        manager.delegate = self
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let location = locations.last { onLocation?(location) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        onDenied?()
    }
}

enum BatteryReader {
    struct Reading {
        var percent: Int?
        var charging: Bool
        var onBattery: Bool
    }

    static func read() -> Reading {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return Reading(percent: nil, charging: false, onBattery: false)
        }
        for item in list {
            guard let raw = IOPSGetPowerSourceDescription(blob, item)?.takeUnretainedValue() as? [String: Any] else { continue }
            let state = raw[kIOPSPowerSourceStateKey] as? String ?? ""
            if state != kIOPSBatteryPowerValue && state != kIOPSACPowerValue { continue }
            let current = raw[kIOPSCurrentCapacityKey] as? Int ?? (raw[kIOPSCurrentCapacityKey] as? NSNumber)?.intValue
            let max = (raw[kIOPSMaxCapacityKey] as? Int) ?? (raw[kIOPSMaxCapacityKey] as? NSNumber)?.intValue ?? 100
            let charging = (raw[kIOPSIsChargingKey] as? Bool) ?? ((raw[kIOPSIsChargingKey] as? NSNumber)?.boolValue ?? false)
            let percent = (current != nil && max > 0) ? Int((Double(current!) / Double(max) * 100).rounded()) : nil
            return Reading(percent: percent, charging: charging, onBattery: state == kIOPSBatteryPowerValue)
        }
        return Reading(percent: nil, charging: false, onBattery: false)
    }
}

struct AirPodsHit {
    var name: String
    var battery: AirPodsBattery
}

enum AirPodsScanner {
    static func scan() -> AirPodsHit? {
        let root = IORegistryGetRootEntry(kIOMainPortDefault)
        defer { IOObjectRelease(root) }
        var found: AirPodsHit?
        walk(root, found: &found)
        if found == nil {
            found = bluetoothName()
        }
        return found
    }

    private static func walk(_ entry: io_registry_entry_t, found: inout AirPodsHit?) {
        var properties: Unmanaged<CFMutableDictionary>?
        if IORegistryEntryCreateCFProperties(entry, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
           let dict = properties?.takeRetainedValue() as? [String: Any] {
            let name = string(dict["Product"]) ?? string(dict["DeviceName"]) ?? string(dict["USB Product Name"]) ?? ""
            let left = integer(dict["BatteryPercentLeft"])
            let right = integer(dict["BatteryPercentRight"])
            let casePercent = integer(dict["BatteryPercentCase"])
            let single = integer(dict["BatteryPercent"])
            let interesting = name.localizedCaseInsensitiveContains("AirPod") || name.localizedCaseInsensitiveContains("Beats")
            if interesting || (left != nil && right != nil && name.localizedCaseInsensitiveContains("Head")) {
                let battery = AirPodsBattery(left: left, right: right, casePercent: casePercent, single: single)
                if found == nil || left != nil || single != nil {
                    found = AirPodsHit(name: name.isEmpty ? "Headphones" : name, battery: battery)
                }
            }
        }
        var iterator: io_iterator_t = 0
        guard IORegistryEntryGetChildIterator(entry, kIOServicePlane, &iterator) == KERN_SUCCESS else { return }
        defer { IOObjectRelease(iterator) }
        while case let child = IOIteratorNext(iterator), child != 0 {
            walk(child, found: &found)
            IOObjectRelease(child)
        }
    }

    private static func bluetoothName() -> AirPodsHit? {
        guard let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else { return nil }
        for device in devices where device.isConnected() {
            let name = device.name ?? ""
            if name.localizedCaseInsensitiveContains("AirPod") || name.localizedCaseInsensitiveContains("Beats") {
                return AirPodsHit(name: name, battery: AirPodsBattery())
            }
        }
        return nil
    }

    private static func string(_ value: Any?) -> String? {
        if let text = value as? String, !text.isEmpty { return text }
        return nil
    }

    private static func integer(_ value: Any?) -> Int? {
        if let number = value as? Int { return number }
        if let number = value as? NSNumber { return number.intValue }
        return nil
    }
}

enum DisplayBrightness {
    static func read(_ display: CGDirectDisplayID) -> Float? {
        guard let service = servicePort(display) else { return nil }
        defer { IOObjectRelease(service) }
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "IODisplayGetFloatParameter") else { return nil }
        typealias Getter = @convention(c) (UInt32, UInt32, CFString, UnsafeMutablePointer<Float>) -> Int32
        var value: Float = 0
        let function = unsafeBitCast(symbol, to: Getter.self)
        let result = function(service, 0, "brightness" as CFString, &value)
        return result == 0 ? value : nil
    }

    static func write(_ display: CGDirectDisplayID, _ value: Float) -> Bool {
        guard let service = servicePort(display) else { return false }
        defer { IOObjectRelease(service) }
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "IODisplaySetFloatParameter") else { return false }
        typealias Setter = @convention(c) (UInt32, UInt32, CFString, Float) -> Int32
        let function = unsafeBitCast(symbol, to: Setter.self)
        return function(service, 0, "brightness" as CFString, min(1, max(0, value))) == 0
    }

    private static func servicePort(_ display: CGDirectDisplayID) -> io_service_t? {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGDisplayIOServicePort") else { return nil }
        typealias Lookup = @convention(c) (UInt32) -> UInt32
        let function = unsafeBitCast(symbol, to: Lookup.self)
        let service = function(display)
        return service == 0 ? nil : service
    }
}

enum WallpaperLuma {
    static func isLight(_ image: NSImage) -> Bool {
        let size = NSSize(width: 8, height: 8)
        let sample = NSImage(size: size)
        sample.lockFocus()
        image.draw(in: NSRect(origin: .zero, size: size))
        sample.unlockFocus()
        guard let tiff = sample.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return false }
        var total: CGFloat = 0
        var count: CGFloat = 0
        for x in 0..<8 {
            for y in 0..<8 {
                guard let color = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                total += color.redComponent * 0.2126 + color.greenComponent * 0.7152 + color.blueComponent * 0.0722
                count += 1
            }
        }
        guard count > 0 else { return false }
        return total / count > 0.72
    }
}

@MainActor
final class CornerMaskController {
    private var windows: [NSWindow] = []

    func sync(enabled: Bool, radius: CGFloat, screenID: String) {
        clear()
        guard enabled, radius > 1 else { return }
        let screen = NotchScreen.screen(id: screenID)
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.level = .statusBar
        window.ignoresMouseEvents = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        window.contentView = CornerMaskView(radius: radius)
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()
        windows = [window]
    }

    func clear() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
    }
}

final class CornerMaskView: NSView {
    var radius: CGFloat
    init(radius: CGFloat) {
        self.radius = radius
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        let r = min(radius, min(bounds.width, bounds.height) / 2)
        let left = NSBezierPath()
        left.move(to: NSPoint(x: 0, y: 0))
        left.line(to: NSPoint(x: r, y: 0))
        left.appendArc(withCenter: NSPoint(x: r, y: r), radius: r, startAngle: 270, endAngle: 180, clockwise: true)
        left.close()
        left.fill()
        let right = NSBezierPath()
        right.move(to: NSPoint(x: bounds.width, y: 0))
        right.line(to: NSPoint(x: bounds.width - r, y: 0))
        right.appendArc(withCenter: NSPoint(x: bounds.width - r, y: r), radius: r, startAngle: 270, endAngle: 0, clockwise: false)
        right.close()
        right.fill()
    }
}
