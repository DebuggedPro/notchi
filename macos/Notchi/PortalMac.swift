import os
import AppKit
import Foundation
import NotchCore
import PortalLink
import SwiftUI

@MainActor
final class PortalMacController {
    unowned let model: AppModel
    private var node: PortalNode?
    private let gate = OSAllocatedUnfairLock(initialState: false)
    private var lastChangeCount = NSPasteboard.general.changeCount
    private var lastText = ""
    private var ignoreNextPasteboard = false
    private var edge: EdgeDropController?
    private var lastDial = Date.distantPast
    private var timer: Timer?

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        guard model.settings.data.portalEnabled else {
            model.portalStatus = "Portal is off"
            return
        }
        let folder = incomingFolder()
        let node = PortalNode(
            deviceID: model.settings.data.deviceID,
            displayName: model.settings.data.macName,
            role: "mac",
            secret: model.settings.data.pairSecret,
            incomingDirectory: folder
        )
        node.acceptsTransfers = { [gate] in gate.withLock { $0 } }
        node.onConnectionChanged = { [weak self] connected in
            Task { @MainActor in
                guard let self else { return }
                self.model.portalConnected = connected
                if !connected {
                    self.gate.withLock { $0 = false }
                    self.model.portalStatus = "Looking for iPhone"
                    self.model.portalProgress = nil
                }
            }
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
                self?.model.portalProgress = done ? nil : fraction
                self?.model.activities.rebuild()
            }
        }
        node.onLog = { [weak self] line in
            Task { @MainActor in self?.model.portalLog = line }
        }
        node.start()
        self.node = node
        edge = EdgeDropController { [weak self] urls in
            Task { @MainActor in self?.send(urls: urls) }
        }
        edge?.sync(screenID: model.settings.data.displayID, enabled: true)
        timer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.syncClipboard() }
        }
        model.portalStatus = "Looking for iPhone"
    }

    func stop() {
        timer?.invalidate()
        node?.stop()
        node = nil
        edge?.sync(screenID: "", enabled: false)
        gate.withLock { $0 = false }
    }

    func restart() {
        stop()
        start()
    }

    func send(urls: [URL]) {
        guard gate.withLock({ $0 }) else {
            model.showHUD(.message("Approve the iPhone before sending"))
            return
        }
        for url in urls {
            let kind = kind(for: url)
            model.portalFileName = url.lastPathComponent
            model.portalProgress = 0
            node?.sendFile(
                at: url,
                name: url.lastPathComponent,
                mime: mime(for: url),
                kind: kind,
                effect: model.settings.data.portalEffect.rawValue
            )
        }
    }

    func forget(_ id: String) {
        model.settings.data.pairedDeviceIDs.removeAll { $0 == id }
        if model.portalPeerID == id {
            gate.withLock { $0 = false }
            node?.disconnect()
        }
    }

    func revealFolder() {
        NSWorkspace.shared.activateFileViewerSelecting([incomingFolder()])
    }

    private var seenPeers: [PortalNode.Peer] = []
    private var macDialTimer: Timer?

    /// Only iPhones are dialled. A peer with no role yet is this Mac's own
    /// advertisement before its TXT record arrives, and dialling it connected the
    /// Mac to itself. Prefer a phone the Mac has already approved.
    private func pickPhone(_ peers: [PortalNode.Peer]) -> PortalNode.Peer? {
        let phones = peers.filter { $0.role == "phone" }
        let paired = model.settings.data.pairedDeviceIDs
        return phones.first { paired.contains($0.id) } ?? phones.first
    }

    private func consider(_ peers: [PortalNode.Peer]) {
        seenPeers = peers
        if macDialTimer == nil {
            // Retry on a timer: a failed dial is not retried by Bonjour unless the peer list changes.
            macDialTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    self.dialIfNeeded(self.seenPeers)
                }
            }
        }
        if let phone = pickPhone(peers) { model.portalPeerName = phone.name }
        dialIfNeeded(peers)
    }

    private func dialIfNeeded(_ peers: [PortalNode.Peer]) {
        guard let phone = pickPhone(peers) else { return }
        guard !model.portalConnected, Date().timeIntervalSince(lastDial) > 4 else { return }
        lastDial = Date()
        node?.connect(to: phone)
    }

    private func handle(_ header: PortalHeader, payload: Data) {
        switch header.kind {
        case PortalKind.hello:
            let id = header.field("id") ?? ""
            let name = header.field("name") ?? "iPhone"
            model.portalPeerName = name
            model.portalPeerID = id
            if model.settings.data.pairedDeviceIDs.contains(id) {
                approve(id: id, name: name)
            } else {
                model.portalStatus = "\(name) is nearby"
            }
        case PortalKind.pairRequest:
            let id = header.field("id") ?? ""
            let name = header.field("name") ?? model.portalPeerName
            let secret = header.field("secret") ?? ""
            if model.settings.data.pairedDeviceIDs.contains(id) {
                approve(id: id, name: name)
                return
            }
            ask(id: id, name: name, secretMatches: secret == model.settings.data.pairSecret)
        case PortalKind.clipboard:
            guard model.settings.data.shareClipboard else { return }
            ignoreNextPasteboard = true
            let board = NSPasteboard.general
            board.clearContents()
            if !payload.isEmpty, let image = NSImage(data: payload) {
                board.writeObjects([image])
            } else if let text = header.field("text") {
                board.setString(text, forType: .string)
                lastText = text
            }
            lastChangeCount = board.changeCount
            ignoreNextPasteboard = false
        default:
            break
        }
    }

    private func ask(id: String, name: String, secretMatches: Bool) {
        let alert = NSAlert()
        alert.messageText = "\(name) wants to connect"
        alert.informativeText = secretMatches
            ? "Portal can then move photos, files, and clipboard text with this iPhone. Nothing is uploaded."
            : "The pairing code does not match this Mac. Allow only if you recognize \(name)."
        alert.addButton(withTitle: "Allow")
        alert.addButton(withTitle: "Don't Allow")
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            if !model.settings.data.pairedDeviceIDs.contains(id) {
                model.settings.data.pairedDeviceIDs.append(id)
            }
            approve(id: id, name: name)
        } else {
            gate.withLock { $0 = false }
            node?.send(kind: PortalKind.pairDecision, fields: ["id": id, "accepted": "false"])
            model.portalStatus = "Declined \(name)"
            node?.disconnect()
        }
    }

    private func approve(id: String, name: String) {
        gate.withLock { $0 = true }
        node?.send(kind: PortalKind.pairDecision, fields: ["id": id, "accepted": "true"])
        model.portalStatus = "Connected to \(name)"
        model.portalConnected = true
        model.activities.rebuild()
    }

    private func receive(_ file: PortalNode.IncomingFile) {
        let friendly = FriendlyName.format(file.name)
        model.portalFileName = friendly
        model.portalProgress = nil
        model.portalRecentTransferUntil = Date().addingTimeInterval(8)
        model.activities.rebuild()
        if file.isDuplicate {
            model.showHUD(.message("Already saved: \(friendly)"))
            return
        }
        model.incomingImage = NSImage(contentsOf: file.url)
        model.incomingEffect = PortalEffect(rawValue: file.effect) ?? model.settings.data.portalEffect
        model.showArrival = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            self.model.showArrival = false
            NSWorkspace.shared.activateFileViewerSelecting([file.url])
        }
    }

    private func syncClipboard() {
        guard model.settings.data.shareClipboard, gate.withLock({ $0 }) else { return }
        let board = NSPasteboard.general
        if board.changeCount == lastChangeCount || ignoreNextPasteboard { return }
        lastChangeCount = board.changeCount
        if let text = board.string(forType: .string), text != lastText {
            lastText = text
            node?.sendClipboard(text: text, image: nil, mime: "text/plain")
            return
        }
        if let image = NSImage(pasteboard: board),
           let tiff = image.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]),
           png.count < 12_000_000 {
            node?.sendClipboard(text: nil, image: png, mime: "image/png")
        }
    }

    private func incomingFolder() -> URL {
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Downloads/Notchi Portal", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func kind(for url: URL) -> String {
        let ext = url.pathExtension.lowercased()
        if ["png", "jpg", "jpeg", "heic", "gif", "webp"].contains(ext) { return "photo" }
        if ["mov", "mp4", "m4v"].contains(ext) { return "video" }
        return "file"
    }

    private func mime(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "heic": return "image/heic"
        case "gif": return "image/gif"
        case "mov": return "video/quicktime"
        case "mp4", "m4v": return "video/mp4"
        case "txt": return "text/plain"
        case "pdf": return "application/pdf"
        default: return "application/octet-stream"
        }
    }
}

