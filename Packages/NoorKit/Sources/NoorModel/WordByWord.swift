/// One word in an ayah paired with its optional Latin transliteration and
/// meaning (gloss) in the resolved language.
public struct WordItem: Hashable, Sendable, Identifiable {
    public let index: Int
    public let arabic: String
    public let transliteration: String?
    public let gloss: String?
    public let isMarked: Bool

    public var id: Int { index }

    public init(
        index: Int,
        arabic: String,
        transliteration: String? = nil,
        gloss: String? = nil,
        isMarked: Bool = false
    ) {
        self.index = index
        self.arabic = arabic
        self.transliteration = transliteration
        self.gloss = gloss
        self.isMarked = isMarked
    }
}

/// Word-by-word data for a single ayah (transliteration + glosses).
public struct AyahWords: Hashable, Sendable, Identifiable {
    public let ayah: Int
    public let transliterations: [String?]
    public let glosses: [String?]

    public var id: Int { ayah }

    /// The ayah's transliteration as a single readable line, skipping empty gaps.
    public var joinedTransliteration: String {
        transliterations
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    public init(ayah: Int, transliterations: [String?], glosses: [String?]) {
        self.ayah = ayah
        self.transliterations = transliterations
        self.glosses = glosses
    }
}
