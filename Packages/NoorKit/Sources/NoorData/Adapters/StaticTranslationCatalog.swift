import Foundation
import NoorModel

/// Reads the translation catalog from static `manifest.json` and caches the
/// decoded list in memory for the session.
public actor StaticTranslationCatalog: TranslationCatalog {
    private static let manifestPath = "manifest.json"
    private static let fallbackTranslationId = "english_saheeh"

    private let files: any QuranDataFiles
    private var cached: [TranslationInfo]?

    public init(files: any QuranDataFiles) {
        self.files = files
    }

    public func list() async throws -> [TranslationInfo] {
        if let cached { return cached }

        let data = try await files.get(Self.manifestPath)
        let dto = try JSONDecoder().decode(TranslationManifestDTO.self, from: data)
        let translations = dto.translations.map { info in
            TranslationInfo(
                id: info.id,
                languageCode: info.languageCode,
                sourceURL: info.sourceUrl,
                ayahCount: info.ayahCount
            )
        }
        cached = translations
        return translations
    }

    public func defaultFor(languageCode: String) async throws -> TranslationInfo {
        let translations = try await list()
        let normalized = languageCode.lowercased()

        if let match = translations.first(where: { $0.languageCode.lowercased() == normalized }) {
            return match
        }
        if let fallback = translations.first(where: { $0.id == Self.fallbackTranslationId }) {
            return fallback
        }
        throw DataUnavailable(path: Self.manifestPath)
    }
}
