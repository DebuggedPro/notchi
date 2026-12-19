#if canImport(NotchCore)
import NotchCore
#endif
import CryptoKit
import Foundation
import Network

/// Local-network Portal session. Both the Mac and the iPhone listen and browse
/// the Bonjour type `_notchi._tcp` with peer-to-peer included, so a link
/// can come up over Wi-Fi, AWDL, or a cable interface without a relay server.
public final class PortalNode: @unchecked Sendable {
    public struct Peer: Identifiable, Equatable, Sendable {
        public var id: String
        public var name: String
        public var role: String
        public var endpoint: NWEndpoint

        public static func == (lhs: Peer, rhs: Peer) -> Bool {
            lhs.id == rhs.id && lhs.name == rhs.name && lhs.role == rhs.role
        }
    }

    public struct IncomingFile: Sendable {
        public var id: String
        public var name: String
        public var mime: String
        public var kind: String
        public var effect: String
        public var bytes: Int64
        public var url: URL
        public var sha256: String
        public var isDuplicate: Bool = false
    }

    public let deviceID: String
    public let displayName: String
    public let role: String
    public let secret: String
    public var incomingDirectory: URL

    public var onFrame: ((PortalHeader, Data) -> Void)?
    public var onPeers: (([Peer]) -> Void)?
    public var onConnectionChanged: ((Bool) -> Void)?
    public var onFileComplete: ((IncomingFile) -> Void)?
    public var onProgress: ((String, Double, Bool) -> Void)?
    public var onLog: ((String) -> Void)?
    /// Called on the node queue before a file is written. Return false to ignore unapproved peers.
    public var acceptsTransfers: @Sendable () -> Bool = { false }

    private let queue = DispatchQueue(label: "portal.node")
    private var listener: NWListener?
    private var browser: NWBrowser?
    private var connection: NWConnection?
    private var buffer = Data()
    private var peers: [Peer] = []
    private var outgoingQueue: [OutgoingJob] = []
    private var currentOutgoing: OutgoingTransfer?
    private var incoming: [String: IncomingTransfer] = [:]
    private var knownHashes: [String: URL] = [:]
    private var scannedExistingHashes = false
    private var lastPong = Date()
    private var pingTimer: DispatchSourceTimer?
    private var started = false

    public init(deviceID: String, displayName: String, role: String, secret: String, incomingDirectory: URL) {
        self.deviceID = deviceID
        self.displayName = displayName
        self.role = role
        self.secret = secret
        self.incomingDirectory = incomingDirectory
    }

    public func start() {
        queue.async {
            guard !self.started else { return }
            self.started = true
            self.startListener()
            self.startBrowser()
            self.startPing()
        }
    }

    public func stop() {
        queue.async {
            self.started = false
            self.pingTimer?.cancel()
            self.pingTimer = nil
            self.connection?.cancel()
            self.connection = nil
            self.listener?.cancel()
            self.listener = nil
            self.browser?.cancel()
            self.browser = nil
            self.buffer.removeAll()
            self.currentOutgoing = nil
            self.outgoingQueue.removeAll()
            self.incoming.removeAll()
            self.emitConnection(false)
        }
    }

    public func connect(to peer: Peer) {
        queue.async { self.adopt(NWConnection(to: peer.endpoint, using: self.parameters), peerID: peer.id) }
    }

    public func disconnect() {
        queue.async {
            self.connection?.cancel()
            self.connection = nil
            self.buffer.removeAll()
            self.emitConnection(false)
        }
    }

    public func send(kind: String, fields: [String: String] = [:], payload: Data = Data()) {
        queue.async {
            self.sendNow(PortalHeader(kind: kind, fields: fields), payload: payload)
        }
    }

    public func sendFile(at url: URL, name: String, mime: String, kind: String, effect: String) {
        queue.async {
            let job = OutgoingJob(url: url, name: SafeFileName.sanitize(name), mime: mime, kind: kind, effect: effect)
            self.outgoingQueue.append(job)
            self.pumpOutgoing()
        }
    }

    public func sendClipboard(text: String?, image: Data?, mime: String) {
        var fields: [String: String] = ["mime": mime, "origin": deviceID]
        if let text { fields["text"] = text }
        send(kind: PortalKind.clipboard, fields: fields, payload: image ?? Data())
    }

    public var isConnected: Bool {
        connection?.state == .ready
    }

    private var parameters: NWParameters {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        tcp.enableKeepalive = true
        let params = NWParameters(tls: nil, tcp: tcp)
        params.includePeerToPeer = true
        params.allowLocalEndpointReuse = true
        return params
    }

