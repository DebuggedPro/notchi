import AppKit
import Foundation
import NotchCore

@MainActor
final class NowPlayingController {
    unowned let model: AppModel
    private var polling = false
    private var clock = PlaybackClock(anchorTime: 0, anchorDate: Date(), playing: false, duration: 0)
    private var uiTimer: Timer?
    private var pollTimer: Timer?
    private var demoStart = Date()
    private let demoDuration: TimeInterval = 214
    private var lastArtworkKey = ""
    private var suppressSeekUntil = Date.distantPast
    private var spotifyObserver: NSObjectProtocol?
    private var demoReady = false

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        spotifyObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.spotify.client.PlaybackStateChanged"),
            object: nil,
            queue: .main
        ) { [weak self] note in
            Task { @MainActor in self?.applySpotifyNotification(note) }
        }
        uiTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.poll() }
        }
        Task { await poll() }
        refreshDevices()
    }

    func stop() {
        uiTimer?.invalidate()
        pollTimer?.invalidate()
        if let spotifyObserver {
            DistributedNotificationCenter.default().removeObserver(spotifyObserver)
        }
    }

    func toggle() {
        guard model.settings.data.mediaEnabled else { return }
        if model.settings.data.demoMode {
            model.playing.toggle()
            anchor(position: model.position, playing: model.playing)
            return
        }
        switch model.sourceKey {
        case "spotify":
            runControl("tell application \"Spotify\" to playpause")
        case "music":
            runControl("tell application \"Music\" to playpause")
        default:
            MediaKeys.tap(.play)
            model.playing.toggle()
            anchor(position: model.position, playing: model.playing)
        }
    }

    func next() {
        Haptics.play(model.settings.data.haptic)
        guard model.settings.data.mediaEnabled else { return }
        if model.settings.data.demoMode {
            demoStart = Date()
            return
        }
        switch model.sourceKey {
        case "spotify": runControl("tell application \"Spotify\" to next track")
        case "music": runControl("tell application \"Music\" to next track")
        default: MediaKeys.tap(.next)
        }
    }

    func previous() {
        Haptics.play(model.settings.data.haptic)
        guard model.settings.data.mediaEnabled else { return }
        if model.settings.data.demoMode {
            demoStart = Date()
            return
        }
        switch model.sourceKey {
        case "spotify": runControl("tell application \"Spotify\" to previous track")
        case "music": runControl("tell application \"Music\" to previous track")
        default: MediaKeys.tap(.previous)
        }
    }

    func seek(_ time: TimeInterval) {
        let clamped = max(0, min(time, model.duration > 0 ? model.duration : time))
        model.position = clamped
        anchor(position: clamped, playing: model.playing)
        suppressSeekUntil = Date().addingTimeInterval(0.8)
        guard model.settings.data.mediaEnabled, !model.settings.data.demoMode else { return }
        let seconds = String(format: "%.3f", clamped)
        switch model.sourceKey {
        case "spotify":
            runControl("tell application \"Spotify\" to set player position to \(seconds)")
        case "music":
            runControl("tell application \"Music\" to set player position to \(seconds)")
        default:
            break
        }
    }

    func cycleRepeat() {
        let next = model.settings.data.repeatMode.next
        model.settings.data.repeatMode = next
        pushTransportFlags()
    }

    func toggleShuffle() {
        model.settings.data.shuffle.toggle()
        pushTransportFlags()
    }

    func refreshDevices() {
        let devices = AudioSystem.outputDevices()
        model.outputs = devices
        if let current = devices.first(where: { $0.id == AudioSystem.defaultOutputID() }) ?? devices.first {
            model.outputName = current.name
            model.outputSymbol = current.symbol
        }
    }

    func selectOutput(id: UInt32) {
        AudioSystem.setDefaultOutput(id)
        refreshDevices()
        model.showOutputPicker = false
    }

    private func tick() {
        guard model.settings.data.mediaEnabled else { return }
        let position = clock.position(at: Date())
        if model.playing, model.settings.data.repeatMode == .one, model.duration > 1, position >= model.duration - 0.15 {
            seek(0)
            return
        }
        model.position = position
        let lines = LRCParser.linesForDisplay(model.lyrics, syllableTiming: model.settings.data.syllableTiming)
        model.displayLyrics = lines
        model.lyricIndex = LRCParser.lineIndex(at: position, in: lines)
        if model.spectrum.isEmpty {
            let phase = position
            model.waveform = (0..<28).map { index in
                let wave = sin(Double(index) * 0.62 + phase * 2.4) * 0.35 + cos(Double(index) * 0.21 + phase) * 0.2
                return CGFloat(min(1, max(0.12, 0.5 + wave)))
            }
        } else {
            model.waveform = model.spectrum.map { CGFloat(min(1, max(0.08, $0))) }
        }
    }

    private func poll() async {
        guard model.settings.data.mediaEnabled, !polling else { return }
        // Defer AppleScript / Automation prompts until first-run setup finishes.
        guard model.settings.data.setupComplete || model.settings.data.demoMode else { return }
        polling = true
        defer { polling = false }
        if model.settings.data.demoMode {
            applyDemo()
            return
        }
        let preference = model.settings.data.mediaSource
        let spotify = await ScriptBridge.spotify()
        let music = await ScriptBridge.music()
        if preference == .spotify {
            applyScript(spotify, key: "spotify", label: "Spotify")
            return
        }
        if preference == .music {
            applyScript(music, key: "music", label: "Music")
            return
        }
        if let spotify, spotify.playing {
            applyScript(spotify, key: "spotify", label: "Spotify")
            return
        }
        if let music, music.playing {
            applyScript(music, key: "music", label: "Music")
            return
        }
        if let web = WindowMedia.frontmost() {
            applyWindow(web)
            return
        }
        if let spotify {
            applyScript(spotify, key: "spotify", label: "Spotify")
        } else if let music {
            applyScript(music, key: "music", label: "Music")
        }
    }

    private func applyDemo() {
        if !demoReady {
            demoReady = true
            demoStart = Date()
            model.playing = true
        }
        let elapsed = Date().timeIntervalSince(demoStart).truncatingRemainder(dividingBy: demoDuration)
        model.title = "North Window"
        model.artist = "Lantern Radio"
        model.album = "Evening Field"
        model.sourceLabel = "Demo"
        model.sourceKey = "default"
        model.duration = demoDuration
        if model.artworkID != "demo" {
            model.artwork = ArtworkFactory.demo()
            model.artworkID = "demo"
        }
        if Date() >= suppressSeekUntil {
            anchor(position: elapsed, playing: model.playing)
            model.position = clock.position(at: Date())
        }
    }

    private func applyScript(_ snapshot: ScriptSnapshot?, key: String, label: String) {
        guard let snapshot, snapshot.state != "stopped", !snapshot.title.isEmpty else { return }
        let playing = snapshot.state == "playing"
        let duration = key == "spotify" ? snapshot.duration / 1000 : snapshot.duration
        publish(
            title: snapshot.title,
            artist: snapshot.artist,
            album: snapshot.album,
            playing: playing,
            position: snapshot.position,
            duration: duration > 1 ? duration : snapshot.duration,
            sourceKey: key,
            sourceLabel: label,
            artworkURL: snapshot.artwork.hasPrefix("http") ? URL(string: snapshot.artwork) : nil,
            artworkFile: snapshot.artwork.hasPrefix("/") ? snapshot.artwork : nil
        )
    }

    private func applyWindow(_ item: WindowTrack) {
        publish(
            title: item.title,
            artist: item.artist,
            album: item.source,
            playing: true,
            position: model.sourceKey == item.key && model.title == item.title ? model.position : 0,
            duration: 0,
            sourceKey: item.key,
            sourceLabel: item.source,
            artworkURL: nil,
            artworkFile: nil
        )
    }

    private func publish(
        title: String,
        artist: String,
        album: String,
        playing: Bool,
        position: TimeInterval,
        duration: TimeInterval,
        sourceKey: String,
        sourceLabel: String,
        artworkURL: URL?,
        artworkFile: String?
    ) {
        let started = playing && !model.playing
        let trackChanged = model.title != title || model.artist != artist
        model.title = title
        model.artist = artist
        model.album = album
        model.playing = playing
        model.duration = duration
        model.sourceKey = sourceKey
        model.sourceLabel = sourceLabel
        if Date() >= suppressSeekUntil {
            anchor(position: position, playing: playing)
            model.position = position
        }
        let artKey = "\(sourceKey)|\(title)|\(artist)"
        if artKey != lastArtworkKey {
            lastArtworkKey = artKey
            if let artworkURL {
                loadRemoteArtwork(artworkURL, key: artKey)
            } else if let artworkFile, let image = NSImage(contentsOfFile: artworkFile) {
                model.artwork = image
                model.artworkID = artKey
            } else if model.artworkID != artKey {
                model.artwork = ArtworkFactory.monogram(title: title, artist: artist)
                model.artworkID = artKey
            }
        }
        if trackChanged || started {
            model.lyricsStore.load(title: title, artist: artist, album: album, duration: duration)
            if !model.userCollapsed { model.islandExpanded = true }
        }
        model.activities.rebuild()
    }

    private func applySpotifyNotification(_ note: Notification) {
        guard model.settings.data.mediaEnabled, !model.settings.data.demoMode else { return }
        guard model.settings.data.mediaSource != .music else { return }
        let info = note.userInfo ?? [:]
        let state = (info["Player State"] as? String ?? "").lowercased()
        let title = info["Name"] as? String ?? ""
        if title.isEmpty || state == "stopped" { return }
        let artist = info["Artist"] as? String ?? ""
        let album = info["Album"] as? String ?? ""
        let duration = (info["Duration"] as? NSNumber)?.doubleValue ?? 0
        let position = (info["Playback Position"] as? NSNumber)?.doubleValue ?? model.position
        publish(
            title: title,
            artist: artist,
            album: album,
            playing: state == "playing",
            position: position,
            duration: duration > 1000 ? duration / 1000 : duration,
            sourceKey: "spotify",
            sourceLabel: "Spotify",
            artworkURL: nil,
            artworkFile: nil
        )
    }

    private func anchor(position: TimeInterval, playing: Bool) {
        clock = PlaybackClock(anchorTime: position, anchorDate: Date(), playing: playing, duration: model.duration)
    }

    private func pushTransportFlags() {
        let mode = model.settings.data.repeatMode
        let shuffle = model.settings.data.shuffle
        switch model.sourceKey {
        case "spotify":
            let repeating = mode != .off ? "true" : "false"
            let shuffling = shuffle ? "true" : "false"
            runControl("tell application \"Spotify\" to set repeating to \(repeating)")
            runControl("tell application \"Spotify\" to set shuffling to \(shuffling)")
        case "music":
            let songRepeat: String
            switch mode {
            case .off: songRepeat = "off"
            case .all: songRepeat = "all"
            case .one: songRepeat = "one"
            }
            runControl("tell application \"Music\" to set song repeat to \(songRepeat)")
            runControl("tell application \"Music\" to set shuffle enabled to \(shuffle ? "true" : "false")")
        default:
            break
        }
    }

    private func runControl(_ source: String) {
        Task.detached { _ = ScriptBridge.run(source) }
    }

    private func loadRemoteArtwork(_ url: URL, key: String) {
        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data, let image = NSImage(data: data) else { return }
            Task { @MainActor in
                if self.lastArtworkKey == key {
                    self.model.artwork = image
                    self.model.artworkID = key
                }
            }
        }.resume()
    }
}

