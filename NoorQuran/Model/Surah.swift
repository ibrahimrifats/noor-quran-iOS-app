import Foundation

/// One surah in the catalog. Data holds codes and numbers; visible labels come from the string catalog.
struct Surah: Identifiable, Hashable, Sendable {
    let number: Int
    let nameArabic: String
    let nameTransliterated: String
    let ayahCount: Int

    var id: Int { number }
}
