import AppKit
import SwiftUI

struct Chrome {
    var ink: Color
    var secondary: Color
    var tint: Color
    var useMaterial: Bool
    var stroke: Color
    var shadow: Color
    var panelFill: Color

    static func forAppearance(_ appearance: AppearanceKind, lightWallpaper: Bool = false) -> Chrome {
        if lightWallpaper && appearance != .matteBlack {
            return Chrome(
                ink: .black.opacity(0.88),
                secondary: .black.opacity(0.55),
                tint: .white.opacity(0.42),
                useMaterial: true,
                stroke: .white.opacity(0.55),
                shadow: .black.opacity(0.18),
                panelFill: .white.opacity(0.35)
            )
        }
        switch appearance {
        case .matteBlack:
            return Chrome(
                ink: .white,
                secondary: .white.opacity(0.62),
                tint: .black,
                useMaterial: false,
                stroke: .white.opacity(0.10),
                shadow: .black.opacity(0.35),
                panelFill: .black
            )
        case .light:
            return Chrome(
                ink: .black.opacity(0.9),
                secondary: .black.opacity(0.52),
                tint: .white.opacity(0.72),
                useMaterial: true,
                stroke: .white.opacity(0.7),
                shadow: .black.opacity(0.16),
                panelFill: .white.opacity(0.55)
            )
        case .liquidGlass:
            return Chrome(
                ink: .white,
                secondary: .white.opacity(0.74),
                tint: .black.opacity(0.68),
                useMaterial: true,
                stroke: .white.opacity(0.28),
                shadow: .black.opacity(0.28),
                panelFill: .black.opacity(0.68)
            )
        }
    }
}

/// Native macOS Liquid Glass backdrop via NSVisualEffectView (macOS 14+ SDK safe).
struct LiquidGlassBackdrop: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = true
        view.wantsLayer = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
    }
}

struct GlassCard: ViewModifier {
    var chrome: Chrome
    var radius: CGFloat

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    if chrome.useMaterial {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(.ultraThinMaterial)
                    }
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(chrome.tint)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.22),
                                Color.white.opacity(0.04),
                                Color.white.opacity(0.12)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: chrome.shadow, radius: 18, y: 10)
    }
}

struct FrostedGlassCard: ViewModifier {
    var radius: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.22),
                                    Color.white.opacity(0.04),
                                    Color.white.opacity(0.12)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.8
                        )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

extension View {
    func glassCard(_ chrome: Chrome, radius: CGFloat = 28) -> some View {
        modifier(GlassCard(chrome: chrome, radius: radius))
    }

    func frostedGlassCard(radius: CGFloat = 14) -> some View {
        modifier(FrostedGlassCard(radius: radius))
    }
}

struct HelloTitle: View {
    var body: some View {
        Text("hello")
            .font(.custom("Great Vibes", size: 92))
            .foregroundStyle(
                LinearGradient(
                    colors: [Color(red: 0.42, green: 0.66, blue: 1), Color(red: 0.72, green: 0.46, blue: 1), Color(red: 1, green: 0.54, blue: 0.78)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
    }
}
