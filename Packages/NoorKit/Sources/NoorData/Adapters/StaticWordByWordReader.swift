import Foundation
import NoorCommon
import NoorModel

/// Reads `words/manifest.json`, `words/transliteration/{n}.json` and
/// `words/gloss/{lang}/{n}.json` through `QuranDataFiles`.
public struct StaticWordByWordReader: WordByWordReader {
    private let files: any QuranDataFiles

    public init(files: any QuranDataFiles) {
        self.files = files
    }

    public func glossLanguages() async throws -> [String] {
        let data = try await files.get("words/manifest.json")
        let manifest = try JSONDecoder().decode(WordsManifestDTO.self, from: data)
        return (manifest.glosses ?? []).map(\.languageCode)
    }

    public func words(surah: Int, glossLanguage: String) async throws -> [AyahWords]? {
        guard Surah.numbers.contains(surah) else { return nil }

        let available = (try? await glossLanguages()) ?? [GlossLanguageResolver.fallback]
        let resolvedLang = GlossLanguageResolver.resolve(
            chosen: glossLanguage,
            locale: glossLanguage,
            available: available
        )

        async let translitData = optionalGet("words/transliteration/\(surah).json")
        async let glossData = loadGloss(surah: surah, language: resolvedLang)

        let (tBytes, gBytes) = await (translitData, glossData)
        guard tBytes != nil || gBytes != nil else { return nil }

        let decoder = JSONDecoder()
        let translitDTO = try tBytes.map { try decoder.decode(WordsSurahDTO.self, from: $0) }
        let glossDTO = try gBytes.map { try decoder.decode(WordsSurahDTO.self, from: $0) }

        let translitByAyah = Dictionary(
            (translitDTO?.ayat ?? []).map { ($0.ayah, $0.words) },
            uniquingKeysWith: { first, _ in first }
        )
        let glossByAyah = Dictionary(
            (glossDTO?.ayat ?? []).map { ($0.ayah, $0.words) },
            uniquingKeysWith: { first, _ in first }
        )

        let ayahNumbers = Set(translitByAyah.keys).union(glossByAyah.keys).sorted()
        return ayahNumbers.map { number in
            AyahWords(
                ayah: number,
                transliterations: translitByAyah[number] ?? [],
                glosses: glossByAyah[number] ?? []
            )
        }
    }

    private func loadGloss(surah: Int, language: String) async -> Data? {
        if let data = await optionalGet("words/gloss/\(language)/\(surah).json") {
            return data
        }
        guard language != GlossLanguageResolver.fallback else { return nil }
        return await optionalGet("words/gloss/\(GlossLanguageResolver.fallback)/\(surah).json")
    }

    private func optionalGet(_ path: String) async -> Data? {
        do {
            return try await files.get(path)
        } catch is DataUnavailable {
            return nil
        } catch {
            NoorLog.debug("Data", "Failed reading \(path): \(error.localizedDescription)")
            return nil
        }
    }
}
