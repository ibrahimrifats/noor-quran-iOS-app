import Testing
@testable import NoorQuran

@MainActor
struct BundledSurahCatalogTests {
    let catalog = BundledSurahCatalog()

    @Test func findReturnsSurahByNumber() async {
        #expect(await catalog.find(number: 1)?.nameTransliterated == "Al-Fatihah")
    }

    @Test func findReturnsNilWhenNotFound() async {
        #expect(await catalog.find(number: 999) == nil)
    }
}
