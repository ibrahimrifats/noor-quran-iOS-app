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

@MainActor
struct ReaderAnalyticsTests {
    private func makeModel(_ tracker: InMemoryAnalyticsTracker, failing: Bool = false) -> ReaderViewModel {
        ReaderViewModel(
            surah: 112,
            catalog: FakeSurahCatalog(),
            reader: FakeScriptureReader(shouldFail: failing),
            translations: FakeTranslationCatalog(),
            languageCode: "en",
            analytics: tracker
        )
    }

    @Test func aSettingChangeIsReportedOnceWithWhatChanged() async {
        let tracker = InMemoryAnalyticsTracker()
        let model = makeModel(tracker)
        await model.load()
        await model.updateSettings { s in
            s.arabicScript = .indopak
            s.translationByLanguage["en"] = "english_hilali"
        }
        #expect(tracker.events.contains(.translationChange(translationID: "english_hilali")))
        #expect(tracker.events.contains(.readerSettingChange(setting: .script, value: "indopak")))
        #expect(tracker.events.count == 2)

        await model.updateSettings { $0.arabicScript = .indopak } // no change, nothing new
        #expect(tracker.events.count == 2)
    }

    @Test func aFailedLoadIsReported() async {
        let tracker = InMemoryAnalyticsTracker()
        await makeModel(tracker, failing: true).load()
        #expect(tracker.events == [.contentLoadFailed(kind: .surah)])
    }

    @Test func aReadingVisitEndsOnce() {
        let tracker = InMemoryAnalyticsTracker()
        let model = makeModel(tracker)
        model.readingStarted()
        model.readingEnded(mode: .read)
        model.readingEnded(mode: .read)
        #expect(tracker.names == ["read_session_end"])
    }

    @Test func modeChangesAndMemoriseIntentsAreReported() {
        let tracker = InMemoryAnalyticsTracker()
        let model = makeModel(tracker)
        model.modeChanged(from: .read, to: .read)
        model.modeChanged(from: .read, to: .memorize)
        model.memorizePeeked()
        model.memorizeRevealedAll()
        #expect(tracker.events == [
            .readerModeChange(surah: 112, from: .read, to: .memorize),
            .memorizePeek(surah: 112),
            .memorizeRevealAll(surah: 112),
        ])
    }
}
