import SwiftUI

/// Spacing, radii, elevation, and type steps. Views reach metrics only through here.
enum ShuttleChrome {
    /// Base unit is 8pt. Every gap is a multiple of it.
    static let unit: CGFloat = 8
    static func steps(_ count: CGFloat) -> CGFloat { unit * count }

    /// Cards, sheets, and primary surfaces.
    static let cardRadius: CGFloat = 32
    /// Chips, badges, and small controls.
    static let chipRadius: CGFloat = 16

    static let shadowRadius: CGFloat = 16
    static let shadowY: CGFloat = 8
    static let fade: TimeInterval = 0.18

    static func shadowColor() -> Color {
        Color.black.opacity(0.45)
    }

    enum Step {
        case hero
        case title
        case body
        case label
        case caption
        case micro
    }

    static func font(_ step: Step) -> Font {
        switch step {
        case .hero:
            return Font.custom(DesignTokens.fontFamily, size: 48, relativeTo: .largeTitle).monospacedDigit()
        case .title:
            return Font.custom(DesignTokens.fontFamily, size: 28, relativeTo: .title).monospacedDigit()
        case .body:
            return .body
        case .label:
            return Font.custom(DesignTokens.fontFamily, size: 13, relativeTo: .headline)
        case .caption:
            return Font.custom(DesignTokens.fontFamily, size: 12, relativeTo: .caption)
        case .micro:
            return Font.custom(DesignTokens.fontFamily, size: 10, relativeTo: .caption2)
        }
    }
}

extension View {
    func shuttleElevation() -> some View {
        shadow(
            color: ShuttleChrome.shadowColor(),
            radius: ShuttleChrome.shadowRadius,
            x: 0,
            y: ShuttleChrome.shadowY
        )
    }

    func shuttleCard() -> some View {
        background(DesignTokens.surface, in: RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous))
            .shuttleElevation()
    }
}

/// Pressed, disabled, and loading states for every Shuttle button.
struct ShuttleButtonStyle: ButtonStyle {
    var role: Role = .ghost

    enum Role {
        case primary
        case ghost
        case destructive
    }

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(ShuttleChrome.font(.label))
            .textCase(.uppercase)
            .tracking(1.1)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, ShuttleChrome.steps(2))
            .background { fill(pressed: configuration.isPressed) }
            .overlay {
                RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous)
                    .stroke(border, lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1) : 0.38)
            .scaleEffect(!isEnabled || reduceMotion ? 1 : (configuration.isPressed ? 0.985 : 1))
            .animation(reduceMotion ? nil : .easeOut(duration: ShuttleChrome.fade), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch role {
        case .primary: return DesignTokens.ink
        case .ghost: return DesignTokens.ink
        case .destructive: return DesignTokens.ink
        }
    }

    private var border: Color {
        switch role {
        case .primary: return DesignTokens.accent.opacity(0.55)
        case .ghost: return DesignTokens.ink.opacity(0.35)
        case .destructive: return DesignTokens.muted.opacity(0.55)
        }
    }

    @ViewBuilder
    private func fill(pressed: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous)
        switch role {
        case .primary:
            shape.fill(.ultraThinMaterial)
                .overlay(shape.fill(DesignTokens.accent.opacity(pressed ? 0.42 : 0.24)))
        case .ghost:
            shape.fill(DesignTokens.ink.opacity(pressed ? 0.16 : 0.1))
        case .destructive:
            shape.fill(DesignTokens.surface.opacity(pressed ? 0.9 : 1))
        }
    }
}

struct ShuttleChip: View {
    let title: String
    var systemImage: String?
    var selected: Bool = false

    var body: some View {
        HStack(spacing: ShuttleChrome.steps(1)) {
            if let systemImage {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
            }
            Text(title)
                .lineLimit(1)
        }
        .font(ShuttleChrome.font(.caption))
        .textCase(.uppercase)
        .tracking(1.1)
        .foregroundStyle(selected ? DesignTokens.bg : DesignTokens.ink)
        .padding(.horizontal, ShuttleChrome.steps(2))
        .frame(minHeight: 44)
        .background {
            RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous)
                .fill(selected ? DesignTokens.accent : DesignTokens.ink.opacity(0.1))
        }
        .overlay {
            RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous)
                .stroke(selected ? DesignTokens.accent : DesignTokens.ink.opacity(0.35), lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous))
    }
}

enum ShuttleFormat {
    static func count(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func bytes(_ value: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: value)
    }

    static func dayStamp(_ key: Int) -> String {
        BirdDay.label(key)
    }

    static func dayKeyLabel(_ key: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .none
        formatter.usesGroupingSeparator = false
        return formatter.string(from: NSNumber(value: key)) ?? String(key)
    }
}
