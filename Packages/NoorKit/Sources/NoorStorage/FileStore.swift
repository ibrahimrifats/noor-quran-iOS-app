import Foundation

/// Bytes on the device, by relative path ("arabic/1.json"). Adapters depend
/// on this protocol; tests use `InMemoryFileStore`.
public protocol FileStore: Sendable {
    /// nil when the file isn't stored.
    func read(_ path: String) async throws -> StoredFile?
    /// Atomic: a reader sees the old file or the new one, never half of it.
    func write(_ path: String, data: Data, etag: String?) async throws
    func delete(_ path: String) async throws
    /// Total size of everything stored, for Settings ("Downloads: 120 MB").
    func sizeBytes() async throws -> Int
    /// Marks a stored file as just checked (a 304 said it is unchanged), so
    /// `savedAt` restarts without rewriting the bytes.
    func markFresh(_ path: String) async throws
}

extension FileStore {
    /// Fallback for stores that can't touch a date: rewrite the same bytes.
    public func markFresh(_ path: String) async throws {
        guard let stored = try await read(path) else { return }
        try await write(path, data: stored.data, etag: stored.etag)
    }
}

public struct StoredFile: Equatable, Sendable {
    public let data: Data
    public let etag: String?
    public let savedAt: Date

    public init(data: Data, etag: String?, savedAt: Date) {
        self.data = data
        self.etag = etag
        self.savedAt = savedAt
    }
}

/// The two kinds of storage (docs/architecture.md, "Data and offline"):
/// `cache` can be rebuilt from the network and iOS may purge it;
/// `downloads` is what the reader chose to keep (translations, tafseer, audio)
/// and an app update must never delete it (web INVARIANTS #8).
public struct StorageAreas: Sendable {
    public let cache: any FileStore
    public let downloads: any FileStore

    public init(cache: any FileStore, downloads: any FileStore) {
        self.cache = cache
        self.downloads = downloads
    }
}

public enum StorageError: Error, Equatable {
    case unsafePath(String)
}
