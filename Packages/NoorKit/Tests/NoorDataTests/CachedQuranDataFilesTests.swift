import Foundation
import Testing
import NoorNetwork
import NoorStorage
@testable import NoorData

struct CachedQuranDataFilesTests {
    let path = "arabic/1.json"
    let body = Data("{}".utf8)
    let config = FixedConfig(config: testConfig("https://storage.test/quran", "https://site.test/quran"))

    func files(
        _ http: FakeHTTPClient, cache: InMemoryFileStore = InMemoryFileStore(), downloads: InMemoryFileStore = InMemoryFileStore(),
        bundled: (@Sendable (String) -> Data?)? = nil, now: Date = Date(timeIntervalSince1970: 0)
    ) -> CachedQuranDataFiles {
        CachedQuranDataFiles(config: config, http: http, cache: cache, downloads: downloads, bundled: bundled, maxAge: 1, now: { now })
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

    @Test func aFreshCopyNeverTouchesTheNetwork() async throws {
        let cache = InMemoryFileStore()
        try await cache.write(path, data: body, etag: "\"e1\"")
        let http = FakeHTTPClient()
        let sut = files(http, cache: cache, now: Date(timeIntervalSince1970: 0.5))

        #expect(try await sut.get(path) == body)
        await sut.settleRefreshes()
        #expect(await http.requested.isEmpty)
    }

    @Test func aStaleCopyAnswersAtOnceAndRefreshesInTheBackground() async throws {
        let cache = InMemoryFileStore()
        try await cache.write(path, data: body, etag: "\"old\"")
        let newer = Data("{\"v\":2}".utf8)
        let http = FakeHTTPClient(["https://storage.test/quran/arabic/1.json": .ok(body: newer, etag: "\"new\"")])
        let sut = files(http, cache: cache, now: Date(timeIntervalSince1970: 10))

        #expect(try await sut.get(path) == body)
        await sut.settleRefreshes()
        #expect(await http.requested.first?.etag == "\"old\"")
        #expect(try await cache.read(path)?.data == newer)
    }

    @Test func offlineKeepsTheStaleCopy() async throws {
        let cache = InMemoryFileStore()
        try await cache.write(path, data: body, etag: "\"old\"")
        let http = FakeHTTPClient()
        let sut = files(http, cache: cache, now: Date(timeIntervalSince1970: 10))

        #expect(try await sut.get(path) == body)
        await sut.settleRefreshes()
        #expect(try await cache.read(path)?.data == body)
    }

    @Test func aBundledManifestAnswersFirstAndRefreshesInTheBackground() async throws {
        let bundledManifest = Data("{\"bundled\":true}".utf8)
        let served = Data("{\"bundled\":false}".utf8)
        let http = FakeHTTPClient(["https://storage.test/quran/manifest.json": .ok(body: served, etag: nil)])
        let cache = InMemoryFileStore()
        let sut = files(http, cache: cache, bundled: { $0 == "manifest.json" ? bundledManifest : nil })

        #expect(try await sut.get("manifest.json") == bundledManifest)
        await sut.settleRefreshes()
        #expect(try await cache.read("manifest.json")?.data == served)
    }

    @Test func anImmutableBundledFileNeverTouchesTheNetwork() async throws {
        let http = FakeHTTPClient()
        let sut = files(http, bundled: { _ in Data("[]".utf8) })

        #expect(try await sut.get(path) == Data("[]".utf8))
        await sut.settleRefreshes()
        #expect(await http.requested.isEmpty)
    }

    @Test func failsOnlyWithNoCopyAnywhere() async {
        await #expect(throws: DataUnavailable.self) {
            _ = try await files(FakeHTTPClient()).get(path)
        }
    }
}
