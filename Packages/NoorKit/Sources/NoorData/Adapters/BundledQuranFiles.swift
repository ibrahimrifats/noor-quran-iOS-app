import Foundation

/// Reads bundled default Quran JSON files shipped in the app bundle
/// (Arabic Uthmani, English Saheeh translation, English transliteration,
/// English word-by-word glosses, and default manifests).
///
/// Other translations, gloss languages, IndoPak script, tafseer and audio
/// download on demand via `CachedQuranDataFiles`.
public enum BundledQuranFiles {
    private static let allowedChars = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-/")

    /// Immutable bundled prefixes that never need a network round-trip.
    private static let immutablePrefixes = [
        "arabic/",
        "translations/english_saheeh/",
        "words/transliteration/",
        "words/gloss/en/",
    ]

    public static func isImmutableBundled(_ path: String) -> Bool {
        immutablePrefixes.contains { path.hasPrefix($0) }
    }

    public static func read(_ path: String) -> Data? {
        let segments = path.split(separator: "/", omittingEmptySubsequences: false)
        guard !path.isEmpty,
              path.allSatisfy({ allowedChars.contains($0) }),
              segments.allSatisfy({ !$0.isEmpty && $0 != ".." && $0 != "." }),
              let root = Bundle.module.resourceURL?.appendingPathComponent("DefaultQuran", isDirectory: true) else {
            return nil
        }
        let url = root.appendingPathComponent(path, isDirectory: false)
        return try? Data(contentsOf: url)
    }
}
