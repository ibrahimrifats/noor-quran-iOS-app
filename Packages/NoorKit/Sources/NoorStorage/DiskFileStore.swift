import Foundation

/// `FileStore` in a folder (the app passes Caches/noor-data or
/// Application Support/noor-downloads). Writes are atomic (`.atomic` writes to
/// a temp file and renames), so a crash or a full disk never leaves a
/// half-written JSON file behind. The ETag sits next to the file as "{name}.etag".
public struct DiskFileStore: FileStore {
    private let root: URL

    public init(root: URL) {
        self.root = root
    }

    public func read(_ path: String) async throws -> StoredFile? {
        let url = try fileURL(path)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let data = try Data(contentsOf: url)
        let etag = try? String(contentsOf: etagURL(url), encoding: .utf8)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let savedAt = attributes[.modificationDate] as? Date ?? .distantPast
        return StoredFile(data: data, etag: etag, savedAt: savedAt)
    }

    public func write(_ path: String, data: Data, etag: String?) async throws {
        let url = try fileURL(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic])
        if let etag {
            try Data(etag.utf8).write(to: etagURL(url), options: [.atomic])
        } else {
            try? FileManager.default.removeItem(at: etagURL(url))
        }
    }

    /// One metadata write instead of rewriting a ~100 KB file.
    public func markFresh(_ path: String) async throws {
        let url = try fileURL(path)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: url.path)
    }

    public func delete(_ path: String) async throws {
        let url = try fileURL(path)
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.removeItem(at: etagURL(url))
    }

    public func sizeBytes() async throws -> Int {
        Self.directorySize(at: root)
    }

    private static func directorySize(at root: URL) -> Int {
        guard let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        var total = 0
        for case let url as URL in files {
            total += (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        }
        return total
    }

    private func fileURL(_ path: String) throws -> URL {
        root.appendingPathComponent(try SafePath.check(path), isDirectory: false)
    }

    private func etagURL(_ url: URL) -> URL {
        url.deletingLastPathComponent().appendingPathComponent(url.lastPathComponent + ".etag")
    }
}
