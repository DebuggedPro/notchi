import AppKit
import SwiftUI

/// Liquid Glass surface flavor when appearance is `.liquidGlass`.
/// Persisted via `@AppStorage("notchi.glassStyle")` — Clear iOS Glass is the default.
enum GlassStyle: String, CaseIterable, Identifiable {
    case clear
    case obsidian

    static let storageKey = "notchi.glassStyle"
    static let defaultRawValue = GlassStyle.clear.rawValue

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clear: return "Clear iOS Glass"
        case .obsidian: return "Obsidian"
        }
    }

    init(rawStored: String?) {
        switch rawStored {
        case GlassStyle.obsidian.rawValue: self = .obsidian
        default: self = .clear
        }
    }
}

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
    /// True when Clear iOS Liquid Glass needs a soft ink shadow for wallpaper contrast.
    var needsLegibilityShadow: Bool
    /// Active tab / segmented control capsule fill.
    var activePillFill: Color
    /// Specular rim strength for the active clear-glass pill.
    var activePillRim: Color

    static func forAppearance(
        _ appearance: AppearanceKind,
        lightWallpaper: Bool = false,
        glassStyle: GlassStyle = .clear
    ) -> Chrome {
        if lightWallpaper && appearance != .matteBlack {
            return Chrome(
                ink: .black.opacity(0.88),
                secondary: .black.opacity(0.55),
                tint: Color.black.opacity(0.04),
                useMaterial: true,
                stroke: Color.black.opacity(0.09),
                shadow: .black.opacity(0.14),
                panelFill: Color.white.opacity(0.62),
                isLight: true,
                needsLegibilityShadow: false,
                activePillFill: Color.black.opacity(0.10),
                activePillRim: Color.black.opacity(0.18)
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
                isLight: false,
                needsLegibilityShadow: false,
                activePillFill: Color.white.opacity(0.16),
                activePillRim: Color.white.opacity(0.22)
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
                isLight: true,
                needsLegibilityShadow: false,
                activePillFill: Color.black.opacity(0.10),
                activePillRim: Color.black.opacity(0.18)
            )
        case .liquidGlass:
            switch glassStyle {
            case .clear:
                // Crystal-clear Apple Liquid Glass — light-touch veil over hudWindow so wallpaper refracts through.
                return Chrome(
                    ink: .white,
                    secondary: .white.opacity(0.78),
                    tint: Color.white.opacity(0.07),
                    useMaterial: true,
                    stroke: Color.white.opacity(0.28),
                    shadow: .black.opacity(0.22),
                    panelFill: Color(white: 0.08).opacity(0.24),
                    isLight: false,
                    needsLegibilityShadow: true,
                    activePillFill: Color.white.opacity(0.20),
                    activePillRim: Color.white.opacity(0.42)
                )
            case .obsidian:
                return Chrome(
                    ink: .white,
                    secondary: .white.opacity(0.74),
                    tint: Color.white.opacity(0.05),
                    useMaterial: true,
                    stroke: Color.white.opacity(0.11),
                    shadow: .black.opacity(0.28),
                    // Deep neutral obsidian — optional legacy solid glass tint over hudWindow material.
                    panelFill: Color(red: 0.055, green: 0.06, blue: 0.075).opacity(0.76),
                    isLight: false,
                    needsLegibilityShadow: false,
                    activePillFill: Color.white.opacity(0.16),
                    activePillRim: Color.white.opacity(0.22)
                )
            }
        }
    }

    /// Top → mid → bottom crystal sheen for Clear iOS Glass (subtle refraction plane).
    var crystalSheen: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: Color.white.opacity(isClearCrystal ? 0.18 : 0.06), location: 0),
                .init(color: Color.white.opacity(isClearCrystal ? 0.03 : 0.02), location: 0.48),
                .init(color: Color.white.opacity(isClearCrystal ? 0.08 : 0.04), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Specular outer rim — bright top-left catch, cool ice sides, soft bottom light.
    var specularRim: LinearGradient {
        if isClearCrystal {
            return LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(0.48), location: 0),
                    .init(color: Color(red: 0.72, green: 0.92, blue: 1.0).opacity(0.24), location: 0.42),
                    .init(color: Color.white.opacity(0.18), location: 1)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [stroke, stroke.opacity(0.85)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    var isClearCrystal: Bool {
        useMaterial && needsLegibilityShadow && !isLight
    }
}

/// Native macOS Liquid Glass backdrop via NSVisualEffectView (macOS 14+ SDK safe).
struct LiquidGlassBackdrop: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    /// Clear glass stays calm; emphasized materials read as frosted/opaque HUD chrome.
    var isEmphasized: Bool = false

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = isEmphasized
        view.wantsLayer = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
        nsView.isEmphasized = isEmphasized
    }
}

// MARK: - Native / fallback Liquid Glass surface

/// Applies Apple's native `.glassEffect(.clear)` on macOS 26+ (Swift 6.2+), else clear translucent stack.
struct NotchLiquidGlassSurface<S: Shape>: View {
    var chrome: Chrome
    var glassStyle: GlassStyle
    var shape: S

