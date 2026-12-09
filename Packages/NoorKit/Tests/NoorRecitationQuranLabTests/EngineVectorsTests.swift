import Foundation
import NoorRecitationQuranLab
import Testing

/// Proves `RecitationFeedbackEngine` against Quran Lab's published engine vectors
/// (`https://sdk.quranlab.ai/engine-vectors/index.json`) across every case with heads.
struct EngineVectorsTests {
    @Test func passesAllPublishedEngineVectors() throws {
        let url = try #require(Bundle.module.url(forResource: "engine-vectors", withExtension: "json", subdirectory: "Fixtures"))
        let data = try Data(contentsOf: url)
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])

        let calText = try #require(root["calibration"] as? String)
        let baseCalObj = try #require(try JSONSerialization.jsonObject(with: Data(calText.utf8)) as? [String: Any])

        let tol = root["tolerance"] as? [String: Any] ?? [:]
        let tolLLR = (tol["llr"] as? NSNumber)?.doubleValue ?? 0.001
        let tolProb = (tol["probability"] as? NSNumber)?.doubleValue ?? 0.0001
        let tolRatio = (tol["ratio"] as? NSNumber)?.doubleValue ?? 0.001

        let presetsObj = root["presets"] as? [String: [String]] ?? [:]
        let sitePresets = presetsObj["sites"] ?? ["strict", "balanced", "sensitive", "very_sensitive"]
        let maddPresets = presetsObj["lengthening"] ?? ["strict", "balanced"]
        let wordPresets = presetsObj["word"] ?? ["strict", "general", "beginner"]

        let cases = try #require(root["cases"] as? [[String: Any]])
        var headsByCaseId: [String: [String: RecitationFeedbackEngine.HeadMatrix]] = [:]
        for c in cases {
            if let id = c["id"] as? String, let headsObj = c["heads"] as? [String: [String: Any]] {
                headsByCaseId[id] = try decodeHeads(headsObj)
            }
        }

        var evaluated = 0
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
            evaluated += 1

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

            let out = try RecitationFeedbackEngine.evaluate(.init(
                heads: heads,
                calibrationJSON: calData,
                context: context,
                units: units,
                lengthening: lengthening,
                geminate: geminate,
                sitePresets: sitePresets,
                lengtheningPresets: maddPresets,
                wordPresets: wordPresets,
                optIn: optIn
            ))

            // 1. Path & pathWord
            let expPath = (c["path"] as? [NSNumber] ?? []).map(\.intValue)
            let expPathWord = (c["path_word"] as? [NSNumber] ?? []).map(\.intValue)
            #expect(out.path == expPath, "path mismatch in \(caseId)")
            #expect(out.pathWord == expPathWord, "pathWord mismatch in \(caseId)")

            // 2. Spans (exact)
            let expSpans = (c["spans"] as? [[NSNumber]] ?? []).map {
                RecitationFeedbackEngine.Span(unit: $0[0].intValue, startFrame: $0[1].intValue, endFrame: $0[2].intValue)
            }
            #expect(out.spans == expSpans, "spans mismatch in \(caseId)")

            // 3. Sites & flags
            let expSites = c["sites"] as? [[String: Any]] ?? []
            #expect(out.sites.count == expSites.count, "site count mismatch in \(caseId)")
            for (gotSite, expSite) in zip(out.sites, expSites) {
                let expClasses = expSite["classes"] as? [String: [String: Any]] ?? [:]
                for (cls, expEval) in expClasses {
                    let gotEval = try #require(gotSite.classes[cls], "missing class \(cls) at site \(gotSite.index) in \(caseId)")
                    let expFused = (expEval["fused"] as? NSNumber)!.doubleValue
                    let expLLRA = (expEval["llr_log_probs"] as? NSNumber)!.doubleValue
                    let expLLRB = (expEval["llr_inter1"] as? NSNumber)!.doubleValue
                    #expect(abs(gotEval.fused - expFused) <= tolLLR, "fused mismatch \(caseId) site \(gotSite.index) \(cls): got \(gotEval.fused) exp \(expFused)")
                    #expect(abs(gotEval.llrLogProbs - expLLRA) <= tolLLR, "llrA mismatch \(caseId) site \(gotSite.index) \(cls)")
                    #expect(abs(gotEval.llrInter1 - expLLRB) <= tolLLR, "llrB mismatch \(caseId) site \(gotSite.index) \(cls)")
                }
                if let expFlagged = expSite["flagged"] as? [String: [String: Any]] {
                    for preset in sitePresets {
                        if let expPreset = expFlagged[preset] {
                            let expClsList = expPreset["classes"] as? [String] ?? []
                            let expSiteCls = expPreset["site_class"] as? String
                            #expect(gotSite.flaggedClasses[preset] == expClsList, "flagged classes mismatch \(caseId) site \(gotSite.index) \(preset)")
                            #expect(gotSite.siteClass[preset] ?? nil == expSiteCls, "site_class mismatch \(caseId) site \(gotSite.index) \(preset)")
                        }
                    }
                }
            }

            // 4. Madd
            if let expMadd = c["madd"] as? [String: Any] {
                let expItems = expMadd["items"] as? [[String: Any]] ?? []
                #expect(out.madd.items.count == expItems.count, "madd count mismatch in \(caseId)")
                for (gotItem, expItem) in zip(out.madd.items, expItems) {
                    if let expR = (expItem["ratio"] as? NSNumber)?.doubleValue {
                        let gotR = try #require(gotItem.ratio, "missing ratio in \(caseId)")
                        #expect(abs(gotR - expR) <= tolRatio, "madd ratio mismatch \(caseId) unit \(gotItem.unit)")
                    } else {
                        #expect(gotItem.ratio == nil)
                    }
                    if let expFlagged = expItem["flagged"] as? [String: Bool] {
                        for preset in maddPresets {
                            #expect(gotItem.flagged[preset] == expFlagged[preset], "madd flag mismatch \(caseId) unit \(gotItem.unit) \(preset)")
                        }
                    }
                }
            }

            // 5. Qalqalah
            let expQal = c["qalqalah"] as? [[String: Any]] ?? []
            #expect(out.qalqalah.count == expQal.count, "qalqalah count mismatch in \(caseId)")
            for (gotQ, expQ) in zip(out.qalqalah, expQal) {
                if let expP = (expQ["p_burst"] as? NSNumber)?.doubleValue {
                    let gotP = try #require(gotQ.pBurst)
                    #expect(abs(gotP - expP) <= tolProb, "qalqalah p_burst mismatch \(caseId) unit \(gotQ.unit)")
                } else {
                    #expect(gotQ.pBurst == nil)
                }
                if let expF = expQ["flagged"] as? [String: Bool] {
                    for preset in maddPresets {
                        #expect(gotQ.flagged[preset] == expF[preset], "qalqalah flag mismatch \(caseId) unit \(gotQ.unit) \(preset)")
                    }
                }
            }

            // 6. Gemination
            let expGem = c["gemination"] as? [[String: Any]] ?? []
            #expect(out.gemination.count == expGem.count, "gemination count mismatch in \(caseId)")
            for (gotG, expG) in zip(out.gemination, expGem) {
                if let expP = (expG["p_held"] as? NSNumber)?.doubleValue {
                    let gotP = try #require(gotG.pHeld)
                    #expect(abs(gotP - expP) <= tolProb, "gemination p_held mismatch \(caseId) unit \(gotG.unit)")
                } else {
                    #expect(gotG.pHeld == nil)
                }
                if let expF = expG["flagged"] as? [String: Bool] {
                    for preset in maddPresets {
                        #expect(gotG.flagged[preset] == expF[preset], "gemination flag mismatch \(caseId) unit \(gotG.unit) \(preset)")
                    }
                }
            }
        }

        #expect(evaluated == 29, "Expected all 29 cases with heads to be verified")
    }

    private func decodeHeads(_ dict: [String: [String: Any]]) throws -> [String: RecitationFeedbackEngine.HeadMatrix] {
        var result: [String: RecitationFeedbackEngine.HeadMatrix] = [:]
        for (name, h) in dict {
            let frames = (h["frames"] as? NSNumber)?.intValue ?? 0
            let classes = (h["classes"] as? NSNumber)?.intValue ?? 0
            let b64 = (h["float32le_base64"] as? String) ?? ""
            let raw = try #require(Data(base64Encoded: b64))
            let count = raw.count / 4
            var floats = [Float](repeating: 0, count: count)
            raw.withUnsafeBytes { buf in
                let ptr = buf.bindMemory(to: UInt32.self)
                for i in 0..<count {
                    floats[i] = Float(bitPattern: UInt32(littleEndian: ptr[i]))
                }
            }
            result[name] = RecitationFeedbackEngine.HeadMatrix(frames: frames, classes: classes, values: floats)
        }
        return result
    }

    private func setNested(_ dict: [String: Any], path: [String], value: Any) -> [String: Any] {
        guard let first = path.first else { return dict }
        var copy = dict
        if path.count == 1 {
            copy[first] = value
        } else {
            let sub = copy[first] as? [String: Any] ?? [:]
            copy[first] = setNested(sub, path: Array(path.dropFirst()), value: value)
        }
        return copy
    }
}
