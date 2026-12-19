import AppKit
import SwiftUI

struct Chrome {
    var ink: Color
    var secondary: Color
    /// Subtle inner-card fill (never a competing tinted wash).
    var tint: Color
    var useMaterial: Bool
    /// Uniform hairline border for cards / notch rim base.
    var stroke: Color
    var shadow: Color
    /// Single solid glass base color for the notch surface.
    var panelFill: Color
    var isLight: Bool

    static func forAppearance(_ appearance: AppearanceKind, lightWallpaper: Bool = false) -> Chrome {
        if lightWallpaper && appearance != .matteBlack {
            return Chrome(
                ink: .black.opacity(0.88),
                secondary: .black.opacity(0.55),
                tint: Color.black.opacity(0.04),
                useMaterial: true,
                stroke: Color.black.opacity(0.09),
                shadow: .black.opacity(0.14),
                panelFill: Color.white.opacity(0.62),
                isLight: true
            )
        }
        switch appearance {
        case .matteBlack:
            return Chrome(
                ink: .white,
                secondary: .white.opacity(0.62),
                tint: Color.white.opacity(0.05),
                useMaterial: false,
                stroke: Color.white.opacity(0.11),
                shadow: .black.opacity(0.35),
                panelFill: .black,
                isLight: false
            )
        case .light:
            return Chrome(
                ink: .black.opacity(0.9),
                secondary: .black.opacity(0.52),
                tint: Color.black.opacity(0.04),
                useMaterial: true,
                stroke: Color.black.opacity(0.09),
                shadow: .black.opacity(0.12),
                panelFill: Color.white.opacity(0.72),
                isLight: true
            )
        case .liquidGlass:
            return Chrome(
                ink: .white,
                secondary: .white.opacity(0.74),
                tint: Color.white.opacity(0.05),
                useMaterial: true,
                stroke: Color.white.opacity(0.11),
                shadow: .black.opacity(0.28),
                // Deep neutral obsidian — one cohesive solid glass tint over hudWindow material.
                panelFill: Color(red: 0.055, green: 0.06, blue: 0.075).opacity(0.76),
                isLight: false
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
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(chrome.tint)
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(chrome.stroke, lineWidth: 0.85)
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: chrome.shadow.opacity(0.55), radius: 14, y: 8)
    }
}

struct FrostedGlassCard: ViewModifier {
    var radius: CGFloat = 14
    var isLight: Bool = false

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(isLight ? Color.black.opacity(0.04) : Color.white.opacity(0.05))
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        isLight ? Color.black.opacity(0.09) : Color.white.opacity(0.11),
                        lineWidth: 0.8
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

extension View {
    func glassCard(_ chrome: Chrome, radius: CGFloat = 28) -> some View {
        modifier(GlassCard(chrome: chrome, radius: radius))
    }

    func frostedGlassCard(radius: CGFloat = 14, isLight: Bool = false) -> some View {
        modifier(FrostedGlassCard(radius: radius, isLight: isLight))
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
