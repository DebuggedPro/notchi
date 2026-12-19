import Foundation

public enum PortalKind {
    public static let hello = "hello"
    public static let pairRequest = "pairRequest"
    public static let pairDecision = "pairDecision"
    public static let clipboard = "clipboard"
    public static let fileOffer = "fileOffer"
    public static let fileChunk = "fileChunk"
    public static let fileComplete = "fileComplete"
    public static let progress = "progress"
    public static let cancel = "cancel"
    public static let ping = "ping"
    public static let pong = "pong"
}

public struct PortalHeader: Codable, Equatable, Sendable {
    public var kind: String
    public var fields: [String: String]
    public var payloadLength: Int

    public init(kind: String, fields: [String: String] = [:], payloadLength: Int = 0) {
        self.kind = kind
        self.fields = fields
        self.payloadLength = payloadLength
    }

    public func field(_ key: String) -> String? {
        let value = fields[key]
        if let value, !value.isEmpty { return value }
        return nil
    }

    public func int64(_ key: String) -> Int64? {
        fields[key].flatMap(Int64.init)
    }
}

public enum PortalCodec {
    public static let magic = Data("NP01".utf8)
    public static let maxHeader = 65_536
    public static let maxPayload = 8_388_608

    public enum Failure: Error, Equatable {
        case badMagic
        case headerTooLarge
        case payloadTooLarge
        case badJSON
    }

    public static func encode(header: PortalHeader, payload: Data = Data()) throws -> Data {
        var stamped = header
        stamped.payloadLength = payload.count
        if payload.count > maxPayload { throw Failure.payloadTooLarge }
        let json = try JSONEncoder().encode(stamped)
        if json.count > maxHeader { throw Failure.headerTooLarge }
        var out = Data()
        out.reserveCapacity(8 + json.count + payload.count)
        out.append(magic)
        out.append(contentsOf: be32(UInt32(json.count)))
        out.append(json)
        out.append(payload)
        return out
    }

    /// Pulls every complete frame out of `buffer`. Incomplete bytes stay put.
    public static func drain(_ buffer: inout Data) throws -> [(PortalHeader, Data)] {
        var frames: [(PortalHeader, Data)] = []
        while true {
            guard let next = try takeOne(&buffer) else { break }
            frames.append(next)
        }
        return frames
    }

    private static func takeOne(_ buffer: inout Data) throws -> (PortalHeader, Data)? {
        guard buffer.count >= 8 else { return nil }
        if buffer.prefix(4) != magic { throw Failure.badMagic }
        let headerCount = Int(readBE32(buffer, 4))
        if headerCount < 2 || headerCount > maxHeader { throw Failure.headerTooLarge }
        if buffer.count < 8 + headerCount { return nil }
        let start = buffer.startIndex
        let headerData = buffer.subdata(in: (start + 8)..<(start + 8 + headerCount))
        let header: PortalHeader
        do {
            header = try JSONDecoder().decode(PortalHeader.self, from: headerData)
        } catch {
            throw Failure.badJSON
        }
        if header.payloadLength < 0 || header.payloadLength > maxPayload {
            throw Failure.payloadTooLarge
        }
        let total = 8 + headerCount + header.payloadLength
        if buffer.count < total { return nil }
        let payloadStart = start + 8 + headerCount
        let payload = buffer.subdata(in: payloadStart..<(start + total))
        buffer.removeFirst(total)
        return (header, payload)
    }

    private static func be32(_ value: UInt32) -> [UInt8] {
        [
            UInt8((value >> 24) & 0xff),
            UInt8((value >> 16) & 0xff),
            UInt8((value >> 8) & 0xff),
            UInt8(value & 0xff)
        ]
    }

    private static func readBE32(_ data: Data, _ offset: Int) -> UInt32 {
        let start = data.index(data.startIndex, offsetBy: offset)
        let b0 = UInt32(data[start])
        let b1 = UInt32(data[data.index(start, offsetBy: 1)])
        let b2 = UInt32(data[data.index(start, offsetBy: 2)])
        let b3 = UInt32(data[data.index(start, offsetBy: 3)])
        return (b0 << 24) | (b1 << 16) | (b2 << 8) | b3
    }
}

public enum PairingCode {
    public struct Parsed: Equatable, Sendable {
        public var deviceID: String
        public var name: String
        public var secret: String

        public init(deviceID: String, name: String, secret: String) {
            self.deviceID = deviceID
            self.name = name
            self.secret = secret
        }
    }

    public static func make(deviceID: String, name: String, secret: String) -> String {
        var components = URLComponents()
        components.scheme = "notchi"
        components.host = "pair"
        components.queryItems = [
            URLQueryItem(name: "id", value: deviceID),
            URLQueryItem(name: "name", value: name),
            URLQueryItem(name: "secret", value: secret)
        ]
        return components.string ?? "notchi://pair?id=\(deviceID)"
    }

    public static func parse(_ raw: String) -> Parsed? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: trimmed),
              components.scheme == "notchi",
              components.host == "pair" else { return nil }
        let items = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        guard let id = items["id"], !id.isEmpty, let secret = items["secret"], !secret.isEmpty else { return nil }
        return Parsed(deviceID: id, name: items["name"] ?? "Mac", secret: secret)
    }
}

public enum SpringSolver {
    public struct Spring1D: Equatable, Sendable {
        public var value: Double
        public var velocity: Double
        public var target: Double
        public var stiffness: Double
        public var damping: Double

        public init(value: Double, target: Double? = nil, stiffness: Double = 220, damping: Double = 26) {
            self.value = value
            self.velocity = 0
            self.target = target ?? value
            self.stiffness = stiffness
            self.damping = damping
        }

        public mutating func step(dt raw: Double) {
            let dt = min(0.05, max(0.0001, raw))
            let acceleration = (-stiffness * (value - target)) - (damping * velocity)
            velocity += acceleration * dt
            value += velocity * dt
        }

        public var settled: Bool {
            abs(value - target) < 0.25 && abs(velocity) < 3
        }
    }
}

public enum SafeFileName {
    /// Keeps only the last path piece and rejects `.` and `..`.
    /// `URL.lastPathComponent` is not used: `..` would resolve against the working directory.
    public static func sanitize(_ name: String) -> String {
        let pieces = name.split { $0 == "/" || $0 == "\\" }.map(String.init)
        let base = pieces.last?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if base.isEmpty || base == "." || base == ".." { return "Transfer" }
        let cleaned = base.map { character -> Character in
            if character == "/" || character == ":" || character == "\\" { return "-" }
            return character
        }
        let text = String(cleaned).trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty || text == "." || text == ".." { return "Transfer" }
        return text
    }
}
