import Testing
import NoorModel
@testable import NoorData

struct BundledSurahCatalogTests {
    let catalog = BundledSurahCatalog()

    @Test func listsAll114() async {
        #expect(await catalog.list().count == 114)
    }

    @Test func findsBySurahNumber() async throws {
        let baqarah = try #require(await catalog.find(number: 2))
        #expect(baqarah.slug == "al-baqarah")
        #expect(baqarah.ayahCount == 286)
        #expect(baqarah.revelationPlace == .medinan)
    }

    @Test func unknownNumberIsNil() async {
        #expect(await catalog.find(number: 999) == nil)
    }
}
