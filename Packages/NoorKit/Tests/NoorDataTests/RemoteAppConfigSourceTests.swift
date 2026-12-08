import Foundation
import Testing
import NoorModel
import NoorStorage
@testable import NoorData

struct RemoteAppConfigSourceTests {
    let url = "https://site.test/quran/app-config.json"

    func source(_ http: FakeHTTPClient, supabaseURL: String = "https://abc.supabase.co") throws -> RemoteAppConfigSource {
        RemoteAppConfigSource(url: url, supabaseURL: supabaseURL, http: http, cache: InMemoryFileStore(), bundledJSON: try Fixture.data("app-config.json"))
    }

    @Test func startsFromTheBundledCopyAndResolvesStorage() async throws {
        let config = try await source(FakeHTTPClient()).current()
        #expect(config.dataBaseURLs.first == "https://abc.supabase.co/storage/v1/object/public/quran")
        #expect(config.audio.sources.first?.hasPrefix("https://everyayah.com/") == true)
    }

    @Test func withoutSupabaseTheSiteCopyIsUsedAlone() async throws {
        let config = try await source(FakeHTTPClient(), supabaseURL: "").current()
        #expect(config.dataBaseURLs == ["https://learnquranwithai.org/quran"])
    }

    @Test func aBrokenDownloadKeepsTheCurrentConfig() async throws {
        let source = try source(FakeHTTPClient([url: .ok(body: Data("{not json".utf8), etag: nil)]))
        let before = await source.current()
        #expect(await source.refresh() == before)
    }

    @Test func featuresMissingFromTheFileAreOn() async throws {
        let json = """
        {"contractVersion":1,"data":{"baseUrls":["https://a.test"]},"api":{"baseUrl":"https://a.test"},
         "audio":{"reciter":"r","sources":["https://b.test"],"startTimeoutMs":8000},
         "minAppVersion":{"ios":"1.0.0","android":"1.0.0"},"features":{"tafseer":false}}
        """
        let config = try await source(FakeHTTPClient([url: .ok(body: Data(json.utf8), etag: nil)])).refresh()
        #expect(config.isEnabled(.tafseer) == false)
        #expect(config.isEnabled(.verseCards) == true)
    }
}
