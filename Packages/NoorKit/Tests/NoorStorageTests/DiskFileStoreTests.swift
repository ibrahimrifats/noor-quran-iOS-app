import Foundation
import Testing
@testable import NoorStorage

struct DiskFileStoreTests {
    let store: DiskFileStore

    init() {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        store = DiskFileStore(root: root)
    }

    @Test func writesAndReadsBackWithEtag() async throws {
        try await store.write("arabic/1.json", data: Data([1, 2, 3]), etag: "\"abc\"")
        let file = try #require(try await store.read("arabic/1.json"))
        #expect(file.data == Data([1, 2, 3]))
        #expect(file.etag == "\"abc\"")
    }

    @Test func markFreshRestartsTheDateAndKeepsBytesAndEtag() async throws {
        try await store.write("arabic/1.json", data: Data([1, 2, 3]), etag: "\"abc\"")
        let before = try #require(try await store.read("arabic/1.json"))
        try await Task.sleep(for: .milliseconds(20))
        try await store.markFresh("arabic/1.json")
        let after = try #require(try await store.read("arabic/1.json"))
        #expect(after.data == before.data)
        #expect(after.etag == "\"abc\"")
        #expect(after.savedAt > before.savedAt)
    }

    @Test func missingFileIsNil() async throws {
        #expect(try await store.read("arabic/2.json") == nil)
    }

    @Test func refusesPathTraversal() async {
        await #expect(throws: StorageError.self) {
            try await store.write("../outside.json", data: Data([1]), etag: nil)
        }
    }

    @Test func refusesAbsolutePaths() async {
        await #expect(throws: StorageError.self) {
            _ = try await store.read("/etc/hosts")
        }
    }
}
