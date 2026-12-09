import NoorModel

/// Loads word-by-word transliteration and glosses (meanings) for one surah.
/// Same role as the web's WordByWordReader (`apps/web/src/lib/reader/word-data.ts`).
public protocol WordByWordReader: Sendable {
    /// Per ayah, per word. nil when the surah has no word data.
    func words(surah: Int, glossLanguage: String) async throws -> [AyahWords]?
    /// Available gloss language codes from `words/manifest.json` (never machine-translated).
    func glossLanguages() async throws -> [String]
}

public enum GlossLanguageResolver {
    public static let fallback = "en"

    /// The reader's choice if available, else the interface language if available, else English.
    public static func resolve(chosen: String?, locale: String, available: [String]) -> String {
        let set = Set(available)
        if let chosen, set.contains(chosen) { return chosen }
        if set.contains(locale) { return locale }
        return fallback
    }
}
