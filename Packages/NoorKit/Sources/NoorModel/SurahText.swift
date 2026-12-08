/// One ayah's Uthmani Arabic text paired with its translation, exactly as served
/// (INVARIANTS #1: never edited).
public struct AyahText: Identifiable, Hashable, Sendable {
    public let number: Int
    public let arabic: String
    public let translation: String
    /// Kept as given by the translation file; nil when the ayah has no footnotes.
    public let footnotes: String?

    public var id: Int { number }

    public init(number: Int, arabic: String, translation: String, footnotes: String? = nil) {
        self.number = number
        self.arabic = arabic
        self.translation = translation
        self.footnotes = footnotes
    }
}

/// One surah's Arabic (Uthmani) text with one translation.
public struct SurahText: Hashable, Sendable {
    public let surah: Int
    /// The translation actually used (may be "english_saheeh" after fallback).
    public let translationId: String
    public let ayat: [AyahText]

    public init(surah: Int, translationId: String, ayat: [AyahText]) {
        self.surah = surah
        self.translationId = translationId
        self.ayat = ayat
    }
}