    private func startListener() {
        do {
            let listener = try NWListener(using: parameters)
            var txt = NWTXTRecord()
            txt["id"] = deviceID
            txt["role"] = role
            let safeName = String(displayName.prefix(60))
            listener.service = NWListener.Service(name: safeName, type: "_notchi._tcp", domain: nil, txtRecord: txt)
            listener.newConnectionHandler = { [weak self] connection in
                self?.queue.async { self?.adopt(connection, peerID: nil) }
            }
            listener.stateUpdateHandler = { [weak self] state in
                self?.log("listener \(String(describing: state))")
            }
            listener.start(queue: queue)
            self.listener = listener
        } catch {
            log("listener failed: \(error.localizedDescription)")
        }
    }

    private func startBrowser() {
        let browser = NWBrowser(for: .bonjourWithTXTRecord(type: "_notchi._tcp", domain: nil), using: parameters)
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            self?.queue.async { self?.apply(results: results) }
        }
        browser.stateUpdateHandler = { [weak self] state in
            self?.log("browser \(String(describing: state))")
        }
        browser.start(queue: queue)
        self.browser = browser
    }

    private func apply(results: Set<NWBrowser.Result>) {
        var next: [Peer] = []
        for result in results {
            guard case let .service(name, _, _, _) = result.endpoint else { continue }
            var id = name
            var role = ""
            if case let .bonjour(txt) = result.metadata {
                if let found = txt["id"], !found.isEmpty { id = found }
                role = txt["role"] ?? ""
            }
            if id == deviceID { continue }
            next.append(Peer(id: id, name: name, role: role, endpoint: result.endpoint))
        }
        next.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        peers = next
        let snapshot = next
        DispatchQueue.main.async { [weak self] in self?.onPeers?(snapshot) }
    }

    /// Connections we dialled ourselves, so a simultaneous dial from the other
    /// side can be resolved the same way on both ends.
    private var outgoingConnections: Set<ObjectIdentifier> = []

    private func adopt(_ connection: NWConnection, peerID: String?) {
        let inbound = peerID == nil
        if let current = self.connection, current.state == .ready || current.state == .preparing {
            let currentIsOutgoing = outgoingConnections.contains(ObjectIdentifier(current))
            // Both sides dialled at once. Keep exactly one link: the one dialled by
            // the iPhone. The Mac gives up its own dial and accepts the iPhone's;
            // the iPhone keeps its own dial and ignores the Mac's.
            if inbound, currentIsOutgoing, role == "mac", current.state != .ready {
                outgoingConnections.remove(ObjectIdentifier(current))
                current.cancel()
            } else {
                connection.cancel()
                return
            }
        }
        if !inbound { outgoingConnections.insert(ObjectIdentifier(connection)) }
        self.connection?.cancel()
        buffer.removeAll()
        self.connection = connection
        connection.stateUpdateHandler = { [weak self] state in
            self?.queue.async {
                guard let self else { return }
                switch state {
                case .ready:
                    self.lastPong = Date()
                    self.log("connected \(peerID ?? "peer")")
                    self.emitConnection(true)
                    self.sendNow(PortalHeader(kind: PortalKind.hello, fields: [
                        "id": self.deviceID,
                        "name": self.displayName,
                        "role": self.role
                    ]))
                case .failed, .cancelled:
                    self.outgoingConnections.remove(ObjectIdentifier(connection))
                    if self.connection === connection {
                        self.connection = nil
                        self.emitConnection(false)
                    }
                default:
                    break
                }
            }
        }
        connection.start(queue: queue)
        receive(on: connection)
    }

    private func receive(on connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 256 * 1024) { [weak self] data, _, isComplete, error in
            self?.queue.async {
                guard let self else { return }
                if let data, !data.isEmpty {
                    self.buffer.append(data)
                    do {
                        let frames = try PortalCodec.drain(&self.buffer)
                        for frame in frames {
                            self.handle(frame.0, payload: frame.1)
                        }
                    } catch {
                        self.log("frame error \(error)")
                        connection.cancel()
                        return
                    }
                }
                if error != nil || isComplete {
                    if self.connection === connection {
                        connection.cancel()
                        self.connection = nil
                        self.emitConnection(false)
                    }
                    return
                }
                self.receive(on: connection)
            }
        }
    }

    private func handle(_ header: PortalHeader, payload: Data) {
        lastPong = Date()
        switch header.kind {
        case PortalKind.ping:
            sendNow(PortalHeader(kind: PortalKind.pong))
        case PortalKind.pong:
            break
        case PortalKind.fileOffer:
            beginIncoming(header)
        case PortalKind.fileChunk:
            writeChunk(header, payload: payload)
        case PortalKind.fileComplete:
            finishIncoming(header)
        case PortalKind.cancel:
            if let id = header.field("id") { cancelIncoming(id) }
        default:
            break
        }
        if header.kind != PortalKind.fileChunk {
            let copy = header
            let body = header.kind == PortalKind.clipboard ? payload : Data()
            DispatchQueue.main.async { [weak self] in self?.onFrame?(copy, body) }
        }
    }

    private func beginIncoming(_ header: PortalHeader) {
        guard acceptsTransfers() else { return }
        guard let id = header.field("id") else { return }
        let name = SafeFileName.sanitize(header.field("name") ?? "Transfer")
        let url = uniqueURL(for: name)
        FileManager.default.createFile(atPath: url.path, contents: nil)
        guard let handle = try? FileHandle(forWritingTo: url) else { return }
        incoming[id] = IncomingTransfer(
            id: id,
            name: name,
            mime: header.field("mime") ?? "application/octet-stream",
            kind: header.field("kind") ?? "file",
            effect: header.field("effect") ?? "glass",
            expected: header.int64("bytes") ?? -1,
            url: url,
            handle: handle,
            hasher: SHA256(),
            received: 0
        )
    }

    private func writeChunk(_ header: PortalHeader, payload: Data) {
        guard let id = header.field("id"), var transfer = incoming[id] else { return }
        let offset = transfer.received
        if let stated = header.int64("offset"), stated != offset {
            try? transfer.handle.seek(toOffset: UInt64(max(0, stated)))
        }
        try? transfer.handle.write(contentsOf: payload)
        transfer.hasher.update(data: payload)
        transfer.received += Int64(payload.count)
        incoming[id] = transfer
        let fraction: Double
        if transfer.expected > 0 {
            fraction = min(1, Double(transfer.received) / Double(transfer.expected))
        } else {
            fraction = 0
        }
        DispatchQueue.main.async { [weak self] in self?.onProgress?(id, fraction, false) }
    }

    private func finishIncoming(_ header: PortalHeader) {
        guard let id = header.field("id"), let transfer = incoming.removeValue(forKey: id) else { return }
        try? transfer.handle.close()
        let digest = transfer.hasher.finalize().map { String(format: "%02x", $0) }.joined()
        if let claimed = header.field("sha256"), claimed != digest {
            try? FileManager.default.removeItem(at: transfer.url)
            log("checksum mismatch for \(transfer.name)")
            return
        }
        if transfer.expected >= 0, transfer.received != transfer.expected {
            try? FileManager.default.removeItem(at: transfer.url)
            log("short file \(transfer.name)")
            return
        }
        ensureExistingHashesIndexed(excluding: transfer.url)
        let finalURL: URL
        let isDuplicate: Bool
        if let existing = knownHashes[digest], FileManager.default.fileExists(atPath: existing.path) {
            try? FileManager.default.removeItem(at: transfer.url)
            finalURL = existing
            isDuplicate = true
            log("skipped duplicate \(transfer.name) (matches \(existing.lastPathComponent))")
        } else {
            knownHashes[digest] = transfer.url
            finalURL = transfer.url
            isDuplicate = false
        }
        let file = IncomingFile(
            id: id,
            name: finalURL.lastPathComponent,
            mime: transfer.mime,
            kind: transfer.kind,
            effect: transfer.effect,
            bytes: transfer.received,
            url: finalURL,
            sha256: digest,
            isDuplicate: isDuplicate
        )
        DispatchQueue.main.async { [weak self] in
            self?.onProgress?(id, 1, true)
            self?.onFileComplete?(file)
        }
    }

    private func cancelIncoming(_ id: String) {
        if let transfer = incoming.removeValue(forKey: id) {
            try? transfer.handle.close()
            try? FileManager.default.removeItem(at: transfer.url)
        }
    }

    private func pumpOutgoing() {
        if currentOutgoing != nil { return }
        guard !outgoingQueue.isEmpty else { return }
        let job = outgoingQueue.removeFirst()
        guard FileManager.default.fileExists(atPath: job.url.path),
              let handle = try? FileHandle(forReadingFrom: job.url) else {
            pumpOutgoing()
            return
        }
        let size = (try? FileManager.default.attributesOfItem(atPath: job.url.path)[.size] as? NSNumber)?.int64Value ?? -1
        let id = UUID().uuidString
        let transfer = OutgoingTransfer(id: id, job: job, handle: handle, total: size, sent: 0, hasher: SHA256())
        currentOutgoing = transfer
        sendNow(PortalHeader(kind: PortalKind.fileOffer, fields: [
            "id": id,
            "name": job.name,
            "mime": job.mime,
            "kind": job.kind,
            "effect": job.effect,
            "bytes": String(size)
        ]))
        sendNextChunk()
    }

    private func sendNextChunk() {
        guard var transfer = currentOutgoing else { return }
        let chunkSize = 128 * 1024
        let data = transfer.handle.readData(ofLength: chunkSize)
        if data.isEmpty {
            try? transfer.handle.close()
            let digest = transfer.hasher.finalize().map { String(format: "%02x", $0) }.joined()
            sendNow(PortalHeader(kind: PortalKind.fileComplete, fields: [
                "id": transfer.id,
                "sha256": digest,
                "bytes": String(transfer.sent)
            ]))
            let id = transfer.id
            currentOutgoing = nil
            DispatchQueue.main.async { [weak self] in self?.onProgress?(id, 1, true) }
            pumpOutgoing()
            return
        }
        transfer.hasher.update(data: data)
        let offset = transfer.sent
        transfer.sent += Int64(data.count)
        currentOutgoing = transfer
        let header = PortalHeader(kind: PortalKind.fileChunk, fields: [
            "id": transfer.id,
            "offset": String(offset)
        ])
        guard let connection, connection.state == .ready,
              let packet = try? PortalCodec.encode(header: header, payload: data) else { return }
        let fraction = transfer.total > 0 ? min(1, Double(transfer.sent) / Double(transfer.total)) : 0
        let id = transfer.id
        DispatchQueue.main.async { [weak self] in self?.onProgress?(id, fraction, false) }
        connection.send(content: packet, completion: .contentProcessed { [weak self] error in
            self?.queue.async {
                if error != nil { return }
                self?.sendNextChunk()
            }
        })
    }

    private func sendNow(_ header: PortalHeader, payload: Data = Data()) {
        guard let connection, connection.state == .ready else { return }
        guard let packet = try? PortalCodec.encode(header: header, payload: payload) else { return }
        connection.send(content: packet, completion: .contentProcessed { [weak self] error in
            if let error { self?.log("send \(error.localizedDescription)") }
        })
    }

    private func startPing() {
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 15, repeating: 15)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            self.sendNow(PortalHeader(kind: PortalKind.ping))
            if let connection = self.connection, Date().timeIntervalSince(self.lastPong) > 45 {
                connection.cancel()
            }
        }
        timer.resume()
        pingTimer = timer
    }

    private func ensureExistingHashesIndexed(excluding ignoreURL: URL) {
        guard !scannedExistingHashes else { return }
        scannedExistingHashes = true
        let folder = incomingDirectory
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return }
        for url in urls {
            if url.standardizedFileURL == ignoreURL.standardizedFileURL { continue }
            guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                  values.isRegularFile == true,
                  let size = values.fileSize, size > 0, size < 250_000_000 else { continue }
            if let digest = Self.sha256File(url), knownHashes[digest] == nil {
                knownHashes[digest] = url
            }
        }
    }

    private static func sha256File(_ url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let chunk = (try? handle.read(upToCount: 262_144)) ?? Data()
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private func uniqueURL(for name: String) -> URL {
        let folder = incomingDirectory
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var candidate = folder.appendingPathComponent(name)
        if !FileManager.default.fileExists(atPath: candidate.path) { return candidate }
        let stem = candidate.deletingPathExtension().lastPathComponent
        let ext = candidate.pathExtension
        for index in 2..<500 {
            let renamed = ext.isEmpty ? "\(stem) \(index)" : "\(stem) \(index).\(ext)"
            candidate = folder.appendingPathComponent(renamed)
            if !FileManager.default.fileExists(atPath: candidate.path) { return candidate }
        }
        return folder.appendingPathComponent(UUID().uuidString)
    }

    private func emitConnection(_ connected: Bool) {
        DispatchQueue.main.async { [weak self] in self?.onConnectionChanged?(connected) }
    }

    private func log(_ message: String) {
        DispatchQueue.main.async { [weak self] in self?.onLog?(message) }
    }
}

private struct OutgoingJob {
    var url: URL
    var name: String
    var mime: String
    var kind: String
    var effect: String
}

private struct OutgoingTransfer {
    var id: String
    var job: OutgoingJob
    var handle: FileHandle
    var total: Int64
    var sent: Int64
    var hasher: SHA256
}

private struct IncomingTransfer {
    var id: String
    var name: String
    var mime: String
    var kind: String
    var effect: String
    var expected: Int64
    var url: URL
    var handle: FileHandle
    var hasher: SHA256
    var received: Int64
}
