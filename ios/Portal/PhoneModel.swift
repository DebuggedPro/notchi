import os
import Foundation
import Network
import NotchCore
import Photos
import PortalLink
import UIKit

/// Local-network companion. The phone and the Mac find each other with Bonjour
/// (`_notchi._tcp`) and Network.framework peer-to-peer. There is no relay.
@MainActor
final class PhoneModel: ObservableObject {
    struct PortalItem: Identifiable {
        var id = UUID()
        var name: String
        var url: URL
        var preview: UIImage?
        var kind: String
        var selected = false
    }

    struct Flight {
        var name: String
        var effect: String
        var image: UIImage?
        var incoming: Bool
    }

    @Published var items: [PortalItem] = []
    @Published var status = "Scan the code on your Mac"
    @Published var connected = false
    @Published var approved = false
    @Published var macName = ""
    @Published var progress: Double?
    @Published var outgoing = true
    @Published var fileLabel = ""
    @Published var effect = "glass"
    @Published var log = ""
    @Published var showPairing = true
    @Published var flight: Flight?
    @Published var banner = ""

    private struct Saved: Codable {
        var deviceID: String
        var phoneName: String
        var macID: String
        var macName: String
        var secret: String
        var effect: String
        var approved: Bool
    }

    private let defaultsKey = "notchi.portal.phone.v1"
    private var saved: Saved
    private var node: PortalNode?
    private let gate = OSAllocatedUnfairLock(initialState: false)
    private var monitor: NWPathMonitor?
    private var lastPath = ""
    private var lastPasteCount = UIPasteboard.general.changeCount
    private var ignorePaste = false
    private var pasteTimer: Timer?
    private var retryTimer: Timer?
    private var preferredPeer: PortalNode.Peer?

    init() {
        if let data = UserDefaults.standard.data(forKey: defaultsKey),
           let decoded = try? JSONDecoder().decode(Saved.self, from: data) {
            saved = decoded
        } else {
            saved = Saved(
                deviceID: UUID().uuidString,
                phoneName: UIDevice.current.name,
                macID: "",
                macName: "",
                secret: "",
                effect: "glass",
                approved: false
            )
        }
        effect = saved.effect
        macName = saved.macName
        approved = saved.approved
        showPairing = saved.secret.isEmpty
        status = saved.macName.isEmpty ? "Scan the code on your Mac" : "Looking for \(saved.macName)"
    }

