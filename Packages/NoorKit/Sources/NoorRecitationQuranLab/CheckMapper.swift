import Foundation
import NoorRecitation

public enum CheckMapper {
    private static let optedInChecks: Set<String> = [
        "vowel_sub", "vowel_del", "vowel_ins",
        "short_to_long", "long_to_short",
        "cons_sub", "cons_del",
        "madd", "qalqalah", "gemination",
    ]

    /// Which checks may show beyond `validated` (design §4).
    public static func optIn(for options: RecitationOptions) -> Set<String> {
        options.showsUnvalidatedChecks ? optedInChecks : []
    }

    public static func map(
        output: RecitationFeedbackEngine.Output,
        status: CalibrationStatus,
        ayah: AyahTajweed,
        rule: (String) -> RuleInfo?
    ) -> [RecitationCheck] {
        var collected: [(unit: Int, order: Int, check: RecitationCheck)] = []
        var order = 0

        // 1. Sites
        for site in output.sites {
            guard let rawClass = site.siteClass["strict"],
                  let cls = rawClass,
                  let eval = site.classes[cls],
                  let category = category(forSiteClass: cls) else {
                continue
            }
            let check = RecitationCheck(
                id: "\(cls)@\(site.index)",
                checkID: cls,
                category: category,
                kind: .heardAs(expected: site.window, heard: eval.alternative),
                wordIndex: site.word,
                isValidated: status.status(of: cls) == "validated"
            )
            collected.append((site.index, order, check))
            order += 1
        }

        // 2. Madd
        for item in output.madd.items {
            guard item.flagged["strict"] == true,
                  let rawCount = item.count["strict"],
                  let count = rawCount else {
                continue
            }
            let checkID = item.maddClass == "lazim" ? "lazim" : "madd"
            let wordIndex = output.pathWord.indices.contains(item.unit) ? output.pathWord[item.unit] : 0
            let ruleId = item.aaredAtStop ? ayah.maddAaredRule[item.unit] : ayah.maddCiteRule[item.unit]
            let resolved = resolveRule(ruleId, lookup: rule)
            let check = RecitationCheck(
                id: "\(checkID)@\(item.unit)",
                checkID: checkID,
                category: .tajweed,
                kind: .madd(count: count, allowed: item.scoring),
                wordIndex: wordIndex,
                isValidated: status.status(of: checkID) == "validated",
                ruleNameAr: resolved.nameAr,
                ruleNameEn: resolved.nameEn,
                citation: resolved.citation
            )
            collected.append((item.unit, order, check))
            order += 1
        }

        // 3. Qalqalah
        for item in output.qalqalah {
            guard item.flagged["strict"] == true,
                  output.path.indices.contains(item.unit) else {
                continue
            }
            let wordIndex = output.pathWord.indices.contains(item.unit) ? output.pathWord[item.unit] : 0
            let resolved = resolveRule(ayah.qalqalahCiteRule[item.unit], lookup: rule)
            let check = RecitationCheck(
                id: "qalqalah@\(item.unit)",
                checkID: "qalqalah",
                category: .tajweed,
                kind: .qalqalahNotHeard(letter: output.path[item.unit]),
                wordIndex: wordIndex,
                isValidated: status.status(of: "qalqalah") == "validated",
                ruleNameAr: resolved.nameAr,
                ruleNameEn: resolved.nameEn,
                citation: resolved.citation
            )
            collected.append((item.unit, order, check))
            order += 1
        }

        // 4. Shadda (gemination)
        for item in output.gemination {
            guard item.flagged["strict"] == true,
                  output.path.indices.contains(item.unit) else {
                continue
            }
            let wordIndex = output.pathWord.indices.contains(item.unit) ? output.pathWord[item.unit] : 0
            let resolved = resolveRule(ayah.geminateCiteRule[item.unit], lookup: rule)
            let check = RecitationCheck(
                id: "gemination@\(item.unit)",
                checkID: "gemination",
                category: .tajweed,
                kind: .shaddaNotHeard(letter: output.path[item.unit]),
                wordIndex: wordIndex,
                isValidated: status.status(of: "gemination") == "validated",
                ruleNameAr: resolved.nameAr,
                ruleNameEn: resolved.nameEn,
                citation: resolved.citation
            )
            collected.append((item.unit, order, check))
            order += 1
        }

        return collected
            .sorted { lhs, rhs in
                if lhs.unit != rhs.unit { return lhs.unit < rhs.unit }
                return lhs.order < rhs.order
            }
            .map(\.check)
    }

    private static func category(forSiteClass cls: String) -> CheckCategory? {
        switch cls {
        case "cons_sub", "cons_del":
            return .letters
        case "vowel_sub", "vowel_del", "vowel_ins":
            return .harakat
        case "short_to_long", "long_to_short":
            return .vowelLength
        default:
            return nil
        }
    }

    private static func resolveRule(
        _ ruleId: String?,
        lookup: (String) -> RuleInfo?
    ) -> (nameAr: String?, nameEn: String?, citation: RuleCitation?) {
        guard let ruleId, let info = lookup(ruleId) else {
            return (nil, nil, nil)
        }
        let nameAr = info.nameAr.isEmpty ? nil : info.nameAr
        let nameEn = info.nameEn.isEmpty ? nil : info.nameEn

        guard let row = info.row, let rowStatus = row["status"] else {
            return (nameAr, nameEn, nil)
        }
        let hasRemark = row["remark"].map { !$0.isEmpty } ?? false
        let excerpt = hasRemark ? nil : row["excerpt"]
        let url = row["url"].flatMap(URL.init(string:))
        let citation = RuleCitation(
            nameAr: info.nameAr,
            nameEn: info.nameEn,
            work: row["work"],
            workAr: row["work_ar"],
            author: row["author"],
            edition: row["edition"],
            volume: row["volume"],
            page: row["page"],
            bayt: row["bayt"],
            excerpt: excerpt,
            url: url,
            status: rowStatus
        )
        return (nameAr, nameEn, citation)
    }
}
