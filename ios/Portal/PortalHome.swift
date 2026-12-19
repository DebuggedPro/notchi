import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct PortalHome: View {
    @ObservedObject var phone: PhoneModel
    @State private var picker: [PhotosPickerItem] = []
    @State private var importing = false
    @State private var showEffects = false
    @State private var dragOffset: CGSize = .zero
    @State private var lifted: UUID?
    @State private var dragIsHorizontal: Bool?

    private let effects = [
        ("glass", "Glass"),
        ("rainbow", "Rainbow"),
        ("paperPlane", "Paper Plane"),
        ("volcano", "Volcano"),
        ("slide", "Slide"),
        ("pop", "Pop")
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                header
                if let progress = phone.progress {
                    progressBall(progress)
                }
                grid
                toolbar
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            if phone.flight != nil {
                EffectStage(flight: phone.flight!)
                    .allowsHitTesting(false)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $phone.showPairing) { pairing }
        .sheet(isPresented: $showEffects) { effectSheet }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
            if case let .success(urls) = result {
                for url in urls {
                    phone.addFile(url: url, preview: nil, kind: kind(url))
                }
            }
        }
        .onChange(of: picker) { _, items in
            Task { await load(items) }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "laptopcomputer")
                    .foregroundStyle(phone.connected ? Color(red: 0.45, green: 0.82, blue: 0.55) : .white)
                Text(phone.macName.isEmpty ? "Mac" : phone.macName)
                    .font(.system(size: 15, weight: .semibold))
                if phone.approved && phone.connected {
                    Circle().fill(Color(red: 0.45, green: 0.82, blue: 0.55)).frame(width: 7, height: 7)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Capsule().fill(Color.white.opacity(0.08)))
            .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 1))
            Text(phone.status)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.62))
                .multilineTextAlignment(.center)
            if !phone.banner.isEmpty {
                Text(phone.banner).font(.caption).foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(.top, 8)
    }

    private var grid: some View {
        ScrollView {
            // Locked while a tile is being dragged sideways so the list does not scroll with it.
            if phone.items.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "photo.on.rectangle.angled").font(.system(size: 36))
                    Text("Drag a photo toward the left edge to send it to the Mac.")
                        .multilineTextAlignment(.center)
                        .font(.callout)
                    Text("Several can be selected and sent together. Drag a file to the right edge of the Mac to send it here.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(.white.opacity(0.8))
                .padding(.top, 80)
                .padding(.horizontal, 24)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(phone.items) { item in
                        tile(item)
                    }
                }
            }
        }
        .scrollDisabled(lifted != nil)
    }

    private func tile(_ item: PhoneModel.PortalItem) -> some View {
        let active = lifted == item.id
        return ZStack(alignment: .topTrailing) {
            Group {
                if let image = item.preview {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    ZStack {
                        LinearGradient(colors: [Color(white: 0.18), Color(white: 0.08)], startPoint: .top, endPoint: .bottom)
                        VStack(spacing: 6) {
                            Image(systemName: item.kind == "video" ? "video.fill" : "doc.fill")
                            Text(item.name).font(.caption2).lineLimit(2).multilineTextAlignment(.center)
                        }
                        .foregroundStyle(.white)
                        .padding(8)
                    }
                }
            }
            .frame(height: 168)
            .frame(maxWidth: .infinity)
            .clipped()
            if item.selected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.white, Color.accentColor)
                    .padding(8)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(item.selected ? Color.white.opacity(0.8) : Color.white.opacity(0.08), lineWidth: 1))
        .scaleEffect(active ? 1.04 : 1)
        .offset(active ? dragOffset : .zero)
        .shadow(color: .black.opacity(active ? 0.45 : 0), radius: 16, y: 8)
        .zIndex(active ? 1 : 0)
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onTapGesture { phone.toggle(item.id) }
        .simultaneousGesture(press(item))
    }

    private func press(_ item: PhoneModel.PortalItem) -> some Gesture {
        // A direct drag: once the finger moves mostly sideways the tile follows it.
        // Mostly vertical movement is left to the ScrollView.
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                if dragIsHorizontal == nil || lifted != item.id {
                    let dx = abs(value.translation.width)
                    let dy = abs(value.translation.height)
                    dragIsHorizontal = dx > dy
                    if dragIsHorizontal == true { lifted = item.id }
                }
                guard dragIsHorizontal == true, lifted == item.id else { return }
                dragOffset = value.translation
            }
            .onEnded { value in
                defer {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        lifted = nil
                        dragOffset = .zero
                    }
                    dragIsHorizontal = nil
                }
                guard dragIsHorizontal == true, lifted == item.id else { return }
                let dx = value.translation.width
                let predicted = value.predictedEndTranslation.width
                if dx < -72 || predicted < -140 {
                    phone.flick(item)
                } else if abs(dx) > 24 {
                    phone.status = "Drag the item toward the left edge to send it to the Mac"
                }
            }
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            PhotosPicker(selection: $picker, maxSelectionCount: 12, matching: .any(of: [.images, .videos])) {
                toolLabel("Photos", "photo")
            }
            Button { importing = true } label: { toolLabel("Files", "folder") }
            Button { phone.sendClipboard() } label: { toolLabel("Clipboard", "doc.on.clipboard") }
            Button { showEffects = true } label: { toolLabel(effectTitle, "sparkles") }
        }
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(.white)
    }

    private func toolLabel(_ title: String, _ symbol: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: 16))
            Text(title).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.08)))
    }

    private var effectTitle: String {
        effects.first { $0.0 == phone.effect }?.1 ?? "Effect"
    }

    private func progressBall(_ value: Double) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().stroke(.white.opacity(0.2), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: max(0.04, value))
                    .stroke(Color(red: 0.55, green: 0.86, blue: 0.72), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 22, height: 22)
            Text(phone.fileLabel.isEmpty ? (phone.outgoing ? "Sending" : "Receiving") : phone.fileLabel)
                .font(.caption)
                .lineLimit(1)
            Spacer()
            Text("\(Int(value * 100))%")
                .font(.caption.monospacedDigit())
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(.white.opacity(0.08)))
    }

    private var pairing: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Point the camera at the code in the Mac app. The Mac asks before this iPhone can send anything. The code is for this companion, not an App Store listing.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                QRCapture { phone.ingest(raw: $0); phone.showPairing = false }
                    .frame(height: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                PasteCode { phone.ingest(raw: $0); phone.showPairing = false }
            }
            .padding()
            .navigationTitle("Pair")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { phone.showPairing = false }
                }
            }
        }
        .presentationDetents([.large])
    }

    private var effectSheet: some View {
        NavigationStack {
            List(effects, id: \.0) { item in
                Button {
                    phone.setEffect(item.0)
                    showEffects = false
                } label: {
                    HStack {
                        Text(item.1)
                        Spacer()
                        if phone.effect == item.0 { Image(systemName: "checkmark") }
                    }
                }
            }
            .navigationTitle("Transition")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }

    private func load(_ items: [PhotosPickerItem]) async {
        for item in items {
            if let file = try? await item.loadTransferable(type: PickedTransfer.self) {
                let preview = UIImage(contentsOfFile: file.url.path)
                let kind = file.url.pathExtension.lowercased() == "mov" || file.url.pathExtension.lowercased() == "mp4" ? "video" : "photo"
                phone.addFile(url: file.url, preview: preview, kind: kind)
            }
        }
        picker = []
    }

    private func kind(_ url: URL) -> String {
        let ext = url.pathExtension.lowercased()
        if ["png", "jpg", "jpeg", "heic", "gif", "webp"].contains(ext) { return "photo" }
        if ["mov", "mp4", "m4v"].contains(ext) { return "video" }
        return "file"
    }
}

