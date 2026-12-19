import AppKit
import NotchCore
import SwiftUI

struct PlayerCard: View {
    @ObservedObject var model: AppModel
    var style: PlayerStyle
    @AppStorage(GlassStyle.storageKey) private var glassStyleRaw: String = GlassStyle.defaultRawValue

    private var content: PlayerContent { model.playerContent }
    private var glassStyle: GlassStyle { GlassStyle(rawStored: glassStyleRaw) }
    private var chrome: Chrome {
        if style == .island {
            return Chrome.forAppearance(.matteBlack, lightWallpaper: false)
        }
        if style == .lock {
            return Chrome.forAppearance(.liquidGlass, lightWallpaper: model.lightWallpaper, glassStyle: glassStyle)
        }
        return Chrome.forAppearance(content.appearance, lightWallpaper: false, glassStyle: glassStyle)
    }

    @State private var artTilt: Double = 0

    var body: some View {
        VStack(alignment: .leading, spacing: style == .mini ? 6 : 8) {
            HStack(alignment: .center, spacing: 10) {
                art
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(content.title)
                            .font(.system(size: style == .mini ? 12 : 13.5, weight: .semibold))
                            .lineLimit(1)
                        Spacer(minLength: 6)
                        if style != .island || content.appearance.usesLiquidGlass {
                            WaveformView(samples: content.waveform, color: chrome.ink)
                                .frame(width: 46, height: 16)
                        }
                    }
                    Text(content.artist.isEmpty ? content.source : content.artist)
                        .font(.system(size: 11.5))
                        .foregroundStyle(chrome.secondary)
                        .lineLimit(1)
                }
            }
            scrubber
            HStack {
                Text(TimeFormat.clock(content.position))
                Spacer()
                Text(TimeFormat.remaining(content.position, content.duration))
            }
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .foregroundStyle(chrome.secondary)
            .monospacedDigit()
            controls
            if content.showLyrics, let line = model.displayLyrics[safe: model.lyricIndex ?? -1] {
                WordLine(line: line, time: content.position, ink: chrome.ink, secondary: chrome.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if model.showOutputPicker {
                outputList
            }
        }
        .padding(.horizontal, style == .island ? 12 : (style == .mini ? 14 : 16))
        .padding(.vertical, style == .island ? 10 : (style == .mini ? 10 : 14))
        .foregroundStyle(chrome.ink)
        .background {
            if style == .island {
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white.opacity(0.05))
            }
        }
        .modifier(ConditionalGlassCard(enabled: style != .island, chrome: chrome, radius: style == .mini ? 22 : 28))
    }

    private var art: some View {
        ArtworkView(image: model.artwork, side: style == .mini ? 36 : 48)
            .overlay {
                if style == .island {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.11), lineWidth: 0.85)
                }
            }
            .rotation3DEffect(.degrees(style == .island ? artTilt : 0), axis: (x: 0.15, y: 1, z: 0), perspective: 0.55)
            .onHover { hovering in
                withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                    artTilt = hovering ? 9 : 0
                }
            }
            .gesture(DragGesture(minimumDistance: 12).onEnded { value in
                if value.translation.width > 36 { model.player.previous() }
                if value.translation.width < -36 { model.player.next() }
            })
    }

    private var scrubber: some View {
        GeometryReader { proxy in
            let fraction = content.duration > 0 ? min(1, max(0, content.position / content.duration)) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(chrome.ink.opacity(0.22)).frame(height: model.scrubbing ? 6 : 3)
                Capsule().fill(chrome.ink).frame(width: max(6, proxy.size.width * fraction), height: model.scrubbing ? 6 : 3)
                Circle()
                    .fill(chrome.ink)
                    .frame(width: model.scrubbing ? 14 : 7, height: model.scrubbing ? 14 : 7)
                    .offset(x: max(0, proxy.size.width * fraction - (model.scrubbing ? 7 : 3.5)))
            }
            .frame(height: 16)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                model.scrubbing = true
                let ratio = min(1, max(0, value.location.x / max(proxy.size.width, 1)))
                model.player.seek(ratio * max(content.duration, 0))
            }.onEnded { _ in
                model.scrubbing = false
            })
        }
        .frame(height: 16)
    }

    private var controls: some View {
        HStack(spacing: 18) {
            if content.leftSlot != .none {
                Button { leftAction() } label: {
                    Image(systemName: content.leftSlot == .repeat && content.repeatMode != .off ? content.repeatMode.symbol : content.leftSlot.symbol)
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.plain)
                .opacity(content.leftSlot == .repeat && content.repeatMode == .off ? 0.45 : 1)
            }
            Spacer()
            Button { model.player.previous() } label: { Image(systemName: "backward.fill").font(.system(size: 15)) }.buttonStyle(.plain)
            Button { model.player.toggle() } label: {
                Image(systemName: content.playing ? "pause.fill" : "play.fill").font(.system(size: 20))
            }
            .buttonStyle(.plain)
            Button { model.player.next() } label: { Image(systemName: "forward.fill").font(.system(size: 15)) }.buttonStyle(.plain)
            Spacer()
            Button { model.showOutputPicker.toggle() } label: {
                Image(systemName: content.outputSymbol).font(.system(size: 13))
            }
            .buttonStyle(.plain)
            .help(model.outputName)
        }
    }

    private var outputList: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(model.outputs) { device in
                Button {
                    model.player.selectOutput(id: device.id)
                } label: {
                    HStack {
                        Image(systemName: device.symbol)
                        Text(device.name).lineLimit(1)
                        Spacer()
                        if device.name == model.outputName {
                            Image(systemName: "checkmark")
                        }
                    }
                    .font(.system(size: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(chrome.ink.opacity(0.08)))
    }

    private func leftAction() {
        switch content.leftSlot {
        case .none: break
        case .lyrics: model.showLyrics.toggle()
        case .output: model.showOutputPicker.toggle()
        case .repeat: model.player.cycleRepeat()
        case .equalizer:
            model.openSettingsInNotch(page: .media)
        }
    }
}

enum PlayerStyle { case island, lock, mini, menu }

struct ArtworkView: View {
    var image: NSImage?
    var side: CGFloat
    @State private var hover = false

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.white.opacity(0.16))
                    .overlay { Image(systemName: "music.note") }
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: side * 0.22, style: .continuous))
        .rotation3DEffect(.degrees(hover ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: hover)
        .onHover { hover = $0 }
    }
}

