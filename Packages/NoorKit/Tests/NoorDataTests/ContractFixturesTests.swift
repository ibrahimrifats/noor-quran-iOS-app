import Foundation
import Testing
@testable import NoorData

/// Decodes the real files the web serves. When the web changes a format,
/// this fails here, in CI, instead of on a reader's phone.
struct ContractFixturesTests {
    @Test func appConfig() throws {
        let config = try Fixture.decode(AppConfigDTO.self, "app-config.json")
        #expect(config.contractVersion == 1)
        #expect(config.audio.sources.first?.hasPrefix("https://everyayah.com/") == true)
    }

    @Test func surahIndexHas114Surahs() throws {
        #expect(try Fixture.decode(SurahIndexDTO.self, "surahs.json").surahs.count == 114)
    }

    @Test func translationManifest() throws {
        #expect(try Fixture.decode(TranslationManifestDTO.self, "manifest.json").translations.contains { $0.id == "english_saheeh" })
    }

    @Test func arabic() throws {
        #expect(try Fixture.decode(ArabicSurahDTO.self, "arabic/1.json").ayat.count == 7)
    }

    @Test func translationWithFootnotes() throws {
        let surah = try Fixture.decode(TranslationSurahDTO.self, "translations/english_saheeh/112.json")
        #expect(surah.ayat.count == 4)
        #expect(surah.ayat.first?.footnotes != nil)
    }

    /// IndoPak words line up index for index with the Uthmani words.
    @Test func indopakMatchesUthmaniWordCount() throws {
        let indopak = try Fixture.decode(WordsSurahDTO.self, "arabic-indopak/112.json")
        let uthmani = try Fixture.decode(ArabicSurahDTO.self, "arabic/112.json")
        for (words, text) in zip(indopak.ayat, uthmani.ayat) {
            #expect(words.words.count == text.text.split(separator: " ").count)
        }
    }

    @Test func wordsFiles() throws {
        _ = try Fixture.decode(WordsManifestDTO.self, "words/manifest.json")
        #expect(try Fixture.decode(WordsSurahDTO.self, "words/transliteration/112.json").ayat.count == 4)
        #expect(try Fixture.decode(WordsSurahDTO.self, "words/gloss/en/112.json").ayat.count == 4)
        #expect(try Fixture.decode(GrammarSurahDTO.self, "words/grammar/112.json").ayat.count == 4)
    }

    @Test func timingsHaveOnePairPerWord() throws {
        let timings = try Fixture.decode(TimingsDTO.self, "timings/112.json")
        #expect(timings.ayat["1"]?.count == 4)
        #expect(timings.ayat.values.joined().allSatisfy { $0.count == 2 && $0[0] <= $0[1] })
    }

    @Test func audioSizesCoverEverySurah() throws {
        #expect(try Fixture.decode(AudioSizesDTO.self, "audio-sizes.json").bytes.count == 114)
    }

    @Test func surahNames() throws {
        #expect(try Fixture.decode([String: String].self, "surah-names/en.json").count == 114)
    }
}
