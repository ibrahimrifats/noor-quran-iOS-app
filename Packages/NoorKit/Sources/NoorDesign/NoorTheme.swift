import SwiftUI

/// Brand colours from the logo's gradient (green to sky blue) paired with
/// Apple HIG semantic surfaces so Light and Dark Mode adapt automatically.
public enum NoorTheme {
    public static let green = Color(red: 0x1F / 255, green: 0xE5 / 255, blue: 0x9A / 255)
    public static let blue = Color(red: 0x22 / 255, green: 0xB4 / 255, blue: 0xFF / 255)
    public static let accent = Color(red: 0x00 / 255, green: 0xA8 / 255, blue: 0x77 / 255)

    public static var brandGradient: LinearGradient {
        LinearGradient(colors: [green, blue], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    public static var subtleTint: Color {
        accent.opacity(0.12)
    }

    public static var groupedBackground: Color {
        #if canImport(UIKit)
        Color(uiColor: .systemGroupedBackground)
        #else
        Color.gray.opacity(0.08)
        #endif
    }

    public static var cardBackground: Color {
        #if canImport(UIKit)
        Color(uiColor: .secondarySystemGroupedBackground)
        #else
        Color.white
        #endif
    }
}