struct ScriptSnapshot {
    var state: String
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var position: TimeInterval
    var artwork: String
    var playing: Bool { state == "playing" }
}

enum ScriptBridge {
    static func spotify() async -> ScriptSnapshot? {
        let source = """
        if application "Spotify" is not running then return "stopped"
        tell application "Spotify"
          if player state is stopped then return "stopped"
          set art to ""
          try
            set art to artwork url of current track
          end try
          return (player state as string) & tab & name of current track & tab & artist of current track & tab & album of current track & tab & (duration of current track as string) & tab & (player position as string) & tab & art
        end tell
        """
        return await parse(source)
    }

    static func music() async -> ScriptSnapshot? {
        let source = """
        if application "Music" is not running then return "stopped"
        tell application "Music"
          if player state is stopped then return "stopped"
          set artPath to ""
          try
            set artPath to (POSIX path of (path to temporary items from user domain)) & "notchi-art.dat"
            set fileRef to open for access POSIX file artPath with write permission
            set eof fileRef to 0
            write (data of artwork 1 of current track) to fileRef
            close access fileRef
          on error
            try
              close access POSIX file artPath
            end try
            set artPath to ""
          end try
          return (player state as string) & tab & name of current track & tab & artist of current track & tab & album of current track & tab & (duration of current track as string) & tab & (player position as string) & tab & artPath
        end tell
        """
        return await parse(source)
    }

