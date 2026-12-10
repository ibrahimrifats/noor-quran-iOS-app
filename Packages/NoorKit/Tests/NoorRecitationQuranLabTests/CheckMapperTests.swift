import Foundation
import NoorRecitation
@testable import NoorRecitationQuranLab
import Testing

struct CheckMapperTests {
    @Test func optInMatchesDesignSpec() {
        let expected: Set<String> = [
            "vowel_sub", "vowel_del", "vowel_ins",
            "short_to_long", "long_to_short",
            "cons_sub", "cons_del",
            "madd", "qalqalah", "gemination",
        ]
        #expect(CheckMapper.optIn(for: RecitationOptions(showsUnvalidatedChecks: true)) == expected)
        #expect(CheckMapper.optIn(for: RecitationOptions(showsUnvalidatedChecks: false)).isEmpty)
        #expect(!expected.contains("insertion"))
        #expect(!expected.contains("lazim"))
        #expect(!expected.contains("word"))
    }

    @Test func mapsAllPublishedFixtureCasesAtStrict() throws {
        let url = try #require(
            Bundle.module.url(forResource: "engine-vectors", withExtension: "json", subdirectory: "Fixtures")
        )
        let data = try Data(contentsOf: url)
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let calText = try #require(root["calibration"] as? String)
        let baseCalObj = try #require(try JSONSerialization.jsonObject(with: Data(calText.utf8)) as? [String: Any])
        let cases = try #require(root["cases"] as? [[String: Any]])

        var headsByCaseId: [String: [String: RecitationFeedbackEngine.HeadMatrix]] = [:]
        for c in cases {
            if let id = c["id"] as? String, let headsObj = c["heads"] as? [String: [String: Any]] {
                headsByCaseId[id] = try decodeHeads(headsObj)
            }
        }

        var checked = 0
        for c in cases {
            let caseId = (c["id"] as? String) ?? "unknown"
            let heads: [String: RecitationFeedbackEngine.HeadMatrix]
            if let own = headsByCaseId[caseId] {
                heads = own
            } else if let refId = c["heads_from"] as? String, let shared = headsByCaseId[refId] {
                heads = shared
            } else {
                continue
            }
            checked += 1

            let context = try #require(c["context"] as? String)
            let inputObj = try #require(c["input"] as? [String: Any])
            let units = (inputObj["units"] as? [NSNumber] ?? []).map(\.intValue)
            let lengthening = (inputObj["lengthening"] as? [[String: Any]] ?? []).compactMap { item -> RecitationFeedbackEngine.LengtheningEntry? in
                guard let u = (item["unit"] as? NSNumber)?.intValue,
                      let cls = item["class"] as? String else { return nil }
                let scoring = (item["scoring"] as? [NSNumber] ?? []).map(\.intValue)
                return .init(unit: u, maddClass: cls, scoring: scoring)
            }
            let geminate = (inputObj["geminate"] as? [NSNumber] ?? []).map(\.intValue)
            let optIn = Set(c["opt_in"] as? [String] ?? [])

            var calCopy = baseCalObj
            if let changes = c["calibration_changes"] as? [String: Any], !changes.isEmpty {
                for (dotPath, val) in changes {
                    calCopy = setNested(calCopy, path: dotPath.split(separator: ".").map(String.init), value: val)
                }
            }
            let calData = try JSONSerialization.data(withJSONObject: calCopy)
            let calStatus = try CalibrationStatus(calibrationJSON: calData, context: context)

            let output = try RecitationFeedbackEngine.evaluate(.init(
                heads: heads,
                calibrationJSON: calData,
                context: context,
                units: units,
                lengthening: lengthening,
                geminate: geminate,
                sitePresets: ["strict"],
                lengtheningPresets: ["strict"],
                wordPresets: ["strict"],
                optIn: optIn
            ))

            let checks = CheckMapper.map(
                output: output,
                status: calStatus,
                ayah: .empty,
                rule: { _ in nil }
            )

            let siteChecks = checks.filter { $0.category != .tajweed }
            let expectedSiteFlags = output.mustFlag["strict"] ?? []
            #expect(siteChecks.count == expectedSiteFlags.count, "site check count mismatch in \(caseId)")

            for site in output.sites {
                guard let rawCls = site.siteClass["strict"], let cls = rawCls,
                      let eval = site.classes[cls] else { continue }
                let found = try #require(
                    siteChecks.first { $0.id == "\(cls)@\(site.index)" },
                    "missing site check \(cls)@\(site.index) in \(caseId)"
                )
                #expect(found.kind == .heardAs(expected: site.window, heard: eval.alternative))
                #expect(found.wordIndex == site.word)
                #expect(found.isValidated == false)
            }

