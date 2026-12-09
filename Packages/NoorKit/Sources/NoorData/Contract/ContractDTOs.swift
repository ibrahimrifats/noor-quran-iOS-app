import Foundation

// The JSON files exactly as the web serves them (docs/api/mobile-contract.md).
// Kept apart from NoorModel so a format change touches only this file and
// ContractMappers.swift; screens never see these types. Decodable ignores
// unknown fields, and optional fields are optionals, because the web may add
// fields at any time (contract rule 2: additive changes only).

struct AppConfigDTO: Decodable, Sendable {
    struct DataHosts: Decodable, Sendable { let baseUrls: [String] }
    struct API: Decodable, Sendable { let baseUrl: String }
    struct Audio: Decodable, Sendable {
        let reciter: String
        let sources: [String]
        let startTimeoutMs: Int
    }
    struct MinAppVersion: Decodable, Sendable {
        let ios: String
        let android: String
    }

    let contractVersion: Int
    let data: DataHosts
    let api: API
    let audio: Audio
    let minAppVersion: MinAppVersion
    let features: [String: Bool]?
}

struct SurahIndexDTO: Decodable, Sendable {
    let version: Int
    let surahs: [SurahDTO]
}

struct SurahDTO: Decodable, Sendable {
    let number: Int
    let slug: String
    let nameTransliterated: String
    let nameTranslated: String
    let nameArabic: String
    let ayahCount: Int
    let juz: Int
    let revelationPlace: String
}

struct TranslationManifestDTO: Decodable, Sendable {
    struct Info: Decodable, Sendable {
        let id: String
        let languageCode: String
        let sourceUrl: String
        let ayahCount: Int
    }

    let surahCount: Int
    let translations: [Info]
}

struct ArabicSurahDTO: Decodable, Sendable {
    struct Ayah: Decodable, Sendable {
        let ayah: Int
        let text: String
    }

    let surah: Int
    let ayat: [Ayah]
}

struct TranslationSurahDTO: Decodable, Sendable {
    struct Ayah: Decodable, Sendable {
        let ayah: Int
        let text: String
        let footnotes: String?
    }

    let translationId: String
    let surah: Int
    let ayat: [Ayah]
}

/// arabic-indopak, words/transliteration and words/gloss share this shape.
struct WordsSurahDTO: Decodable, Sendable {
    struct Ayah: Decodable, Sendable {
        let ayah: Int
        let words: [String?]
    }

    let surah: Int
    let ayat: [Ayah]
}

struct GrammarSurahDTO: Decodable, Sendable {
    struct Segment: Decodable, Sendable {
        let root: String?
        let lemma: String?
        let stem: String?
    }

    struct Ayah: Decodable, Sendable {
        let ayah: Int
        let words: [[Segment]]
    }

    let surah: Int
    let ayat: [Ayah]
}

/// "ayat": { "1": [[startMs, endMs], …] }
struct TimingsDTO: Decodable, Sendable {
    let reciter: String
    let source: String?
    let ayat: [String: [[Int]]]
}

struct AudioSizesDTO: Decodable, Sendable {
    let reciter: String
    let bytes: [Int]
}

struct WordsManifestDTO: Decodable, Sendable {
    struct Gloss: Decodable, Sendable {
        let languageCode: String
        let languageName: String?
        let name: String?
    }

    let glosses: [Gloss]?
}

struct TafseerRangeDTO: Decodable, Sendable {
    let languageCode: String
    let sourceName: String
    let sourceDescription: String?
    let paragraphs: [String]
    let ayahFrom: Int
    let ayahTo: Int
}