struct WaveformView: View {
    var samples: [CGFloat]
    var color: Color

    var body: some View {
        HStack(alignment: .center, spacing: 1.5) {
            ForEach(Array(samples.prefix(18).enumerated()), id: \.offset) { _, sample in
                Capsule()
                    .fill(color.opacity(0.85))
                    .frame(width: 2, height: max(3, 16 * sample))
            }
        }
    }
}

struct WordLine: View {
    var line: LyricLine
    var time: TimeInterval
    var ink: Color
    var secondary: Color

    var body: some View {
        if line.words.isEmpty {
            Text(line.text).font(.system(size: 12, weight: .medium)).foregroundStyle(ink).lineLimit(2)
        } else {
            WrappingWords(line: line, time: time, ink: ink, secondary: secondary)
        }
    }
}

struct WrappingWords: View {
    var line: LyricLine
    var time: TimeInterval
    var ink: Color
    var secondary: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(line.words.enumerated()), id: \.offset) { _, word in
                Text(word.text)
                    .font(.system(size: 13, weight: time >= word.start && time < word.end ? .bold : .regular))
                    .foregroundStyle(time + 0.02 >= word.start ? ink : secondary)
            }
        }
        .lineLimit(2)
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

struct ConditionalGlassCard: ViewModifier {
    var enabled: Bool
    var chrome: Chrome
    var radius: CGFloat

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content.glassCard(chrome, radius: radius)
        } else {
            content
        }
    }
}

struct HUDView: View {
    var kind: HUDKind
    var embeddedInNotch: Bool = false
    @AppStorage(GlassStyle.storageKey) private var glassStyleRaw: String = GlassStyle.defaultRawValue

    var body: some View {
        HStack(spacing: 10) {
            switch kind {
            case .volume(let value):
                Image(systemName: value == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 13, weight: .semibold))
                bar(Double(value))
            case .brightness(let value):
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 13, weight: .semibold))
                bar(Double(value))
            case .message(let text):
                Text(text)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
            case .gesture(let symbol, let title, let target):
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(red: 0.45, green: 0.78, blue: 1.0))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                    if !target.isEmpty {
                        Text(target)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.68))
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, embeddedInNotch ? 8 : 16)
        .frame(height: embeddedInNotch ? 38 : 48)
        .modifier(ConditionalGlassCard(
            enabled: !embeddedInNotch,
            chrome: Chrome.forAppearance(.liquidGlass, glassStyle: GlassStyle(rawStored: glassStyleRaw)),
            radius: 24
        ))
    }

    private func bar(_ value: Double) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.25))
                Capsule().fill(.white).frame(width: proxy.size.width * min(1, max(0, value)))
            }
        }
        .frame(width: 140, height: 6)
    }
}
