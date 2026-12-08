import Foundation
import Testing
import NoorModel
import NoorNetwork
import NoorStorage
@testable import NoorData

private actor FakeQuranDataFiles: QuranDataFiles {
    private let files: [String: Data]
    private(set) var requested: [String] = []

    init(_ files: [String: Data] = [:]) {
        self.files = files
    }

    func get(_ path: String) async throws -> Data {
        requested.append(path)
        guard let data = files[path] else {
            throw DataUnavailable(path: path)
        }
        return data
    }
}

struct StaticScriptureReaderTests {
    @Test func readsSurah112ByteForByteWithFootnotes() async throws {
        let arabicData = try Fixture.data("arabic/112.json")
        let translationData = try Fixture.data("translations/english_saheeh/112.json")
        let arabicFixture = try Fixture.decode(ArabicSurahDTO.self, "arabic/112.json")
        let translationFixture = try Fixture.decode(TranslationSurahDTO.self, "translations/english_saheeh/112.json")

        let files = FakeQuranDataFiles([
            "arabic/112.json": arabicData,
            "translations/english_saheeh/112.json": translationData,
        ])
        let reader = StaticScriptureReader(files: files)

        let result = try await reader.read(surah: 112, translationId: "english_saheeh")
        let surah = try #require(result)
        #expect(surah.surah == 112)
        #expect(surah.translationId == "english_saheeh")
        #expect(surah.ayat.count == 4)

        for (index, ayah) in surah.ayat.enumerated() {
            #expect(ayah.number == arabicFixture.ayat[index].ayah)
            #expect(ayah.arabic == arabicFixture.ayat[index].text)
            #expect(ayah.translation == translationFixture.ayat[index].text)
            #expect(ayah.footnotes == translationFixture.ayat[index].footnotes)
        }
        #expect(surah.ayat[0].footnotes != nil)
        #expect(surah.ayat[1].footnotes != nil)
        #expect(surah.ayat[2].footnotes == nil)
        #expect(surah.ayat[3].footnotes == nil)
    }

    @Test func unknownTranslationFallsBackToEnglishSaheeh() async throws {
        let files = FakeQuranDataFiles([
            "arabic/112.json": try Fixture.data("arabic/112.json"),
            "translations/english_saheeh/112.json": try Fixture.data("translations/english_saheeh/112.json"),
        ])
        let reader = StaticScriptureReader(files: files)

        let result = try await reader.read(surah: 112, translationId: "unknown_translation")
        let surah = try #require(result)
        #expect(surah.surah == 112)
        #expect(surah.translationId == "english_saheeh")
        #expect(surah.ayat.count == 4)
        #expect(await files.requested.contains("translations/unknown_translation/112.json"))
        #expect(await files.requested.contains("translations/english_saheeh/112.json"))
    }

    @Test func outOfRangeSurahReturnsNilWithoutFetching() async throws {
        let files = FakeQuranDataFiles()
        let reader = StaticScriptureReader(files: files)

        #expect(try await reader.read(surah: 0, translationId: "english_saheeh") == nil)
        #expect(try await reader.read(surah: 115, translationId: "english_saheeh") == nil)
        #expect(await files.requested.isEmpty)
    }

    @Test func readsThroughCachedQuranDataFilesAndFakes() async throws {
        let base = "https://site.test/quran"
        let arabicData = try Fixture.data("arabic/112.json")
        let translationData = try Fixture.data("translations/english_saheeh/112.json")
        let http = FakeHTTPClient([
            "\(base)/arabic/112.json": .ok(body: arabicData, etag: "\"a112\""),
            "\(base)/translations/english_saheeh/112.json": .ok(body: translationData, etag: "\"t112\""),
        ])
        let cache = InMemoryFileStore()
        let cachedFiles = CachedQuranDataFiles(
            config: FixedConfig(config: testConfig(base)),
            http: http,
            cache: cache,
            downloads: InMemoryFileStore()
        )
        let reader = StaticScriptureReader(files: cachedFiles)

        let result = try await reader.read(surah: 112, translationId: "missing_id")
        let surah = try #require(result)
        #expect(surah.translationId == "english_saheeh")
        #expect(surah.ayat.count == 4)
        #expect(try await cache.read("arabic/112.json")?.data == arabicData)
        #expect(try await cache.read("translations/english_saheeh/112.json")?.data == translationData)
    }

    @Test func translationCatalogListsInOrderAndResolvesDefaults() async throws {
        let manifestData = try Fixture.data("manifest.json")
        let manifestFixture = try Fixture.decode(TranslationManifestDTO.self, "manifest.json")
        let files = FakeQuranDataFiles(["manifest.json": manifestData])
        let catalog = StaticTranslationCatalog(files: files)

        let list = try await catalog.list()
        #expect(list.count == manifestFixture.translations.count)
        #expect(list.map(\.id) == manifestFixture.translations.map(\.id))

        let bengali = try await catalog.defaultFor(languageCode: "bn")
        #expect(bengali.languageCode == "bn")
        #expect(bengali.id == "bengali_rwwad")

        let fallback = try await catalog.defaultFor(languageCode: "xx")
        #expect(fallback.id == "english_saheeh")
        #expect(fallback.languageCode == "en")

        // Cached in memory after first load.
        #expect(await files.requested == ["manifest.json"])
    }
}
