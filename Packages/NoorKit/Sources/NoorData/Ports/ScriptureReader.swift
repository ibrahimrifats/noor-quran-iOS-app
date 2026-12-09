import NoorModel

/// Loads one surah's Arabic (Uthmani) text with one translation.
/// Same role as the web's ScriptureReader (apps/web/src/data/ports/quran-ports.ts).
public protocol ScriptureReader: Sendable {
    /// nil when `surah` is outside 1...114. Falls back to "english_saheeh" when `translationId` has no file.
    func read(surah: Int, translationId: String) async throws -> SurahText?
    /// Per-ayah IndoPak words (index-aligned with Uthmani). nil when unavailable.
    func indopakWords(surah: Int) async throws -> [[String]]?
}

public extension ScriptureReader {
    func indopakWords(surah: Int) async throws -> [[String]]? { nil }
}