    static func run(_ source: String) -> (String, String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", source]
        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        do { try process.run() } catch { return ("", error.localizedDescription) }
        process.waitUntilExit()
        let output = String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let error = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return (output.trimmingCharacters(in: .whitespacesAndNewlines), error.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private static func parse(_ source: String) async -> ScriptSnapshot? {
        let result = await Task.detached { run(source) }.value
        let output = result.0
        if output.isEmpty || output == "stopped" { return nil }
        let parts = output.components(separatedBy: "\t")
        guard parts.count >= 6 else { return nil }
        return ScriptSnapshot(
            state: parts[0].lowercased(),
            title: parts[1],
            artist: parts[2],
            album: parts[3],
            duration: Double(parts[4]) ?? 0,
            position: Double(parts[5]) ?? 0,
            artwork: parts.count > 6 ? parts[6] : ""
        )
    }
}

struct WindowTrack {
    var title: String
    var artist: String
    var source: String
    var key: String
}

enum WindowMedia {
    static func frontmost() -> WindowTrack? {
        guard let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }
        for item in info {
            let layer = item[kCGWindowLayer as String] as? Int ?? 0
            if layer != 0 { continue }
            let owner = item[kCGWindowOwnerName as String] as? String ?? ""
            let title = (item[kCGWindowName as String] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if let track = interpret(owner: owner, title: title) { return track }
        }
        return nil
    }

    private static func interpret(owner: String, title: String) -> WindowTrack? {
        if title.isEmpty { return nil }
        let ownerLower = owner.lowercased()
        let titleLower = title.lowercased()
        if ownerLower.contains("tidal") || titleLower.contains("tidal") {
            let cleaned = title.replacingOccurrences(of: " - TIDAL", with: "").replacingOccurrences(of: "TIDAL", with: "").trimmingCharacters(in: .whitespaces)
            let split = splitArtist(cleaned.isEmpty ? title : cleaned)
            return WindowTrack(title: split.0, artist: split.1.isEmpty ? "TIDAL" : split.1, source: "TIDAL", key: "tidal")
        }
        if title.contains("YouTube Music") {
            let cleaned = title.replacingOccurrences(of: " - YouTube Music", with: "")
            let split = splitArtist(cleaned)
            return WindowTrack(title: split.0, artist: split.1, source: "YouTube Music", key: "browser")
        }
        if titleLower.contains("netflix") || ownerLower.contains("netflix") {
            return WindowTrack(title: title, artist: "Netflix", source: "Netflix", key: "browser")
        }
        if titleLower.contains("twitch") || ownerLower.contains("twitch") {
            return WindowTrack(title: title, artist: "Twitch", source: "Twitch", key: "browser")
        }
        if title.contains("YouTube") {
            let cleaned = title.replacingOccurrences(of: " - YouTube", with: "")
            let split = splitArtist(cleaned)
            return WindowTrack(title: split.0, artist: split.1.isEmpty ? "YouTube" : split.1, source: "YouTube", key: "browser")
        }
        return nil
    }

    private static func splitArtist(_ text: String) -> (String, String) {
        if let range = text.range(of: " • ") {
            return (String(text[..<range.lowerBound]), String(text[range.upperBound...]))
        }
        if let range = text.range(of: " - ", options: .backwards) {
            return (String(text[..<range.lowerBound]), String(text[range.upperBound...]))
        }
        return (text, "")
    }
}

enum MediaKeys {
    enum Code: Int32 { case play = 16, next = 17, previous = 18 }
    static func tap(_ code: Code) {
        func post(_ down: Bool) {
            let data1 = Int((code.rawValue << 16) | ((down ? 0xA : 0xB) << 8))
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xA00 : 0xB00)
            guard let event = NSEvent.otherEvent(
                with: .systemDefined,
                location: .zero,
                modifierFlags: flags,
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: 0,
                context: nil,
                subtype: 8,
                data1: data1,
                data2: -1
            ) else { return }
            event.cgEvent?.post(tap: .cghidEventTap)
        }
        post(true)
        post(false)
    }
}

enum ArtworkFactory {
    static func demo() -> NSImage {
        monogram(title: "North Window", artist: "Lantern", colors: [
            NSColor(calibratedRed: 0.18, green: 0.42, blue: 0.34, alpha: 1),
            NSColor(calibratedRed: 0.93, green: 0.78, blue: 0.32, alpha: 1)
        ])
    }

