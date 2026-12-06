import Foundation

/// First adapter: a small built-in list so the app runs offline with no network or files.
struct BundledSurahCatalog: SurahCatalog {
    var surahs: [Surah] = Self.defaultSurahs

    func list() async -> [Surah] { surahs }

    func find(number: Int) async -> Surah? { surahs.first { $0.number == number } }

    static let defaultSurahs: [Surah] = [
        Surah(number: 1, nameArabic: "الفاتحة", nameTransliterated: "Al-Fatihah", ayahCount: 7),
        Surah(number: 2, nameArabic: "البقرة", nameTransliterated: "Al-Baqarah", ayahCount: 286),
        Surah(number: 3, nameArabic: "آل عمران", nameTransliterated: "Ali 'Imran", ayahCount: 200),
        Surah(number: 36, nameArabic: "يس", nameTransliterated: "Ya-Sin", ayahCount: 83),
        Surah(number: 67, nameArabic: "الملك", nameTransliterated: "Al-Mulk", ayahCount: 30),
        Surah(number: 112, nameArabic: "الإخلاص", nameTransliterated: "Al-Ikhlas", ayahCount: 4),
        Surah(number: 113, nameArabic: "الفلق", nameTransliterated: "Al-Falaq", ayahCount: 5),
        Surah(number: 114, nameArabic: "الناس", nameTransliterated: "An-Nas", ayahCount: 6),
    ]
}
