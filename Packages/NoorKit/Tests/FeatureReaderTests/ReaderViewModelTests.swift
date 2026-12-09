import FeatureReader
import Foundation
import NoorData
import NoorModel
import Testing

@MainActor
struct ReaderViewModelTests {
    @Test func loadingTransitionsToReadyWithFakePorts() async {
        let model = ReaderViewModel(
            surah: 112,
            catalog: FakeSurahCatalog(),
            reader: FakeScriptureReader(shouldFail: false),
            translations: FakeTranslationCatalog(),
            languageCode: "en"
        )

        #expect(model.state == .loading)
        await model.load()

        if case let .ready(surah, text, credit) = model.state {
            #expect(surah.number == 112)
            #expect(text.ayat.count == 1)
            #expect(credit == "https://quranenc.com")
        } else {
            Issue.record("Expected ready state")
        }
    }

    @Test func transitionsToUnavailableWhenReaderThrows() async {
        let model = ReaderViewModel(
            surah: 112,
            catalog: FakeSurahCatalog(),
            reader: FakeScriptureReader(shouldFail: true),
            translations: FakeTranslationCatalog(),
            languageCode: "en"
        )

        await model.load()
        #expect(model.state == .unavailable)
    }

    @Test func translationPickerGroupsFiltersAndSavesChoice() async {
        let items = [
            TranslationInfo(id: "english_saheeh", languageCode: "en", sourceURL: "https://quranenc.com", ayahCount: 6236),
            TranslationInfo(id: "bengali_zakaria", languageCode: "bn", sourceURL: "https://quranenc.com", ayahCount: 6236),
        ]
        let grouped = TranslationPickerModel.groupAndFilter(items, query: "zakaria", displayLocale: Locale(identifier: "en"))
        #expect(grouped.count == 1)
        #expect(grouped.first?.languageCode == "bn")

        let settings = InMemorySettingsStore()
        let picker = TranslationPickerModel(
            catalog: FakeTranslationCatalog(),
            settings: settings,
            languageCode: "en",
            displayLocale: Locale(identifier: "en")
        )
        await picker.select(items[1])
        let updated = await settings.current()
        #expect(updated.translationByLanguage["en"] == "bengali_zakaria")
    }
}

private struct FakeSurahCatalog: SurahCatalog {
    func list() async -> [Surah] {
        [Surah(number: 112, slug: "al-ikhlas", nameTransliterated: "Al-Ikhlas", nameTranslated: "The Sincerity", nameArabic: "الإخلاص", ayahCount: 4, juz: 30, revelationPlace: .meccan)]
    }

    func find(number: Int) async -> Surah? {
        await list().first { $0.number == number }
    }
}

private struct FakeScriptureReader: ScriptureReader {
    let shouldFail: Bool

    func read(surah: Int, translationId: String) async throws -> SurahText? {
        if shouldFail { throw DataUnavailable(path: "arabic/\(surah).json") }
        return SurahText(
            surah: surah,
            translationId: translationId,
            ayat: [AyahText(number: 1, arabic: "قُلْ هُوَ اللَّهُ أَحَدٌ", translation: "Say, He is Allah, [who is] One")]
        )
    }
}

private struct FakeTranslationCatalog: TranslationCatalog {
    let info = TranslationInfo(id: "english_saheeh", languageCode: "en", sourceURL: "https://quranenc.com", ayahCount: 6236)

    func list() async throws -> [TranslationInfo] { [info] }
    func defaultFor(languageCode: String) async throws -> TranslationInfo { info }
}
