import Foundation
import NoorRecitationQuranLab
import Testing

struct TajweedTableTests {
    @Test func matchesCleanVectorInputs() async throws {
        let url = try #require(
            Bundle.module.url(forResource: "engine-vectors", withExtension: "json", subdirectory: "Fixtures")
        )
        let data = try Data(contentsOf: url)
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let cases = try #require(root["cases"] as? [[String: Any]])

        let table = TajweedTable()
        var checked = 0
        var referencedRules: Set<String> = []

        for c in cases {
            guard (c["kind"] as? String) == "clean",
                  let ayahKey = c["ayah"] as? String,
                  let inputObj = c["input"] as? [String: Any] else {
                continue
            }
            let parts = ayahKey.split(separator: ":").compactMap { Int($0) }
            try #require(parts.count == 2)
            let entry = await table.ayah(surah: parts[0], ayah: parts[1])

            let expectedLengthening = (inputObj["lengthening"] as? [[String: Any]] ?? []).compactMap { item -> RecitationFeedbackEngine.LengtheningEntry? in
                guard let unit = (item["unit"] as? NSNumber)?.intValue,
                      let cls = item["class"] as? String else {
                    return nil
                }
                let scoring = (item["scoring"] as? [NSNumber] ?? []).map(\.intValue)
                return .init(unit: unit, maddClass: cls, scoring: scoring)
            }
            let expectedGeminate = (inputObj["geminate"] as? [NSNumber] ?? []).map(\.intValue)

            #expect(entry.lengthening == expectedLengthening, "lengthening mismatch for \(ayahKey)")
            #expect(entry.geminate == expectedGeminate, "geminate mismatch for \(ayahKey)")

            referencedRules.formUnion(entry.maddCiteRule.values)
            referencedRules.formUnion(entry.maddAaredRule.values)
            referencedRules.formUnion(entry.geminateCiteRule.values)
            referencedRules.formUnion(entry.qalqalahCiteRule.values)
            checked += 1
        }

        #expect(checked > 0)

        let allowedStatuses: Set<String> = ["quoted", "bayt", "on_cited_page", "located"]
        for ruleId in referencedRules {
            let info = try #require(await table.rule(ruleId), "missing rule info for \(ruleId)")
            if let row = info.row {
                let status = try #require(row["status"], "missing citation status for \(ruleId)")
                #expect(allowedStatuses.contains(status), "unexpected status \(status) for \(ruleId)")
            }
        }
    }

    @Test func tokensAndSHA256MatchFixtureCalibration() throws {
        let url = try #require(
            Bundle.module.url(forResource: "engine-vectors", withExtension: "json", subdirectory: "Fixtures")
        )
        let data = try Data(contentsOf: url)
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let calText = try #require(root["calibration"] as? String)
        let status = try CalibrationStatus(calibrationJSON: Data(calText.utf8), context: "c16_l128")

        let table = TajweedTable()
        #expect(table.tokens.count == 38)
        #expect(table.tokensSHA256.hasPrefix("66fe6eb8"))
        #expect(table.tokensSHA256 == status.tokensSHA256)
    }

    @Test func missingResourcesFailSafely() async {
        let table = TajweedTable(bundle: .main)
        #expect(table.tokens.isEmpty)
        #expect(await table.ayah(surah: 1, ayah: 1) == .empty)
        #expect(await table.rule("R180_TABEEI") == nil)
    }
}