    var body: some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *), chrome.useMaterial, glassStyle == .clear {
            Color.clear
                .glassEffect(.clear, in: shape)
        } else {
            fallbackSurface
        }
        #else
        fallbackSurface
        #endif
    }

    private var fallbackSurface: some View {
        ZStack {
            if chrome.useMaterial {
                LiquidGlassBackdrop(
                    material: .hudWindow,
                    blendingMode: .behindWindow,
                    isEmphasized: glassStyle == .obsidian || chrome.isLight
                )
            }
            chrome.panelFill
            if chrome.isClearCrystal || (chrome.useMaterial && glassStyle == .clear) {
                chrome.crystalSheen
                    .allowsHitTesting(false)
            }
        }
        .clipShape(shape)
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
    /// Clear iOS frosted inner cards (default for notch dashboard).
    var clearCrystal: Bool = true

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fillColor)
                    .overlay {
                        if clearCrystal && !isLight {
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.10),
                                    Color.white.opacity(0.02),
                                    Color.clear
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                            .allowsHitTesting(false)
                        }
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: borderColors,
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.8
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    private var fillColor: Color {
        if isLight { return Color.black.opacity(0.04) }
        return clearCrystal ? Color.white.opacity(0.07) : Color.white.opacity(0.05)
    }

    private var borderColors: [Color] {
        if isLight {
            return [Color.black.opacity(0.09), Color.black.opacity(0.09)]
        }
        if clearCrystal {
            return [Color.white.opacity(0.18), Color.white.opacity(0.08)]
        }
        return [Color.white.opacity(0.11), Color.white.opacity(0.11)]
    }
}

extension View {
    func glassCard(_ chrome: Chrome, radius: CGFloat = 28) -> some View {
        modifier(GlassCard(chrome: chrome, radius: radius))
    }

    func frostedGlassCard(radius: CGFloat = 14, isLight: Bool = false, clearCrystal: Bool = true) -> some View {
        modifier(FrostedGlassCard(radius: radius, isLight: isLight, clearCrystal: clearCrystal))
    }

    /// Soft ink halo so white labels stay sharp over bright wallpapers through clear glass.
    func clearGlassLegibility(_ enabled: Bool) -> some View {
        shadow(color: .black.opacity(enabled ? 0.45 : 0), radius: 1.5, y: 0.5)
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

// MARK: - Interactive action pills (Switch / Quit / Focus)

enum InteractiveActionTone: Equatable {
    case focus   // Switch / Focus — cool cyan → indigo
    case danger  // Quit — warm crimson → amber
    case accent  // Connect / Join
    case success // Closed ✓

    var rimColors: [Color] {
        switch self {
        case .focus:
            return [Color.cyan, Color.indigo, Color.cyan.opacity(0.85), Color.cyan]
        case .danger:
            return [Color.red, Color.orange, Color.red.opacity(0.9), Color.red]
        case .accent:
            return [Color.accentColor, Color.cyan.opacity(0.85), Color.accentColor]
        case .success:
            return [Color.green, Color.mint, Color.green]
        }
    }

    var glow: Color {
        switch self {
        case .focus: return Color.cyan
        case .danger: return Color.orange
        case .accent: return Color.accentColor
        case .success: return Color.green
        }
    }

    var fillLift: Color {
        switch self {
        case .focus: return Color.cyan.opacity(0.22)
        case .danger: return Color.red.opacity(0.18)
        case .accent: return Color.accentColor.opacity(0.95)
        case .success: return Color.green.opacity(0.22)
        }
    }

    var idleFill: Color {
        switch self {
        case .focus: return Color.white.opacity(0.12)
        case .danger: return Color.white.opacity(0.08)
        case .accent: return Color.accentColor.opacity(0.85)
        case .success: return Color.green.opacity(0.22)
        }
    }

    var labelColor: Color {
        switch self {
        case .accent: return .white
        case .danger: return Color.white.opacity(0.72)
        case .success: return Color.green.opacity(0.95)
        case .focus: return Color.white.opacity(0.88)
        }
    }
}

/// Nested-safe pointing-hand cursor for notch action controls.
@MainActor
enum NotchPointerCursor {
    private static var depth = 0

    static func enter() {
        if depth == 0 {
            NSCursor.pointingHand.push()
        }
        depth += 1
    }

    static func exit() {
        guard depth > 0 else {
            NSCursor.arrow.set()
            return
        }
        depth -= 1
        if depth == 0 {
            NSCursor.pop()
        }
    }

    static func reset() {
        while depth > 0 {
            NSCursor.pop()
            depth -= 1
        }
        NSCursor.arrow.set()
    }
}

struct NotchPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.11), value: configuration.isPressed)
    }
}

/// Luminous hover rim + soft halo used by action pills and focus tiles.
struct LuminousHoverChrome: ViewModifier {
    var tone: InteractiveActionTone
    var hovering: Bool
    var enabled: Bool
    var cornerRadius: CGFloat
    var shape: ChromeShape

    enum ChromeShape {
        case capsule
        case rounded
    }

