import Foundation
import NoorCommon
import NoorModel

/// Reads one surah's Arabic (Uthmani) text and a translation from static Quran files.
/// Fetches both files in parallel and falls back to English when the requested
/// translation is unavailable.
public struct StaticScriptureReader: ScriptureReader {
    private static let fallbackTranslationId = "english_saheeh"

    private let files: any QuranDataFiles

    public init(files: any QuranDataFiles) {
        self.files = files
    }

    public func read(surah: Int, translationId: String) async throws -> SurahText? {
        guard Surah.numbers.contains(surah) else { return nil }

        async let arabicBytes = files.get("arabic/\(surah).json")
        async let translationResult = loadTranslation(surah: surah, translationId: translationId)

        let (arabicData, (resolvedId, translationDTO)) = try await (arabicBytes, translationResult)
        let arabicDTO = try JSONDecoder().decode(ArabicSurahDTO.self, from: arabicData)

        let translationsByAyah = Dictionary(
            translationDTO.ayat.map { ($0.ayah, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        let ayat = arabicDTO.ayat.map { arabic in
            let translated = translationsByAyah[arabic.ayah]
            return AyahText(
                number: arabic.ayah,
                arabic: arabic.text,
                translation: translated?.text ?? "",
                footnotes: translated?.footnotes
            )
        }

        return SurahText(surah: surah, translationId: resolvedId, ayat: ayat)
    }

    public func indopakWords(surah: Int) async throws -> [[String]]? {
        guard Surah.numbers.contains(surah) else { return nil }
        do {
            let data = try await files.get("arabic-indopak/\(surah).json")
            let dto = try JSONDecoder().decode(WordsSurahDTO.self, from: data)
            return dto.ayat
                .sorted { $0.ayah < $1.ayah }
                .map { $0.words.map { $0 ?? "" } }
        } catch is DataUnavailable {
            return nil
        }
    }

    private func loadTranslation(surah: Int, translationId: String) async throws -> (String, TranslationSurahDTO) {
        let decoder = JSONDecoder()
        do {
            let data = try await files.get("translations/\(translationId)/\(surah).json")
            let dto = try decoder.decode(TranslationSurahDTO.self, from: data)
            return (translationId, dto)
        } catch is DataUnavailable where translationId != Self.fallbackTranslationId {
            NoorLog.debug("Data", "Translation \(translationId) unavailable for surah \(surah); falling back to \(Self.fallbackTranslationId)")
            let fallbackData = try await files.get("translations/\(Self.fallbackTranslationId)/\(surah).json")
            let dto = try decoder.decode(TranslationSurahDTO.self, from: fallbackData)
            return (Self.fallbackTranslationId, dto)
        }
    }
}