    func start() {
        guard node == nil else { return }
        let node = PortalNode(
            deviceID: saved.deviceID,
            displayName: saved.phoneName,
            role: "phone",
            secret: saved.secret.isEmpty ? saved.deviceID : saved.secret,
            incomingDirectory: documents()
        )
        node.acceptsTransfers = { [gate] in gate.withLock { $0 } }
        node.onConnectionChanged = { [weak self] connected in
            Task { @MainActor in self?.noteConnection(connected) }
        }
        node.onPeers = { [weak self] peers in
            Task { @MainActor in self?.consider(peers) }
        }
        node.onFrame = { [weak self] header, payload in
            Task { @MainActor in self?.handle(header, payload: payload) }
        }
        node.onFileComplete = { [weak self] file in
            Task { @MainActor in self?.receive(file) }
        }
        node.onProgress = { [weak self] _, fraction, done in
            Task { @MainActor in
                guard let self else { return }
                self.progress = done ? nil : fraction
            }
        }
        node.onLog = { [weak self] line in
            Task { @MainActor in self?.log = line }
        }
        node.start()
        self.node = node
        watchPath()
        pasteTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.syncClipboard() }
        }
        // Retry the paired Mac if an earlier attempt failed and the peer list did not change.
        retryTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.connected, !self.saved.secret.isEmpty, let peer = self.preferredPeer else { return }
                self.node?.connect(to: peer)
            }
        }
    }

    func ingest(raw: String) {
        guard let parsed = PairingCode.parse(raw) else {
            status = "That code is not for this companion"
            return
        }
        saved.macID = parsed.deviceID
        saved.macName = parsed.name
        saved.secret = parsed.secret
        saved.approved = false
        macName = parsed.name
        approved = false
        showPairing = false
        gate.withLock { $0 = false }
        persist()
        status = "Waiting for \(parsed.name) to allow this iPhone"
        node?.disconnect()
    }

    func setEffect(_ value: String) {
        effect = value
        saved.effect = value
        persist()
    }

    func toggle(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].selected.toggle()
    }

    func addFile(url: URL, preview: UIImage?, kind: String) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let dest = documents().appendingPathComponent(SafeFileName.sanitize(url.lastPathComponent))
        if dest.path != url.path {
            try? FileManager.default.removeItem(at: dest)
            try? FileManager.default.copyItem(at: url, to: dest)
        }
        let image = preview ?? UIImage(contentsOfFile: dest.path)
        items.insert(PortalItem(name: dest.lastPathComponent, url: dest, preview: image, kind: kind), at: 0)
    }

    func sendSelected() {
        let chosen = items.filter(\.selected)
        send(chosen.isEmpty ? Array(items.prefix(1)) : chosen)
    }

    func flick(_ item: PortalItem) {
        var batch = items.filter(\.selected)
        if !batch.contains(where: { $0.id == item.id }) {
            batch.insert(item, at: 0)
        }
        send(batch)
    }

    func sendClipboard() {
        guard approved else {
            status = "The Mac has to allow this iPhone first"
            showPairing = saved.secret.isEmpty
            return
        }
        let board = UIPasteboard.general
        ignorePaste = true
        if let image = board.image, let data = image.pngData() {
            node?.sendClipboard(text: nil, image: data, mime: "image/png")
            flight = Flight(name: "Clipboard", effect: effect, image: image, incoming: false)
            fileLabel = "Clipboard"
        } else if let text = board.string, !text.isEmpty {
            node?.sendClipboard(text: text, image: nil, mime: "text/plain")
            flight = Flight(name: "Clipboard", effect: effect, image: nil, incoming: false)
            fileLabel = "Clipboard"
        } else {
            status = "Clipboard is empty"
        }
        lastPasteCount = board.changeCount
        ignorePaste = false
        clearFlightLater()
    }

    private func send(_ batch: [PortalItem]) {
        guard approved else {
            if saved.secret.isEmpty {
                status = "Not sent: this iPhone is not paired. Scan the code in the Mac app first."
                showPairing = true
            } else if !connected {
                status = "Not sent: \(saved.macName.isEmpty ? "the Mac" : saved.macName) is not connected. Open Notchi on the Mac and use the same Wi-Fi."
            } else {
                status = "Not sent: the Mac has to allow this iPhone first. Approve it on the Mac."
            }
            banner = status
            return
        }
        guard connected else {
            status = "Not sent: \(saved.macName.isEmpty ? "the Mac" : saved.macName) is not connected."
            banner = status
            return
        }
        guard !batch.isEmpty else {
            status = "Pick a photo, video, or file first"
            return
        }
        outgoing = true
        progress = 0
        fileLabel = batch.count == 1 ? batch[0].name : "\(batch.count) items"
        flight = Flight(name: fileLabel, effect: effect, image: batch.first?.preview, incoming: false)
        for item in batch {
            node?.sendFile(at: item.url, name: item.name, mime: mime(item.url), kind: item.kind, effect: effect)
        }
        clearFlightLater()
    }

    private func noteConnection(_ connected: Bool) {
        self.connected = connected
        if connected {
            if !saved.macName.isEmpty { macName = saved.macName }
        } else {
            progress = nil
            if !saved.macName.isEmpty {
                status = approved ? "Looking for \(saved.macName)" : "Waiting for \(saved.macName) to allow this iPhone"
            }
        }
    }

    private func consider(_ peers: [PortalNode.Peer]) {
        guard !saved.secret.isEmpty else { return }
        let macs = peers.filter { $0.role == "mac" }
        let match = macs.first { $0.id == saved.macID } ?? macs.first { $0.name == saved.macName }
        preferredPeer = match
        guard let peer = match, !connected else { return }
        status = "Found \(peer.name)"
        node?.connect(to: peer)
    }

    private func handle(_ header: PortalHeader, payload: Data) {
        switch header.kind {
        case PortalKind.hello:
            let role = header.field("role") ?? ""
            let id = header.field("id") ?? ""
            if role == "mac" || id == saved.macID {
                if let name = header.field("name"), saved.macName.isEmpty {
                    saved.macName = name
                    macName = name
                }
                requestPair()
            }
        case PortalKind.pairDecision:
            let accepted = header.field("accepted") == "true"
            approved = accepted
            saved.approved = accepted
            gate.withLock { $0 = accepted }
            persist()
            status = accepted ? "Connected to \(saved.macName)" : "\(saved.macName) declined this iPhone"
        case PortalKind.clipboard:
            ignorePaste = true
            if !payload.isEmpty, let image = UIImage(data: payload) {
                UIPasteboard.general.image = image
                banner = "Clipboard image from Mac"
                flight = Flight(name: "Clipboard", effect: effect, image: image, incoming: true)
            } else if let text = header.field("text") {
                UIPasteboard.general.string = text
                banner = "Clipboard text from Mac"
            }
            lastPasteCount = UIPasteboard.general.changeCount
            ignorePaste = false
            clearFlightLater()
        default:
            break
        }
    }

    private func requestPair() {
        guard !saved.secret.isEmpty else {
            showPairing = true
            return
        }
        node?.send(kind: PortalKind.pairRequest, fields: [
            "id": saved.deviceID,
            "name": saved.phoneName,
            "secret": saved.secret
        ])
        if !approved {
            status = "Asking \(saved.macName) to allow this iPhone"
        }
    }

    private func receive(_ file: PortalNode.IncomingFile) {
        progress = nil
        outgoing = false
        fileLabel = file.name
        let image = UIImage(contentsOfFile: file.url.path)
        items.insert(PortalItem(name: file.name, url: file.url, preview: image, kind: file.kind), at: 0)
        let chosen = file.effect.isEmpty ? effect : file.effect
        flight = Flight(name: file.name, effect: chosen, image: image, incoming: true)
        banner = "Received \(file.name)"
        if image != nil || file.kind == "photo" || file.kind == "video" {
            saveToLibrary(file.url, image: image)
        }
        clearFlightLater()
    }

    private func saveToLibrary(_ url: URL, image: UIImage?) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return }
            PHPhotoLibrary.shared().performChanges {
                if url.pathExtension.lowercased() == "mov" || url.pathExtension.lowercased() == "mp4" || url.pathExtension.lowercased() == "m4v" {
                    PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
                } else if let image {
                    PHAssetChangeRequest.creationRequestForAsset(from: image)
                }
            }
        }
    }

    private func syncClipboard() {
        guard approved, gate.withLock({ $0 }) else { return }
        let board = UIPasteboard.general
        if board.changeCount == lastPasteCount || ignorePaste { return }
        lastPasteCount = board.changeCount
        if let text = board.string, !text.isEmpty {
            node?.sendClipboard(text: text, image: nil, mime: "text/plain")
        } else if let image = board.image, let data = image.pngData(), data.count < 12_000_000 {
            node?.sendClipboard(text: nil, image: data, mime: "image/png")
        }
    }

    private func watchPath() {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let kind: String
            if path.usesInterfaceType(.wiredEthernet) {
                kind = "wired"
            } else if path.usesInterfaceType(.wifi) {
                kind = "wifi"
            } else if path.status == .satisfied {
                kind = "other"
            } else {
                kind = "none"
            }
            Task { @MainActor in
                guard let self else { return }
                if !self.lastPath.isEmpty, kind != self.lastPath, kind != "none" {
                    self.status = kind == "wired" ? "Cable connected — switching" : "Network changed — reconnecting"
                    self.connected = false
                    self.node?.disconnect()
                    if let peer = self.preferredPeer {
                        self.node?.connect(to: peer)
                    }
                }
                self.lastPath = kind
            }
        }
        monitor.start(queue: DispatchQueue(label: "portal.path"))
        self.monitor = monitor
    }

    private func documents() -> URL {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Notchi Portal", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(data, forKey: defaultsKey)
        }
    }

    private func clearFlightLater() {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            self.flight = nil
        }
    }

    private func mime(_ url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "heic": return "image/heic"
        case "gif": return "image/gif"
        case "mov": return "video/quicktime"
        case "mp4", "m4v": return "video/mp4"
        case "pdf": return "application/pdf"
        case "txt": return "text/plain"
        default: return "application/octet-stream"
        }
    }
}
