import NoorModel

/// The server's settings for the app (docs/api/mobile-contract.md §1). Never fails.
public protocol AppConfigSource: Sendable {
    /// The best config available now: last downloaded copy, else the bundled default.
    func current() async -> AppConfig
    /// Downloads a fresh copy when online; keeps the current one on any failure.
    @discardableResult func refresh() async -> AppConfig
}
