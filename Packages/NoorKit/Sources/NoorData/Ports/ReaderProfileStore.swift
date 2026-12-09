import NoorModel

/// Keeps what the reader shared in onboarding, on the device only (INVARIANTS #4).
public protocol ReaderProfileStore: Sendable {
    func current() async -> ReaderProfile
    func save(_ profile: ReaderProfile) async
}
