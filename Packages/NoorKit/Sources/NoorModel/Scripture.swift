/// Uthmani text of one ayah, exactly as served (INVARIANTS #1: never edited).
public struct ArabicAyah: Hashable, Sendable {
    public let ayah: Int
    public let text: String

    public init(ayah: Int, text: String) {
        self.ayah = ayah
        self.text = text
    }
}

/// One of the 77 translations; `sourceURL` is its credit link and is always shown.
public struct TranslationInfo: Hashable, Sendable, Identifiable {
    public let id: String
    public let languageCode: String
    public let sourceURL: String
    public let ayahCount: Int

    public init(id: String, languageCode: String, sourceURL: String, ayahCount: Int) {
        self.id = id
        self.languageCode = languageCode
        self.sourceURL = sourceURL
        self.ayahCount = ayahCount
    }
}

/// When one word is recited, relative to the start of that ayah's audio file.
public struct WordTiming: Hashable, Sendable {
    public let startMs: Int
    public let endMs: Int

    public init(startMs: Int, endMs: Int) {
        self.startMs = startMs
        self.endMs = endMs
    }
}

/// The two ways the Arabic text can be shown. Recitation and search always use Uthmani.
public enum ArabicScript: String, Sendable, Hashable, Codable {
    case uthmani, indopak
}
