/// The app's colour theme, as the web's `Theme` ("light" | "dark",
/// apps/web/src/lib/theme.ts). Raw values match the web so a future sync
/// can share them.
public enum AppAppearance: String, Hashable, Sendable, Codable, CaseIterable {
    case light
    case dark
}
