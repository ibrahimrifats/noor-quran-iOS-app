import Foundation
import NoorData
import NoorModel
import NoorNetwork
import NoorStorage
import Testing

struct TafseerAndBookmarkTests {
    @Test func tafseerExpandsRangesAndCachesOffline() async throws {
        let json = """
        [{"languageCode":"en","sourceName":"Tafsir Ibn Kathir","sourceDescription":"Verified","paragraphs":["Explanation of ayat 6-7."],"ayahFrom":6,"ayahTo":7}]
        """
        let http = FakeHTTPClient([
            "https://site.test/api/tafseer/en/al-baqarah": .ok(body: Data(json.utf8), etag: "\"v1\""),
        ])
        let cache = InMemoryFileStore()
        let reader = APITafseerReader(config: FixedConfig(config: testConfig()), http: http, cache: cache)
        let baqarah = Surah(number: 2, slug: "al-baqarah", nameTransliterated: "Al-Baqarah", nameTranslated: "The Cow", nameArabic: "البقرة", ayahCount: 286, juz: 1, revelationPlace: .medinan)

        let ayah6 = try await reader.forAyah(surah: baqarah, ayah: 6, languageCode: "en")
        let ayah7 = try await reader.forAyah(surah: baqarah, ayah: 7, languageCode: "en")
        let ayah8 = try await reader.forAyah(surah: baqarah, ayah: 8, languageCode: "en")

        #expect(ayah6?.sourceName == "Tafsir Ibn Kathir")
        #expect(ayah7?.paragraphs == ["Explanation of ayat 6-7."])
        #expect(ayah8 == nil)

        // Offline reader sharing the same cache serves ayah 6 without network.
        let offline = APITafseerReader(config: FixedConfig(config: testConfig()), http: FakeHTTPClient(), cache: cache)
        let cachedAyah6 = try await offline.forAyah(surah: baqarah, ayah: 6, languageCode: "en")
        #expect(cachedAyah6?.paragraphs == ["Explanation of ayat 6-7."])
    }

    @Test func bookmarkStoreTogglesAndEnforces500Limit() async throws {
        let store = InMemoryBookmarkStore()
        let ref = AyahRef(surah: 1, ayah: 1)!

        try await store.toggle(ref)
        var firstSnapshot: [Bookmark] = []
        for await list in store.all() {
            firstSnapshot = list
            break
        }
        #expect(firstSnapshot.count == 1)

        try await store.toggle(ref)
        var secondSnapshot: [Bookmark] = []
        for await list in store.all() {
            secondSnapshot = list
            break
        }
        #expect(secondSnapshot.isEmpty)

        // Fill up to 500 bookmarks
        for i in 1...Bookmark.maxCount {
            let surah = ((i - 1) / 5) + 1
            let ayah = ((i - 1) % 5) + 1
            try await store.toggle(AyahRef(surah: surah, ayah: ayah)!)
        }

        await #expect(throws: BookmarkError.limitReached) {
            try await store.toggle(AyahRef(surah: 114, ayah: 1)!)
        }
    }

    @Test func likeStoreTogglesOnDevice() async {
        let store = InMemoryLikeStore()
        let ref = AyahRef(surah: 112, ayah: 1)!

        #expect(await store.toggle(ref) == true)
        #expect(await store.all().contains(ref))
        #expect(await store.toggle(ref) == false)
        #expect(await store.all().isEmpty)
    }
}
