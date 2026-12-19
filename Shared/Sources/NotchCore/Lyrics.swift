import Foundation

public struct LyricWord: Equatable, Sendable {
    public var text: String
    public var start: TimeInterval
    public var end: TimeInterval
    public var interpolated: Bool

    public init(text: String, start: TimeInterval, end: TimeInterval, interpolated: Bool) {
        self.text = text
        self.start = start
        self.end = end
        self.interpolated = interpolated
    }
}

public struct LyricLine: Equatable, Sendable, Identifiable {
    public var id: Int { Int((start * 1000).rounded()) ^ text.hashValue }
    public var text: String
    public var start: TimeInterval
    public var end: TimeInterval
    public var words: [LyricWord]

    public init(text: String, start: TimeInterval, end: TimeInterval, words: [LyricWord] = []) {
        self.text = text
        self.start = start
        self.end = end
        self.words = words
    }

    public func wordIndex(at time: TimeInterval) -> Int? {
        words.lastIndex { $0.start <= time + 0.03 }
    }
}

public enum LRCParser {
    public static func parse(_ raw: String, trackDuration: TimeInterval? = nil) -> [LyricLine] {
        var text = raw
        if text.hasPrefix("\u{feff}") {
            text.removeFirst()
        }
        var collected: [LyricLine] = []
        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            let (stamps, body) = leadingStamps(in: line)
            if stamps.isEmpty { continue }
            let words = words(in: body, fallbackStart: stamps[0])
            let visible = words.isEmpty ? body.trimmingCharacters(in: .whitespaces) : words.map(\.text).joined(separator: " ")
            let cleaned = visible.trimmingCharacters(in: .whitespaces)
            if cleaned.isEmpty { continue }
            for stamp in stamps {
                collected.append(LyricLine(text: cleaned, start: stamp, end: stamp, words: words))
            }
        }
        collected.sort { $0.start < $1.start }
        let duration = trackDuration ?? collected.last.map { $0.start + 4 } ?? 0
        for index in collected.indices {
            let next = index + 1 < collected.count ? collected[index + 1].start : max(duration, collected[index].start + 4)
            collected[index].end = max(next, collected[index].start + 0.05)
            if !collected[index].words.isEmpty {
                var words = collected[index].words
                for wordIndex in words.indices {
                    let following = wordIndex + 1 < words.count ? words[wordIndex + 1].start : collected[index].end
                    words[wordIndex].end = max(following, words[wordIndex].start + 0.02)
                }
                collected[index].words = words
            }
        }
        return collected
    }

    /// Syllable Timing off returns line text only. On, word timestamps from the
    /// lyrics file are kept, and lines that only have a line time are split
    /// evenly across the line. Those even splits are marked interpolated.
    public static func linesForDisplay(_ lines: [LyricLine], syllableTiming: Bool) -> [LyricLine] {
        guard syllableTiming else {
            return lines.map { line in
                var copy = line
                copy.words = []
                return copy
            }
        }
        return lines.map { line in
            line.words.isEmpty ? interpolate(line) : line
        }
    }

    public static func lineIndex(at time: TimeInterval, in lines: [LyricLine]) -> Int? {
        guard !lines.isEmpty else { return nil }
        if time < lines[0].start { return nil }
        var low = 0
        var high = lines.count - 1
        while low < high {
            let mid = (low + high + 1) / 2
            if lines[mid].start <= time + 0.02 {
                low = mid
            } else {
                high = mid - 1
            }
        }
        return low
    }

    private static func interpolate(_ line: LyricLine) -> LyricLine {
        let parts = line.text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !parts.isEmpty else { return line }
        let span = max(0.05, line.end - line.start)
        let slice = span / Double(parts.count)
        let words = parts.enumerated().map { index, word in
            let start = line.start + slice * Double(index)
            return LyricWord(text: word, start: start, end: start + slice, interpolated: true)
        }
        var copy = line
        copy.words = words
        return copy
    }

    private static func leadingStamps(in line: String) -> ([TimeInterval], String) {
        var rest = Substring(line)
        var stamps: [TimeInterval] = []
        while rest.first == "[" {
            guard let close = rest.firstIndex(of: "]") else { break }
            let inside = rest[rest.index(after: rest.startIndex)..<close]
            guard let stamp = parseClock(inside) else { break }
            stamps.append(stamp)
            rest = rest[rest.index(after: close)...]
        }
        return (stamps, String(rest).trimmingCharacters(in: .whitespaces))
    }

    private static func words(in body: String, fallbackStart: TimeInterval) -> [LyricWord] {
        guard body.contains("<") else { return [] }
        var words: [LyricWord] = []
        var cursor = body.startIndex
        var pendingTime: TimeInterval?
        var pendingText = ""
        func flush() {
            let text = pendingText.trimmingCharacters(in: .whitespaces)
            if let start = pendingTime, !text.isEmpty {
                words.append(LyricWord(text: text, start: start, end: start, interpolated: false))
            }
            pendingText = ""
        }
        while cursor < body.endIndex {
            if body[cursor] == "<", let close = body[cursor...].firstIndex(of: ">"), close > cursor {
                let inside = body[body.index(after: cursor)..<close]
                if let stamp = parseClock(inside) {
                    flush()
                    pendingTime = stamp
                    cursor = body.index(after: close)
                    continue
                }
            }
            pendingText.append(body[cursor])
            cursor = body.index(after: cursor)
        }
        flush()
        if words.isEmpty, !body.trimmingCharacters(in: .whitespaces).isEmpty {
            return []
        }
        if words.first?.start == nil {
            return words
        }
        _ = fallbackStart
        return words
    }

    static func parseClock(_ raw: Substring) -> TimeInterval? {
        let pieces = raw.split(separator: ":")
        guard pieces.count == 2 || pieces.count == 3 else { return nil }
        let numbers = pieces.map { Double($0) }
        guard numbers.allSatisfy({ $0 != nil }) else { return nil }
        let values = numbers.map { $0! }
        if values.contains(where: { $0 < 0 }) { return nil }
        if values.count == 2 {
            return values[0] * 60 + values[1]
        }
        return values[0] * 3600 + values[1] * 60 + values[2]
    }
}

public struct PlaybackClock: Equatable, Sendable {
    public var anchorTime: TimeInterval
    public var anchorDate: Date
    public var playing: Bool
    public var duration: TimeInterval

    public init(anchorTime: TimeInterval, anchorDate: Date, playing: Bool, duration: TimeInterval) {
        self.anchorTime = anchorTime
        self.anchorDate = anchorDate
        self.playing = playing
        self.duration = duration
    }

    public func position(at date: Date) -> TimeInterval {
        let elapsed = playing ? date.timeIntervalSince(anchorDate) : 0
        let raw = anchorTime + max(0, elapsed)
        if duration > 0.2 {
            return min(max(0, raw), duration)
        }
        return max(0, raw)
    }
}
