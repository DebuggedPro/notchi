import Foundation
import NotchCore

@MainActor
final class LyricsStore {
    unowned let model: AppModel
    private var requestID = 0
    private var cache: [String: [LyricLine]] = [:]

    init(model: AppModel) {
        self.model = model
    }

    func load(title: String, artist: String, album: String, duration: TimeInterval) {
        let key = "\(artist)|\(title)|\(Int(duration))"
        if let cached = cache[key] {
            model.lyrics = cached
            return
        }
        requestID += 1
        let token = requestID
        model.lyrics = []
        model.lyricStatus = "Looking up lyrics"
        Task {
            let lines = await Self.fetch(title: title, artist: artist, album: album, duration: duration)
            guard token == self.requestID else { return }
            self.cache[key] = lines
            if self.model.title == title {
                self.model.lyrics = lines
                self.model.lyricStatus = lines.isEmpty ? "No synced lyrics" : "Lyrics"
            }
        }
    }

    private static func fetch(title: String, artist: String, album: String, duration: TimeInterval) async -> [LyricLine] {
        var components = URLComponents(string: "https://lrclib.net/api/get")
        components?.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
            URLQueryItem(name: "album_name", value: album),
            URLQueryItem(name: "duration", value: String(Int(duration.rounded())))
        ]
        guard let url = components?.url else { return [] }
        var request = URLRequest(url: url)
        request.setValue("Notchi/1.0", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 8
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode == 404 {
                return await search(title: title, artist: artist, duration: duration)
            }
            return lines(from: data, duration: duration)
        } catch {
            return []
        }
    }

    private static func search(title: String, artist: String, duration: TimeInterval) async -> [LyricLine] {
        var components = URLComponents(string: "https://lrclib.net/api/search")
        components?.queryItems = [URLQueryItem(name: "q", value: "\(artist) \(title)")]
        guard let url = components?.url else { return [] }
        var request = URLRequest(url: url)
        request.setValue("Notchi/1.0", forHTTPHeaderField: "User-Agent")
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
            let match = rows.first { row in
                let synced = row["syncedLyrics"] as? String ?? ""
                return !synced.isEmpty
            }
            if let synced = match?["syncedLyrics"] as? String {
                return LRCParser.parse(synced, trackDuration: duration)
            }
        } catch {}
        return []
    }

    private static func lines(from data: Data, duration: TimeInterval) -> [LyricLine] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [] }
        if let synced = json["syncedLyrics"] as? String, !synced.isEmpty {
            return LRCParser.parse(synced, trackDuration: duration)
        }
        if let plain = json["plainLyrics"] as? String, !plain.isEmpty {
            let rows = plain.split(separator: "\n").enumerated().map { index, line in
                LyricLine(text: String(line), start: TimeInterval(index) * 4, end: TimeInterval(index + 1) * 4)
            }
            return rows
        }
        return []
    }
}
