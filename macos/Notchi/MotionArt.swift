import AppKit
import AVFoundation
import SwiftUI
import Vision

struct MotionStage: View {
    @ObservedObject var model: AppModel
    var playing: Bool
    @State private var player: AVPlayer?

    var body: some View {
        ZStack {
            MirroredArt(image: model.artwork, playing: playing && model.settings.data.motionArt)
            if model.movieMode, model.settings.data.depthEffect, let image = model.artwork {
                DepthSubject(image: image)
            }
            if let player {
                VideoLayer(player: player)
            }
        }
        .onChange(of: model.title) { _, _ in reloadVideo() }
        .onChange(of: playing) { _, isPlaying in
            if let player { ramp(player, playing: isPlaying) }
        }
        .onAppear { reloadVideo() }
    }

    private func reloadVideo() {
        player?.pause()
        player = nil
        guard model.settings.data.motionArt, !model.settings.data.motionFolder.isEmpty else { return }
        let folder = URL(fileURLWithPath: model.settings.data.motionFolder)
        let candidates = [model.title, "\(model.artist) - \(model.title)"]
        for name in candidates {
            for ext in ["mp4", "mov", "m4v"] {
                let url = folder.appendingPathComponent(name).appendingPathExtension(ext)
                if FileManager.default.fileExists(atPath: url.path) {
                    let next = AVPlayer(url: url)
                    next.isMuted = true
                    if playing { next.play() }
                    player = next
                    return
                }
            }
        }
    }

    private func ramp(_ player: AVPlayer, playing: Bool) {
        if playing {
            player.play()
            player.rate = 1
        } else {
            let start = player.rate
            let steps = 8
            for step in 1...steps {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05 * Double(step)) {
                    player.rate = start * Float(steps - step) / Float(steps)
                    if step == steps { player.pause() }
                }
            }
        }
    }
}

struct MirroredArt: View {
    var image: NSImage?
    var playing: Bool
    @State private var phase: Double = 0
    @State private var velocity: Double = 0

    var body: some View {
        TimelineView(.animation) { timeline in
            let _ = advance(to: timeline.date)
            ZStack {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .scaleEffect(x: -1, y: 1)
                        .blur(radius: 28)
                        .overlay(Color.black.opacity(0.25))
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(1 + 0.06 * (0.5 + 0.5 * sin(phase)))
                        .shadow(color: .black.opacity(0.35), radius: 30, y: 12)
                        .padding(.horizontal, 80)
                } else {
                    AbstractField()
                }
            }
        }
        .clipped()
    }

    private func advance(to date: Date) {
        let target = playing ? 0.35 : 0
        velocity += (target - velocity) * 0.08
        phase += velocity * 0.05
    }
}

struct DepthSubject: View {
    var image: NSImage
    @State private var masked: NSImage?

    var body: some View {
        Group {
            if let masked {
                Image(nsImage: masked).resizable().scaledToFit().padding(.horizontal, 90).shadow(radius: 18, y: 8)
            }
        }
        .task(id: image.size) { masked = await DepthMask.subject(from: image) }
    }
}

enum DepthMask {
    static func subject(from image: NSImage) async -> NSImage? {
        guard let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        do {
            try handler.perform([request])
            guard let result = request.results?.first else { return nil }
            let buffer = try result.generateScaledMaskForImage(forInstances: result.allInstances, from: handler)
            let mask = CGImage.mask(from: buffer, width: cg.width, height: cg.height)
            guard let mask, let cutout = cg.masking(mask) else { return nil }
            let output = NSImage(cgImage: cutout, size: image.size)
            return output
        } catch {
            return nil
        }
    }
}

extension CGImage {
    static func mask(from buffer: CVPixelBuffer, width: Int, height: Int) -> CGImage? {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }
        let row = CVPixelBufferGetBytesPerRow(buffer)
        let data = Data(bytes: base, count: row * CVPixelBufferGetHeight(buffer))
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            maskWidth: CVPixelBufferGetWidth(buffer),
            height: CVPixelBufferGetHeight(buffer),
            bitsPerComponent: 8,
            bitsPerPixel: 8,
            bytesPerRow: row,
            provider: provider,
            decode: nil,
            shouldInterpolate: true
        )
    }
}

struct VideoLayer: NSViewRepresentable {
    var player: AVPlayer
    func makeNSView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspectFill
        return view
    }
    func updateNSView(_ nsView: PlayerView, context: Context) {
        nsView.playerLayer.player = player
        nsView.playerLayer.frame = nsView.bounds
    }
}

final class PlayerView: NSView {
    let playerLayer = AVPlayerLayer()
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.addSublayer(playerLayer)
    }
    required init?(coder: NSCoder) { nil }
    override func layout() {
        super.layout()
        playerLayer.frame = bounds
    }
}

struct AbstractField: View {
    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.10, green: 0.16, blue: 0.22)))
            for index in 0..<8 {
                let shift = CGFloat(index) * 70
                var path = Path()
                path.move(to: CGPoint(x: -40, y: size.height * 0.2 + shift))
                path.addQuadCurve(
                    to: CGPoint(x: size.width + 40, y: size.height * 0.35 + shift * 0.4),
                    control: CGPoint(x: size.width * 0.5, y: size.height * 0.05 + shift)
                )
                path.addLine(to: CGPoint(x: size.width + 40, y: size.height))
                path.addLine(to: CGPoint(x: -40, y: size.height))
                path.closeSubpath()
                let shade = 0.25 + Double(index) * 0.05
                context.fill(path, with: .color(Color(red: 0.45, green: 0.62, blue: shade).opacity(0.35)))
            }
        }
    }
}
