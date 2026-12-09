/// Fake model download for previews and tests: no network, no disk.
@MainActor
public final class InMemoryRecitationModelStorage: RecitationModelStorage {
    public private(set) var bytes: Int64
    private let downloadedSize: Int64

    public init(installedBytes: Int64 = 0, downloadedSize: Int64 = 55_000_000) {
        self.bytes = installedBytes
        self.downloadedSize = downloadedSize
    }

    public func installedBytes() async -> Int64 { bytes }

    public func download(progress: @escaping @MainActor (Double) -> Void) async throws {
        progress(0.5)
        bytes = downloadedSize
        progress(1)
    }

    public func remove() async throws {
        bytes = 0
    }
}
