import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Exact Apple-style design tokens ported 1:1 from the production web app's
/// `apps/web/src/app/globals.css` (Light + Dark adaptive, ≥ 4.5:1 contrast).
public enum NoorTheme {
    // MARK: - Core Adaptive Surfaces
    /// `--bg`: #F2F2F7 (light) / #000000 (dark)
    public static let groupedBackground = adaptive(light: 0xF2F2F7, dark: 0x000000)
    /// `--surface`: #FFFFFF (light) / #1C1C1E (dark)
    public static let cardBackground = adaptive(light: 0xFFFFFF, dark: 0x1C1C1E)
    /// `--surface-2`: #E5E5EA (light) / #2C2C2E (dark)
    public static let surfaceSecondary = adaptive(light: 0xE5E5EA, dark: 0x2C2C2E)
    /// `--line`: #D8D8DC (light) / #38383A (dark)
    public static let line = adaptive(light: 0xD8D8DC, dark: 0x38383A)
    /// `--hero-tint`: #E6EDEB (light) / #000000 (dark)
    public static let heroTint = adaptive(light: 0xE6EDEB, dark: 0x000000)

    // MARK: - Text & Brand Accents
    /// `--text`: #1D1D1F (light) / #F5F5F7 (dark)
    public static let text = adaptive(light: 0x1D1D1F, dark: 0xF5F5F7)
    /// `--muted`: #5C5C61 (light) / #A1A1A6 (dark)
    public static let muted = adaptive(light: 0x5C5C61, dark: 0xA1A1A6)
    /// `--accent`: #00704E (light) / #4CD7A6 (dark)
    public static let accent = adaptive(light: 0x00704E, dark: 0x4CD7A6)
    /// `--on-accent`: #FFFFFF (light) / #00261A (dark)
    public static let onAccent = adaptive(light: 0xFFFFFF, dark: 0x00261A)
    /// `--tint`: #E0F2EB (light) / #12312A (dark)
    public static let subtleTint = adaptive(light: 0xE0F2EB, dark: 0x12312A)
    /// `--gold`: #7A5C0B (light) / #E7CB86 (dark)
    public static let gold = adaptive(light: 0x7A5C0B, dark: 0xE7CB86)

    // MARK: - Semantic Status
    /// `--ok`: #00704E (light) / #4CD7A6 (dark)
    public static let ok = adaptive(light: 0x00704E, dark: 0x4CD7A6)
    /// `--bad`: #B3261E (light) / #FF7A72 (dark)
    public static let bad = adaptive(light: 0xB3261E, dark: 0xFF7A72)
    /// `--warn`: #8A5200 (light) / #FFB340 (dark)
    public static let warn = adaptive(light: 0x8A5200, dark: 0xFFB340)

    // MARK: - Pastel Card Palette (web hero / Ramadan / feature cards)
    public static let pastelBase = adaptive(light: 0xEEF5F2, dark: 0x0F1C19)
    public static let pastelA = adaptive(light: 0xA6EBCD, dark: 0x12443A)
    public static let pastelB = adaptive(light: 0xB4DAFA, dark: 0x132F45)
    public static let pastelC = adaptive(light: 0xFBD2AC, dark: 0x3A2A1C)
    public static let pastelD = adaptive(light: 0xDCD0F8, dark: 0x2A2342)

    // MARK: - Legacy Aliases (mapped cleanly to web tokens)
    public static let green = adaptive(light: 0x2F9A74, dark: 0x4CD7A6)
    public static let blue = adaptive(light: 0x00704E, dark: 0x3AA982)

    /// Web uses calm solid emerald (`--accent`) rather than loud neon gradients.
    public static var brandGradient: LinearGradient {
        LinearGradient(colors: [accent, accent], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Subtle web pastel card wash (`--pastel-base` + `--pastel-a` + `--pastel-b`).
    public static var pastelWash: LinearGradient {
        LinearGradient(
            colors: [pastelBase, pastelA.opacity(0.35), pastelB.opacity(0.28)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        #if canImport(UIKit)
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
        #else
        Color(
            red: Double((light >> 16) & 0xFF) / 255,
            green: Double((light >> 8) & 0xFF) / 255,
            blue: Double(light & 0xFF) / 255
        )
        #endif
    }
}
