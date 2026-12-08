import NoorModel

/// Available translations from manifest.json.
/// Same role as the web's TranslationSource (apps/web/src/data/ports/quran-ports.ts).
public protocol TranslationCatalog: Sendable {
    /// All translations from manifest.json, in file order.
    func list() async throws -> [TranslationInfo]
    /// The first translation for `languageCode`, else "english_saheeh" (same rule as the web).
    func defaultFor(languageCode: String) async throws -> TranslationInfo
}
