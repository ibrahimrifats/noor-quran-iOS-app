public enum RevelationPlace: String, Sendable, Hashable {
    case meccan, medinan
}

/// One surah in the catalog. Data holds codes and numbers; visible labels
/// (translated names, "ayat") come from NoorI18n and surah-names files.
public struct Surah: Identifiable, Hashable, Sendable {
    public let number: Int
    public let slug: String
    public let nameTransliterated: String
    /// English meaning; a translated one comes from surah-names/{lang}.json.
    public let nameTranslated: String
    public let nameArabic: String
    public let ayahCount: Int
    /// The juz the surah starts in.
    public let juz: Int
    public let revelationPlace: RevelationPlace

    public var id: Int { number }

    public static let count = 114
    public static let numbers = 1...114

    public init(
        number: Int, slug: String, nameTransliterated: String, nameTranslated: String,
        nameArabic: String, ayahCount: Int, juz: Int, revelationPlace: RevelationPlace
    ) {
        self.number = number
        self.slug = slug
        self.nameTransliterated = nameTransliterated
        self.nameTranslated = nameTranslated
        self.nameArabic = nameArabic
        self.ayahCount = ayahCount
        self.juz = juz
        self.revelationPlace = revelationPlace
    }
}