@MainActor
final class EdgeDropController {
    var onDrop: ([URL]) -> Void
    private var window: NSPanel?

    init(onDrop: @escaping ([URL]) -> Void) {
        self.onDrop = onDrop
    }

    func sync(screenID: String, enabled: Bool) {
        window?.orderOut(nil)
        window = nil
        guard enabled, !screenID.isEmpty || !NSScreen.screens.isEmpty else { return }
        let screen = NotchScreen.screen(id: screenID)
        let frame = NSRect(x: screen.frame.maxX - 22, y: screen.frame.minY + 90, width: 22, height: max(120, screen.frame.height - 180))
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        let strip = DropStrip()
        strip.onDrop = { [weak self] urls in self?.onDrop(urls) }
        panel.contentView = strip
        panel.orderFrontRegardless()
        window = panel
    }
}

final class DropStrip: NSView {
    var onDrop: (([URL]) -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        registerForDraggedTypes([.fileURL])
        wantsLayer = true
    }

    required init?(coder: NSCoder) { nil }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        layer?.backgroundColor = NSColor.white.withAlphaComponent(0.2).cgColor
        layer?.cornerRadius = 10
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        layer?.backgroundColor = NSColor.clear.cgColor
        let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        guard !urls.isEmpty else { return false }
        onDrop?(urls)
        return true
    }
}

struct ArrivalOverlay: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial).opacity(model.incomingEffect == .glass ? 0.9 : 0.45)
            effect
            phone
        }
        .ignoresSafeArea()
    }

    @ViewBuilder private var effect: some View {
        switch model.incomingEffect ?? .glass {
        case .rainbow:
            LinearGradient(colors: [.pink, .orange, .yellow, .green, .blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(0.45)
        case .volcano:
            RadialGradient(colors: [.orange, .red, .clear], center: .bottom, startRadius: 20, endRadius: 500)
        case .paperPlane, .slide, .pop, .glass:
            Color.clear
        }
    }

    private var phone: some View {
        RoundedRectangle(cornerRadius: 36, style: .continuous)
            .fill(.black.opacity(0.82))
            .frame(width: 220, height: 460)
            .overlay {
                if let image = model.incomingImage {
                    Image(nsImage: image).resizable().scaledToFill().frame(width: 200, height: 400).clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "doc.fill").font(.system(size: 42))
                        Text(model.portalFileName).font(.headline).multilineTextAlignment(.center).padding(.horizontal, 12)
                    }
                    .foregroundStyle(.white)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 36, style: .continuous).stroke(.white.opacity(0.35), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 30, y: 12)
            .rotationEffect(.degrees(model.incomingEffect == .paperPlane ? -18 : model.incomingEffect == .volcano ? 8 : 0))
            .offset(x: 80)
    }
}
