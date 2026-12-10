import FeatureReader
import NoorRecitation
import Testing

struct RecitationCheckTextTests {
    private let formatter = RecitationCheckText(tokens: MockPronunciationEngine.sampleTokens)

    @Test func rendersConsonantAndVowelTokensWithPlusSeparator() {
        #expect(formatter.letter(22) == "q")
        #expect(formatter.letter(24) == "l")
        #expect(formatter.letter(99) == "")

        let rendered = formatter.sounds([13, 31, 30, 34])
        let parts = rendered.components(separatedBy: " + ")
        #expect(parts.count == 4)
        #expect(parts[0] == "s")
        #expect(!parts[1].isEmpty)
        #expect(!parts[2].isEmpty)
        #expect(!parts[3].isEmpty)

        // Blank (0), word bar (1), and foreign (37) are omitted.
        #expect(formatter.sounds([0, 1, 22, 37]) == "q")
    }

    @Test func formatsHeardInsteadForSubstitution() {
        let check = RecitationCheck(
            id: "cons_sub@0",
            checkID: "cons_sub",
            category: .letters,
            kind: .heardAs(expected: [13, 31], heard: [15, 31]),
            wordIndex: 0,
            isValidated: false
        )
        let line = formatter.line(for: check)
        #expect(line.contains("ṣ"))
        #expect(line.contains("s"))
    }

    @Test func formatsNotHeardForDeletions() {
        let emptyHeard = RecitationCheck(
            id: "cons_del@1",
            checkID: "cons_del",
            category: .letters,
            kind: .heardAs(expected: [22], heard: []),
            wordIndex: 0,
            isValidated: false
        )
        let shorterHeard = RecitationCheck(
            id: "vowel_del@2",
            checkID: "vowel_del",
            category: .harakat,
            kind: .heardAs(expected: [24, 32], heard: [24]),
            wordIndex: 1,
            isValidated: false
        )

        #expect(formatter.line(for: emptyHeard).contains("q"))
        #expect(formatter.line(for: shorterHeard).contains("l + "))
    }

    @Test func formatsMaddQalqalahAndShadda() {
        let madd = RecitationCheck(
            id: "madd@3",
            checkID: "madd",
            category: .tajweed,
            kind: .madd(count: 2, allowed: [4, 5]),
            wordIndex: 2,
            isValidated: false
        )
        let qalqalah = RecitationCheck(
            id: "qalqalah@4",
            checkID: "qalqalah",
            category: .tajweed,
            kind: .qalqalahNotHeard(letter: 22),
            wordIndex: 1,
            isValidated: false
        )
        let shadda = RecitationCheck(
            id: "gemination@5",
            checkID: "gemination",
            category: .tajweed,
            kind: .shaddaNotHeard(letter: 24),
            wordIndex: 1,
            isValidated: false
        )

        let maddLine = formatter.line(for: madd)
        #expect(maddLine.contains("2"))
        #expect(maddLine.contains("4, 5"))
        #expect(formatter.line(for: qalqalah).contains("q"))
        #expect(formatter.line(for: shadda).contains("l"))
    }
}
