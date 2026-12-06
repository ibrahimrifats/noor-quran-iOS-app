import Foundation

/// What the UI needs from the surah list. Views depend on this protocol, never on where the
/// data comes from (bundled JSON, the web app's CDN, a database). Mirrors the web app's port.
protocol SurahCatalog: Sendable {
    func list() async -> [Surah]

    /// Returns nil when the number is outside 1...114.
    func find(number: Int) async -> Surah?
}
