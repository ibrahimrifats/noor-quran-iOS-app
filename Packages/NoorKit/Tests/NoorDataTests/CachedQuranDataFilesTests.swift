import Foundation
import Testing
import NoorNetwork
import NoorStorage
@testable import NoorData

struct CachedQuranDataFilesTests {
    let path = "arabic/1.json"
    let body = Data("{}".utf8)
    let config = FixedConfig(config: testConfig("https://storage.test/quran", "https://site.test/quran"))

    func files(_ http: FakeHTTPClient, cache: InMemoryFileStore = InMemoryFileStore(), downloads: InMemoryFileStore = InMemoryFileStore(), now: Date = Date(timeIntervalSince1970: 0)) -> CachedQuranDataFiles {
        CachedQuranDataFiles(config: config, http: http, cache: cache, downloads: downloads, maxAge: 1, now: { now })
    }

    @Test func triesHostsInOrderAndCachesTheAnswer() async throws {
        let http = FakeHTTPClient(["https://site.test/quran/arabic/1.json": .ok(body: body, etag: "\"e1\"")])
        let cache = InMemoryFileStore()

        #expect(try await files(http, cache: cache).get(path) == body)
        #expect(await http.requested.map(\.url) == ["https://storage.test/quran/arabic/1.json", "https://site.test/quran/arabic/1.json"])
        #expect(try await cache.read(path)?.etag == "\"e1\"")
    }

    @Test func aKeptDownloadNeverTouchesTheNetwork() async throws {
        let http = FakeHTTPClient()
        let downloads = InMemoryFileStore()
        try await downloads.write(path, data: body, etag: nil)

        #expect(try await files(http, downloads: downloads).get(path) == body)
        #expect(await http.requested.isEmpty)
    }

    @Test func offlineFallsBackToAStaleCopy() async throws {
        let cache = InMemoryFileStore()
        try await cache.write(path, data: body, etag: "\"old\"")
        let http = FakeHTTPClient()

        #expect(try await files(http, cache: cache, now: Date(timeIntervalSince1970: 10)).get(path) == body)
        #expect(await http.requested.first?.etag == "\"old\"")
    }

    @Test func failsOnlyWithNoCopyAnywhere() async {
        await #expect(throws: DataUnavailable.self) {
            _ = try await files(FakeHTTPClient()).get(path)
        }
    }
}