    static func monogram(title: String, artist: String) -> NSImage {
        let hue = CGFloat(abs(title.hashValue % 1000)) / 1000
        return monogram(title: title, artist: artist, colors: [
            NSColor(calibratedHue: hue, saturation: 0.45, brightness: 0.28, alpha: 1),
            NSColor(calibratedHue: hue, saturation: 0.35, brightness: 0.72, alpha: 1)
        ])
    }

    private static func monogram(title: String, artist: String, colors: [NSColor]) -> NSImage {
        let size = NSSize(width: 600, height: 600)
        let image = NSImage(size: size)
        image.lockFocus()
        if let gradient = NSGradient(colors: colors) {
            gradient.draw(in: NSRect(origin: .zero, size: size), angle: 35)
        }
        let letter = String(title.first ?? "C").uppercased()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 220, weight: .semibold),
            .foregroundColor: NSColor.white.withAlphaComponent(0.92)
        ]
        let text = NSAttributedString(string: letter, attributes: attrs)
        let bounds = text.size()
        text.draw(at: NSPoint(x: (size.width - bounds.width) / 2, y: (size.height - bounds.height) / 2))
        image.unlockFocus()
        return image
    }
}

enum Haptics {
    static func play(_ strength: HapticStrength) {
        let performer = NSHapticFeedbackManager.defaultPerformer
        switch strength {
        case .light:
            performer.perform(.alignment, performanceTime: .default)
        case .hard:
            performer.perform(.levelChange, performanceTime: .default)
            performer.perform(.alignment, performanceTime: .now)
        }
    }
}
