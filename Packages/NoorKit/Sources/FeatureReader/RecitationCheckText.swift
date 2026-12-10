import NoorI18n
import NoorRecitation

/// Formats `RecitationCheck` items into localized, non-judgemental lines
/// describing what the model heard against what the ayah has (design §5).
/// Never embeds Arabic letters or harakat in Swift source: consonant glyphs
/// come from the model vocabulary `tokens` carried by `.checks`.
public struct RecitationCheckText: Sendable {
    private let tokens: [String]

    public init(tokens: [String]) {
        self.tokens = tokens
    }

    public func line(for check: RecitationCheck) -> String {
        switch check.kind {
        case let .heardAs(expected, heard):
            if !heard.isEmpty && heard.count >= expected.count {
                return L10n.text(.tajweedChecksHeardInstead, sounds(heard), sounds(expected))
            } else {
                return L10n.text(.tajweedChecksNotHeard, sounds(expected))
            }
        case let .madd(count, allowed):
            let allowedText = allowed.map(String.init).joined(separator: ", ")
            return L10n.text(.tajweedChecksMaddHeld, count, allowedText)
        case let .qalqalahNotHeard(letterID):
            return L10n.text(.tajweedChecksQalqalahNotHeard, letter(letterID))
        case let .shaddaNotHeard(letterID):
            return L10n.text(.tajweedChecksShaddaNotHeard, letter(letterID))
        }
    }

    public func sounds(_ ids: [Int]) -> String {
        ids.compactMap { sound(for: $0) }.joined(separator: " + ")
    }

    public func letter(_ id: Int) -> String {
        if (2...29).contains(id), tokens.indices.contains(id) {
            return tokens[id]
        }
        return sound(for: id) ?? ""
    }

    private func sound(for id: Int) -> String? {
        switch id {
        case 2...29:
            return tokens.indices.contains(id) ? tokens[id] : nil
        case 30:
            return L10n.text(.tajweedChecksSoundsNasal)
        case 31:
            return L10n.text(.tajweedChecksSoundsA)
        case 32:
            return L10n.text(.tajweedChecksSoundsI)
        case 33:
            return L10n.text(.tajweedChecksSoundsU)
        case 34:
            return L10n.text(.tajweedChecksSoundsAa)
        case 35:
            return L10n.text(.tajweedChecksSoundsIi)
        case 36:
            return L10n.text(.tajweedChecksSoundsUu)
        default:
            return nil
        }
    }
}