    func body(content: Content) -> some View {
        content
            .overlay {
                if hovering && enabled {
                    TimelineView(.animation(minimumInterval: 1.0 / 28.0, paused: false)) { timeline in
                        let t = timeline.date.timeIntervalSinceReferenceDate
                        let angle = (t.truncatingRemainder(dividingBy: 1.8) / 1.8) * 360
                        rim(angle: angle)
                            .shadow(color: tone.glow.opacity(0.55), radius: 5, y: 0)
                            .shadow(color: tone.glow.opacity(0.28), radius: 10, y: 0)
                    }
                    .allowsHitTesting(false)
                    .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.16), value: hovering)
    }

    @ViewBuilder
    private func rim(angle: Double) -> some View {
        let gradient = AngularGradient(
            colors: tone.rimColors,
            center: .center,
            angle: .degrees(angle)
        )
        switch shape {
        case .capsule:
            Capsule().strokeBorder(gradient, lineWidth: 1.35)
        case .rounded:
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(gradient, lineWidth: 1.35)
        }
    }
}

extension View {
    func luminousHoverChrome(
        tone: InteractiveActionTone,
        hovering: Bool,
        enabled: Bool = true,
        cornerRadius: CGFloat = 10,
        shape: LuminousHoverChrome.ChromeShape = .capsule
    ) -> some View {
        modifier(LuminousHoverChrome(
            tone: tone,
            hovering: hovering,
            enabled: enabled,
            cornerRadius: cornerRadius,
            shape: shape
        ))
    }

    /// Pointing-hand cursor that always resets when leaving or when disabled.
    func notchPointingHand(enabled: Bool = true) -> some View {
        modifier(NotchPointingHandModifier(enabled: enabled))
    }
}

private struct NotchPointingHandModifier: ViewModifier {
    var enabled: Bool
    @State private var holding = false

    func body(content: Content) -> some View {
        content
            .onHover { inside in
                syncCursor(inside: inside)
            }
            .onChange(of: enabled) { _, isEnabled in
                if !isEnabled, holding {
                    NotchPointerCursor.exit()
                    holding = false
                }
            }
            .onDisappear {
                if holding {
                    NotchPointerCursor.exit()
                    holding = false
                }
            }
    }

    private func syncCursor(inside: Bool) {
        if inside && enabled {
            if !holding {
                NotchPointerCursor.enter()
                holding = true
            }
        } else if holding {
            NotchPointerCursor.exit()
            holding = false
        }
    }
}

/// Reusable Switch / Quit / Connect pill with lightning hover rim + pointing hand.
struct InteractiveActionPill: View {
    var title: String
    var tone: InteractiveActionTone
    var compact: Bool = true
    var isDisabled: Bool = false
    var action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: compact ? 9 : 11, weight: .bold))
                .foregroundStyle(isDisabled ? tone.labelColor.opacity(0.35) : tone.labelColor)
                .padding(.horizontal, compact ? 7 : 10)
                .padding(.vertical, compact ? 4 : 5)
                .background(
                    Capsule()
                        .fill(hovering && !isDisabled ? tone.fillLift : tone.idleFill)
                )
                .luminousHoverChrome(tone: tone, hovering: hovering, enabled: !isDisabled, shape: .capsule)
        }
        .buttonStyle(NotchPressButtonStyle())
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.55 : 1)
        .onHover { inside in
            hovering = inside && !isDisabled
        }
        .notchPointingHand(enabled: !isDisabled)
        .help(title)
    }
}

/// Compact inline progress / status pill replacing Switch+Quit while a row is in-flight.
struct AppRowProgressPill: View {
    var label: String
    var progress: Double?
    var tone: InteractiveActionTone
    var showsSpinner: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                if tone == .success {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(tone.glow)
                } else if showsSpinner {
                    ProgressView()
                        .controlSize(.mini)
                        .scaleEffect(0.65)
                        .tint(tone.glow)
                }
                Text(label)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(tone.labelColor)
                    .lineLimit(1)
            }
            if let progress {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.1))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: tone.rimColors,
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(3, proxy.size.width * CGFloat(min(1, max(0, progress)))))
                    }
                }
                .frame(height: 2.5)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .frame(minWidth: 88, alignment: .leading)
        .background(
            Capsule()
                .fill(tone.fillLift.opacity(0.55))
                .overlay(Capsule().strokeBorder(tone.glow.opacity(0.35), lineWidth: 0.8))
        )
    }
}

typealias NotchButtonStyle = NotchPressButtonStyle

/// Header Focus moon toggle with luminous cyan/indigo hover.
struct FocusTogglePill: View {
    var isOn: Bool
    var action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: isOn ? "moon.fill" : "moon")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isOn ? Color.indigo.opacity(0.95) : .white.opacity(0.65))
                .frame(width: 24, height: 22)
                .background(
                    Capsule().fill(
                        hovering
                            ? InteractiveActionTone.focus.fillLift
                            : Color.white.opacity(isOn ? 0.18 : 0.08)
                    )
                )
                .luminousHoverChrome(tone: .focus, hovering: hovering, enabled: true, shape: .capsule)
        }
        .buttonStyle(NotchPressButtonStyle())
        .onHover { hovering = $0 }
        .notchPointingHand(enabled: true)
        .help("Toggle Focus")
    }
}
