import Foundation

/// The static Quran files ("arabic/1.json", "translations/{id}/{n}.json").
/// Reader adapters build on this protocol, so they don't care whether the
/// bytes come from the cache, the site or Supabase Storage.
public protocol QuranDataFiles: Sendable {
    /// Throws `DataUnavailable` when no copy can be found online or on the device.
    func get(_ path: String) async throws -> Data
}

public struct DataUnavailable: Error, Equatable {
    public let path: String

    public init(path: String) {
        self.path = path
    }
}
