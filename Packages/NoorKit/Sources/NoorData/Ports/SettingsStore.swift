import NoorModel

/// Persists `ReaderSettings` on the device only (INVARIANTS #4: privacy).
public protocol SettingsStore: Sendable {
    func current() async -> ReaderSettings
    func update(_ change: @Sendable (inout ReaderSettings) -> Void) async
    func changes() -> AsyncStream<ReaderSettings>
}