            let maddChecks = checks.filter { $0.checkID == "madd" || $0.checkID == "lazim" }
            let expectedMadd = output.madd.items.filter { $0.flagged["strict"] == true && ($0.count["strict"] ?? nil) != nil }
            #expect(maddChecks.count == expectedMadd.count, "madd check count mismatch in \(caseId)")
            for item in expectedMadd {
                let id = "\(item.maddClass == "lazim" ? "lazim" : "madd")@\(item.unit)"
                let found = try #require(maddChecks.first { $0.id == id })
                #expect(found.wordIndex == output.pathWord[item.unit])
                #expect(found.isValidated == false)
            }

            let qalChecks = checks.filter { $0.checkID == "qalqalah" }
            let expectedQal = output.qalqalah.filter { $0.flagged["strict"] == true }
            #expect(qalChecks.count == expectedQal.count, "qalqalah count mismatch in \(caseId)")
            for item in expectedQal {
                let found = try #require(qalChecks.first { $0.id == "qalqalah@\(item.unit)" })
                #expect(found.wordIndex == output.pathWord[item.unit])
                #expect(found.isValidated == false)
            }

            let gemChecks = checks.filter { $0.checkID == "gemination" }
            let expectedGem = output.gemination.filter { $0.flagged["strict"] == true }
            #expect(gemChecks.count == expectedGem.count, "gemination count mismatch in \(caseId)")
            for item in expectedGem {
                let found = try #require(gemChecks.first { $0.id == "gemination@\(item.unit)" })
                #expect(found.wordIndex == output.pathWord[item.unit])
                #expect(found.isValidated == false)
            }
        }
        #expect(checked > 0)
    }

    @Test func maddAaredAtStopUsesAaredRuleAndRespectsRemark() throws {
        let calJSON = """
        {
          "contexts": {
            "c16_l128": {
              "madd": { "status": "unverified" }
            }
          }
        }
        """
        let status = try CalibrationStatus(calibrationJSON: Data(calJSON.utf8), context: "c16_l128")

        let aaredItem = RecitationFeedbackEngine.MaddItemResult(
            unit: 2,
            maddClass: "free",
            scoring: [2, 4, 6],
            aaredAtStop: true,
            ratio: 1.5,
            count: ["strict": 1],
            flagged: ["strict": true]
        )
        let normalItem = RecitationFeedbackEngine.MaddItemResult(
            unit: 5,
            maddClass: "free",
            scoring: [4, 5],
            aaredAtStop: false,
            ratio: 2.0,
            count: ["strict": 2],
            flagged: ["strict": true]
        )
        let output = RecitationFeedbackEngine.Output(
            path: [2, 31, 34, 3, 31, 34],
            pathWord: [0, 0, 0, 1, 1, 1],
            sites: [],
            words: nil,
            spans: [],
            madd: .init(shortVowelMedianFrames: 5.0, items: [aaredItem, normalItem]),
            qalqalah: [],
            gemination: [],
            mustFlag: [:]
        )

        let ayah = AyahTajweed(
            maddCiteRule: [2: "R186_MUNFASIL", 5: "R186_MUNFASIL"],
            maddAaredRule: [2: "R189_AARED"]
        )
        let rules: [String: RuleInfo] = [
            "R189_AARED": RuleInfo(
                nameAr: "",
                nameEn: "Madd Aared",
                row: [
                    "work": "Al-Nashr",
                    "status": "quoted",
                    "excerpt": "should be hidden",
                    "remark": "see note",
                ]
            ),
            "R186_MUNFASIL": RuleInfo(
                nameAr: "",
                nameEn: "Madd Munfasil",
                row: [
                    "work": "Al-Nashr",
                    "status": "quoted",
                    "excerpt": "visible excerpt",
                ]
            ),
        ]

        let checks = CheckMapper.map(output: output, status: status, ayah: ayah) { rules[$0] }
        #expect(checks.count == 2)
        #expect(checks[0].ruleNameEn == "Madd Aared")
        #expect(checks[0].citation?.excerpt == nil)
        #expect(checks[1].ruleNameEn == "Madd Munfasil")
        #expect(checks[1].citation?.excerpt == "visible excerpt")
    }

    // MARK: - Helpers

    private func decodeHeads(_ obj: [String: [String: Any]]) throws -> [String: RecitationFeedbackEngine.HeadMatrix] {
        var result: [String: RecitationFeedbackEngine.HeadMatrix] = [:]
        for (name, h) in obj {
            let shape = try #require(h["shape"] as? [NSNumber])
            let b64 = try #require(h["f32_le_b64"] as? String)
            let raw = try #require(Data(base64Encoded: b64))
            let floats = raw.withUnsafeBytes { buf -> [Float] in
                Array(buf.bindMemory(to: Float.self))
            }
            result[name] = .init(frames: shape[0].intValue, classes: shape[1].intValue, values: floats)
        }
        return result
    }

    private func setNested(_ dict: [String: Any], path: [String], value: Any) -> [String: Any] {
        guard let first = path.first else { return dict }
        var copy = dict
        if path.count == 1 {
            copy[first] = value
            return copy
        }
        let child = copy[first] as? [String: Any] ?? [:]
        copy[first] = setNested(child, path: Array(path.dropFirst()), value: value)
        return copy
    }
}
