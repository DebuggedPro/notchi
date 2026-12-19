import SwiftUI

struct Chrome {
    var ink: Color
    var secondary: Color
    var tint: Color
    var useMaterial: Bool
    var stroke: Color
    var shadow: Color

    static func forAppearance(_ appearance: AppearanceKind, lightWallpaper: Bool = false) -> Chrome {
        if lightWallpaper && appearance != .dark {
            return Chrome(
                ink: .black.opacity(0.88),
                secondary: .black.opacity(0.55),
                tint: .white.opacity(0.42),
                useMaterial: true,
                stroke: .white.opacity(0.55),
                shadow: .black.opacity(0.18)
            )
        }
        switch appearance {
        case .dark:
            return Chrome(
                ink: .white,
                secondary: .white.opacity(0.62),
                tint: .black.opacity(0.94),
                useMaterial: false,
                stroke: .white.opacity(0.08),
                shadow: .black.opacity(0.35)
            )
        case .light:
            return Chrome(
                ink: .black.opacity(0.9),
                secondary: .black.opacity(0.52),
                tint: .white.opacity(0.72),
                useMaterial: true,
                stroke: .white.opacity(0.7),
                shadow: .black.opacity(0.16)
            )
        case .liquidGlass:
            return Chrome(
                ink: .white,
                secondary: .white.opacity(0.74),
                tint: .white.opacity(0.14),
                useMaterial: true,
                stroke: .white.opacity(0.42),
                shadow: .black.opacity(0.28)
            )
        }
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
                    .strokeBorder(chrome.stroke, lineWidth: 0.9)
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: chrome.shadow, radius: 18, y: 10)
    }
}

extension View {
    func glassCard(_ chrome: Chrome, radius: CGFloat = 28) -> some View {
        modifier(GlassCard(chrome: chrome, radius: radius))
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
