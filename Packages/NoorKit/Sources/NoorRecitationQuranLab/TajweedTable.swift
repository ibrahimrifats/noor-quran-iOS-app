import Foundation

public struct AyahTajweed: Sendable, Equatable {
    public let lengthening: [RecitationFeedbackEngine.LengtheningEntry]
    public let geminate: [Int]
    public let maddCiteRule: [Int: String]
    public let maddAaredRule: [Int: String]
    public let geminateCiteRule: [Int: String]
    public let qalqalahCiteRule: [Int: String]

    public init(
        lengthening: [RecitationFeedbackEngine.LengtheningEntry] = [],
        geminate: [Int] = [],
        maddCiteRule: [Int: String] = [:],
        maddAaredRule: [Int: String] = [:],
        geminateCiteRule: [Int: String] = [:],
        qalqalahCiteRule: [Int: String] = [:]
    ) {
        self.lengthening = lengthening
        self.geminate = geminate
        self.maddCiteRule = maddCiteRule
        self.maddAaredRule = maddAaredRule
        self.geminateCiteRule = geminateCiteRule
        self.qalqalahCiteRule = qalqalahCiteRule
    }

    public static let empty = AyahTajweed()
}

public struct RuleInfo: Sendable, Equatable {
    public let nameAr: String
    public let nameEn: String
    public let row: [String: String]?

    public init(nameAr: String, nameEn: String, row: [String: String]? = nil) {
        self.nameAr = nameAr
        self.nameEn = nameEn
        self.row = row
    }
}

public actor TajweedTable {
    private static let subdirectory = "TajweedTable"

    private let bundle: Bundle
    private var surahCache: [Int: [Int: AyahTajweed]] = [:]
    private var rulesCache: [String: RuleInfo]?

    /// The model vocabulary (38 strings, index = token id).
    public nonisolated let tokens: [String]
    public nonisolated let tokensSHA256: String

    public init(bundle: Bundle = .module) {
        self.bundle = bundle
        self.tokens = Self.loadTokens(from: bundle)
        self.tokensSHA256 = Self.loadTokensSHA256(from: bundle)
    }

    /// Loads that surah's file on first use and keeps it in memory.
    public func ayah(surah: Int, ayah: Int) -> AyahTajweed {
        if let cached = surahCache[surah] {
            return cached[ayah] ?? .empty
        }
        let loaded = loadSurah(surah)
        surahCache[surah] = loaded
        return loaded[ayah] ?? .empty
    }

    public func rule(_ id: String) -> RuleInfo? {
        if rulesCache == nil {
            rulesCache = loadRules()
        }
        return rulesCache?[id]
    }

    // MARK: - Private loaders

    private static func loadTokens(from bundle: Bundle) -> [String] {
        guard let url = bundle.url(forResource: "tokens", withExtension: "json", subdirectory: subdirectory),
              let data = try? Data(contentsOf: url),
              let array = try? JSONSerialization.jsonObject(with: data) as? [String] else {
            return []
        }
        return array
    }

    private static func loadTokensSHA256(from bundle: Bundle) -> String {
        guard let url = bundle.url(forResource: "manifest", withExtension: "json", subdirectory: subdirectory),
              let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sha = root["tokens_sha256"] as? String else {
            return ""
        }
        return sha
    }

    private func loadSurah(_ surah: Int) -> [Int: AyahTajweed] {
        guard (1...114).contains(surah) else { return [:] }
        let name = String(format: "%03d", surah)
        guard let url = bundle.url(forResource: name, withExtension: "json", subdirectory: Self.subdirectory),
              let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return [:]
        }

        var result: [Int: AyahTajweed] = [:]
        for (ayahKey, rawValue) in root {
            guard let ayahNumber = Int(ayahKey),
                  let entryObj = rawValue as? [String: Any] else {
                continue
            }
            result[ayahNumber] = Self.parseAyah(entryObj)
        }
        return result
    }

    private static func parseAyah(_ obj: [String: Any]) -> AyahTajweed {
        var lengthening: [RecitationFeedbackEngine.LengtheningEntry] = []
        var maddCiteRule: [Int: String] = [:]
        var maddAaredRule: [Int: String] = [:]

        if let rawL = obj["l"] as? [[Any]] {
            for item in rawL {
                guard item.count >= 3,
                      let unit = (item[0] as? NSNumber)?.intValue,
                      let maddClass = item[1] as? String,
                      let rawCounts = item[2] as? [NSNumber] else {
                    continue
                }
                let scoring = rawCounts.map(\.intValue)
                lengthening.append(.init(unit: unit, maddClass: maddClass, scoring: scoring))
                if item.count >= 4, let cite = item[3] as? String {
                    maddCiteRule[unit] = cite
                }
                if item.count >= 5, let aared = item[4] as? String {
                    maddAaredRule[unit] = aared
                }
            }
        }

        var geminate: [Int] = []
        var geminateCiteRule: [Int: String] = [:]
        if let rawG = obj["g"] as? [[Any]] {
            for item in rawG {
                guard let first = item.first,
                      let unit = (first as? NSNumber)?.intValue else {
                    continue
                }
                geminate.append(unit)
                if item.count >= 2, let cite = item[1] as? String {
                    geminateCiteRule[unit] = cite
                }
            }
        }

        var qalqalahCiteRule: [Int: String] = [:]
        if let rawQ = obj["q"] as? [[Any]] {
            for item in rawQ {
                guard item.count >= 2,
                      let unit = (item[0] as? NSNumber)?.intValue,
                      let cite = item[1] as? String else {
                    continue
                }
                qalqalahCiteRule[unit] = cite
            }
        }

        return AyahTajweed(
            lengthening: lengthening,
            geminate: geminate,
            maddCiteRule: maddCiteRule,
            maddAaredRule: maddAaredRule,
            geminateCiteRule: geminateCiteRule,
            qalqalahCiteRule: qalqalahCiteRule
        )
    }

    private func loadRules() -> [String: RuleInfo] {
        guard let url = bundle.url(forResource: "rules", withExtension: "json", subdirectory: Self.subdirectory),
              let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return [:]
        }

        var result: [String: RuleInfo] = [:]
        for (ruleId, rawValue) in root {
            guard let entry = rawValue as? [String: Any] else { continue }
            let nameAr = entry["name_ar"] as? String ?? ""
            let nameEn = entry["name_en"] as? String ?? ""
            let row: [String: String]?
            if let rawRow = entry["row"] as? [String: Any] {
                var stringRow: [String: String] = [:]
                for (k, v) in rawRow {
                    if let s = v as? String {
                        stringRow[k] = s
                    } else if let n = v as? NSNumber {
                        stringRow[k] = n.stringValue
                    }
                }
                row = stringRow
            } else {
                row = nil
            }
            result[ruleId] = RuleInfo(nameAr: nameAr, nameEn: nameEn, row: row)
        }
        return result
    }
}
