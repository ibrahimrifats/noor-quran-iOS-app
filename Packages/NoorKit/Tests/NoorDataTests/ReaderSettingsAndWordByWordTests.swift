import Foundation
import NoorData
import NoorModel
import NoorStorage
import Testing

struct ReaderSettingsAndWordByWordTests {
    @Test func settingsRoundTripAndClamping() async {
        let suiteName = "noor.test.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSettingsStore(suiteName: suiteName, key: "settings")
        await store.update { s in
            s.showTransliteration = true
            s.showWordByWord = true
            s.arabicFontSize = 100
            s.translationFontSize = 5
            s.translationByLanguage["bn"] = "bengali_zakaria"
            s.appLanguageCode = "bn"
            s.countryCode = "BD"
            s.hasCompletedOnboarding = true
        }

        let reloaded = UserDefaultsSettingsStore(suiteName: suiteName, key: "settings")
        let loaded = await reloaded.current()
        #expect(loaded.showTransliteration == true)
        #expect(loaded.showWordByWord == true)
        #expect(loaded.arabicFontSize == 56)
        #expect(loaded.translationFontSize == 13)
        #expect(loaded.translationByLanguage["bn"] == "bengali_zakaria")
        #expect(loaded.appLanguageCode == "bn")
        #expect(loaded.countryCode == "BD")
        #expect(loaded.hasCompletedOnboarding == true)
    }

    @Test func corruptSettingsJSONFallsBackToDefaults() async {
        let suiteName = "noor.test.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }

        UserDefaults(suiteName: suiteName)?.set(Data("{not-valid-json".utf8), forKey: "settings")
        let store = UserDefaultsSettingsStore(suiteName: suiteName, key: "settings")
        let current = await store.current()
        #expect(current == .default)
    }

    @Test func bundledDefaultQuranFilesExistForArabicEnglishAndWordByWord() {
        #expect(BundledQuranFiles.read("manifest.json") != nil)
        #expect(BundledQuranFiles.read("arabic/1.json") != nil)
        #expect(BundledQuranFiles.read("arabic/112.json") != nil)
        #expect(BundledQuranFiles.read("translations/english_saheeh/1.json") != nil)
        #expect(BundledQuranFiles.read("words/manifest.json") != nil)
        #expect(BundledQuranFiles.read("words/transliteration/112.json") != nil)
        #expect(BundledQuranFiles.read("words/gloss/en/112.json") != nil)
        #expect(BundledQuranFiles.read("../surahs.json") == nil)
    }

    @Test func glossLanguageResolutionFollowsThreeStepRule() {
        let available = ["bn", "en", "ur"]
        #expect(GlossLanguageResolver.resolve(chosen: "ur", locale: "bn", available: available) == "ur")
        #expect(GlossLanguageResolver.resolve(chosen: "fr", locale: "bn", available: available) == "bn")
        #expect(GlossLanguageResolver.resolve(chosen: nil, locale: "fr", available: available) == "en")
    }

    @Test func wordByWordReaderDecodesBundledSurah112() async throws {
        let files = BundledOnlyFiles()
        let reader = StaticWordByWordReader(files: files)
        let languages = try await reader.glossLanguages()
        #expect(languages.contains("en"))

        let words = try await reader.words(surah: 112, glossLanguage: "en")
        #expect(words?.count == 4)
        #expect(words?.first?.transliterations.count == 4)
        #expect(words?.first?.glosses.count == 4)
    }
}

private struct BundledOnlyFiles: QuranDataFiles {
    func get(_ path: String) async throws -> Data {
        guard let data = BundledQuranFiles.read(path) else {
            throw DataUnavailable(path: path)
        }
        return data
    }
}
