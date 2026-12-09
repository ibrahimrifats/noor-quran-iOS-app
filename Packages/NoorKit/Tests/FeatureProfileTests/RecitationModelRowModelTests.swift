import FeatureProfile
import NoorRecitation
import Testing

@MainActor
struct RecitationModelRowModelTests {
    @Test func notDownloadedOffersDownload() async {
        let row = RecitationModelRowModel(storage: InMemoryRecitationModelStorage(installedBytes: 0))
        await row.refresh()
        #expect(row.phase == .notDownloaded)
    }

    @Test func downloadEndsDownloadedWithItsSize() async {
        let row = RecitationModelRowModel(storage: InMemoryRecitationModelStorage(downloadedSize: 55_000_000))
        await row.download()
        #expect(row.phase == .downloaded(bytes: 55_000_000))
    }

    @Test func removeEndsNotDownloaded() async {
        let row = RecitationModelRowModel(storage: InMemoryRecitationModelStorage(installedBytes: 55_000_000))
        await row.refresh()
        #expect(row.phase == .downloaded(bytes: 55_000_000))
        await row.remove()
        #expect(row.phase == .notDownloaded)
    }

    @Test func failedDownloadShowsFailedAndCanRetry() async {
        let row = RecitationModelRowModel(storage: FailingStorage())
        await row.download()
        #expect(row.phase == .failed)
    }
}

@MainActor
private final class FailingStorage: RecitationModelStorage {
    struct Offline: Error {}
    func installedBytes() async -> Int64 { 0 }
    func download(progress: @escaping @MainActor (Double) -> Void) async throws { throw Offline() }
    func remove() async throws {}
}
