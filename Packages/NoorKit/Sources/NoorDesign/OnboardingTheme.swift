import SwiftUI

/// Tokens of the onboarding design (Noor store screenshots, 390×844).
/// Light values are the design's; dark values keep the same roles at ≥ 4.5:1.
public enum OnboardingTheme {
    public static let background = NoorTheme.adaptive(light: 0xFFFFFF, dark: 0x0A1114)
    public static let ink = NoorTheme.adaptive(light: 0x0B1F2A, dark: 0xF1F5F6)
    public static let secondary = NoorTheme.adaptive(light: 0x52646C, dark: 0xA3B3BA)
    public static let noteText = NoorTheme.adaptive(light: 0x3D4F57, dark: 0xB9C6CC)
    public static let surface = NoorTheme.adaptive(light: 0xF4F7F8, dark: 0x172126)
    public static let hairline = NoorTheme.adaptive(light: 0xE3E8EB, dark: 0x27333A)
    public static let ring = NoorTheme.adaptive(light: 0xC4CED3, dark: 0x56656C)
    public static let track = NoorTheme.adaptive(light: 0xE6ECEE, dark: 0x24313A)
    public static let accent = NoorTheme.adaptive(light: 0x087F78, dark: 0x5FE0CF)
    public static let selectedBorder = NoorTheme.adaptive(light: 0x0FA89D, dark: 0x2FD1C2)
    public static let selectedFill = NoorTheme.adaptive(light: 0xEEFAF8, dark: 0x0E2C29)
    public static let primary = NoorTheme.adaptive(light: 0x04293A, dark: 0xE6F4F1)
    public static let onPrimary = NoorTheme.adaptive(light: 0xFFFFFF, dark: 0x04293A)
    public static let appleFill = NoorTheme.adaptive(light: 0x000000, dark: 0xFFFFFF)
    public static let onAppleFill = NoorTheme.adaptive(light: 0xFFFFFF, dark: 0x000000)

    /// The brand gradient: #25FA9B → #12E8D0 → #24B3FE at 135°.
    public static let brandColors: [Color] = [
        Color(red: 0x25 / 255, green: 0xFA / 255, blue: 0x9B / 255),
        Color(red: 0x12 / 255, green: 0xE8 / 255, blue: 0xD0 / 255),
        Color(red: 0x24 / 255, green: 0xB3 / 255, blue: 0xFE / 255),
    ]

    public static var brandGradient: LinearGradient {
        LinearGradient(colors: brandColors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// The soft mint-to-sky card behind the notification and sync illustrations.
    public static var pastelCard: LinearGradient {
        LinearGradient(
            colors: [
                NoorTheme.adaptive(light: 0xD9FCEB, dark: 0x0F2A22),
                NoorTheme.adaptive(light: 0xCFF6F3, dark: 0x0E2A2A),
                NoorTheme.adaptive(light: 0xD6EEFF, dark: 0x0F2233),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// The radial glow at the top of every screen.
    public static func glow(strong: Bool) -> RadialGradient {
        RadialGradient(
            colors: [
                brandColors[0].opacity(strong ? 0.28 : 0.16),
                brandColors[2].opacity(strong ? 0.08 : 0.06),
                .clear,
            ],
            center: .center,
            startRadius: 0,
            endRadius: strong ? 330 : 180
        )
    }
}

/// The 56-pt filled button used at the bottom of each step.
public struct OnboardingPrimaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        OnboardingButtonBody(configuration: configuration, fill: OnboardingTheme.primary, text: OnboardingTheme.onPrimary)
    }
}

/// "Continue with Apple": black on light, white on dark (Apple's HIG).
public struct AppleSignInButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        OnboardingButtonBody(configuration: configuration, fill: OnboardingTheme.appleFill, text: OnboardingTheme.onAppleFill)
    }
}

/// Outlined 56-pt button (Google).
public struct OnboardingOutlineButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(OnboardingTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(OnboardingTheme.ring, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// The quiet 44-pt text button under the main one ("Not now", "Go to Home").
public struct OnboardingTextButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(OnboardingTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

private struct OnboardingButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let fill: Color
    let text: Color
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(text)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.45)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
