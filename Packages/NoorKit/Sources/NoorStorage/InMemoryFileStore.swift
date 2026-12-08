import Foundation

/// A `FileStore` in memory, for tests and previews.
public actor InMemoryFileStore: FileStore {
    private var files: [String: StoredFile] = [:]
    private let now: @Sendable () -> Date

    public init(now: @escaping @Sendable () -> Date = { Date(timeIntervalSince1970: 0) }) {
        self.now = now
    }

    public func read(_ path: String) async throws -> StoredFile? {
        files[try SafePath.check(path)]
    }

    public func write(_ path: String, data: Data, etag: String?) async throws {
        files[try SafePath.check(path)] = StoredFile(data: data, etag: etag, savedAt: now())
    }

    public func delete(_ path: String) async throws {
        files[path] = nil
    }

    public func sizeBytes() async throws -> Int {
        files.values.reduce(0) { $0 + $1.data.count }
    }
}