private struct PasteCode: View {
    @State private var text = ""
    var onSubmit: (String) -> Void

    var body: some View {
        HStack {
            TextField("notchi://pair?…", text: $text)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Use") { onSubmit(text) }
                .buttonStyle(.borderedProminent)
        }
    }
}

struct PickedTransfer: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { item in
            SentTransferredFile(item.url)
        } importing: { received in
            PickedTransfer(url: try copy(received.file, extension: "mov"))
        }
        FileRepresentation(contentType: .image) { item in
            SentTransferredFile(item.url)
        } importing: { received in
            PickedTransfer(url: try copy(received.file, extension: "jpg"))
        }
        FileRepresentation(contentType: .data) { item in
            SentTransferredFile(item.url)
        } importing: { received in
            PickedTransfer(url: try copy(received.file, extension: "bin"))
        }
    }

    private static func copy(_ source: URL, extension ext: String) throws -> URL {
        let name = source.lastPathComponent.isEmpty ? UUID().uuidString + "." + ext : source.lastPathComponent
        let dest = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: dest.path) {
            try FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.copyItem(at: source, to: dest)
        return dest
    }
}

struct EffectStage: View {
    var flight: PhoneModel.Flight

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 120.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                backdrop(t)
                card(t)
            }
            .ignoresSafeArea()
        }
    }

    @ViewBuilder private func backdrop(_ time: TimeInterval) -> some View {
        switch flight.effect {
        case "rainbow":
            AngularGradient(colors: [.pink, .orange, .yellow, .green, .cyan, .purple, .pink], center: .center, angle: .degrees(time * 80))
                .opacity(0.55)
        case "volcano":
            RadialGradient(colors: [.orange, .red.opacity(0.7), .clear], center: .bottom, startRadius: 10, endRadius: 420)
        case "glass":
            Rectangle().fill(.ultraThinMaterial).opacity(0.35)
        default:
            Color.clear
        }
    }

    private func card(_ time: TimeInterval) -> some View {
        let phase = time.truncatingRemainder(dividingBy: 1.4) / 1.4
        let x: CGFloat
        let y: CGFloat
        let rotation: Double
        let scale: CGFloat
        switch flight.effect {
        case "paperPlane":
            x = flight.incoming ? 140 - 280 * phase : -40 - 260 * phase
            y = -180 * phase
            rotation = -22
            scale = 0.86
        case "slide":
            x = flight.incoming ? 220 - 440 * phase : -220 * phase
            y = 0
            rotation = 0
            scale = 1
        case "pop":
            x = 0
            y = 0
            rotation = 0
            scale = 0.4 + 0.8 * sin(phase * .pi)
        case "volcano":
            x = sin(time * 9) * 8
            y = flight.incoming ? 80 - 160 * phase : -40
            rotation = 6
            scale = 0.9
        default:
            x = flight.incoming ? 40 : -30
            y = 0
            rotation = 0
            scale = 1
        }
        return Group {
            if let image = flight.image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "doc.fill").font(.system(size: 48)).foregroundStyle(.white)
            }
        }
        .frame(width: 180, height: 240)
        .background(Color.black.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(.white.opacity(0.35), lineWidth: 1))
        .rotationEffect(.degrees(rotation))
        .scaleEffect(scale)
        .offset(x: x, y: y)
    }
}
