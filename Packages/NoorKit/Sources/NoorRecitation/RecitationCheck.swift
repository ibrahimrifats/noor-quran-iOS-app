import Foundation

public enum CheckCategory: String, Sendable, CaseIterable {
    case letters, harakat, vowelLength, tajweed
}

public enum CheckKind: Sendable, Hashable {
    /// A unit window heard as another: cons_sub, cons_del, vowel_sub,
    /// vowel_del, vowel_ins, short_to_long, long_to_short.
    case heardAs(expected: [Int], heard: [Int])
    /// Lengthening held `count` where the ayah allows `allowed`.
    case madd(count: Int, allowed: [Int])
    case qalqalahNotHeard(letter: Int)
    case shaddaNotHeard(letter: Int)
}

public struct RuleCitation: Sendable, Hashable {
    public let nameAr: String
    public let nameEn: String
    public let work: String?
    public let workAr: String?
    public let author: String?
    public let edition: String?
    public let volume: String?
    public let page: String?
    public let bayt: String?
    public let excerpt: String?
    public let url: URL?
    public let status: String

    public init(
        nameAr: String,
        nameEn: String,
        work: String? = nil,
        workAr: String? = nil,
        author: String? = nil,
        edition: String? = nil,
        volume: String? = nil,
        page: String? = nil,
        bayt: String? = nil,
        excerpt: String? = nil,
        url: URL? = nil,
        status: String
    ) {
        self.nameAr = nameAr
        self.nameEn = nameEn
        self.work = work
        self.workAr = workAr
        self.author = author
        self.edition = edition
        self.volume = volume
        self.page = page
        self.bayt = bayt
        self.excerpt = excerpt
        self.url = url
        self.status = status
    }
}

public struct RecitationCheck: Sendable, Hashable, Identifiable {
    public let id: String
    public let checkID: String
    public let category: CheckCategory
    public let kind: CheckKind
    public let wordIndex: Int
    public let isValidated: Bool
    public let ruleNameAr: String?
    public let ruleNameEn: String?
    public let citation: RuleCitation?

    public init(
        id: String,
        checkID: String,
        category: CheckCategory,
        kind: CheckKind,
        wordIndex: Int,
        isValidated: Bool,
        ruleNameAr: String? = nil,
        ruleNameEn: String? = nil,
        citation: RuleCitation? = nil
    ) {
        self.id = id
        self.checkID = checkID
        self.category = category
        self.kind = kind
        self.wordIndex = wordIndex
        self.isValidated = isValidated
        self.ruleNameAr = ruleNameAr
        self.ruleNameEn = ruleNameEn
        self.citation = citation
    }
}
