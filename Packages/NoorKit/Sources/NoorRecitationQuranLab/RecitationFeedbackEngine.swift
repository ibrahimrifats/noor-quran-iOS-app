import Foundation

/// Exact Swift implementation of Quran Lab's documented calibrated feedback
/// engine (`https://sdk.quranlab.ai/skills/quranlab-sdk/ref/engine.md`).
///
/// Computes in double precision over the whole take's heads after `session.finish()`.
/// Never diffs decoded text against the ayah; every threshold and weight comes
/// from the loaded model's `calibration.json`.
public enum RecitationFeedbackEngine {
    public struct HeadMatrix: Sendable {
        public let frames: Int
        public let classes: Int
        public let values: [Float]

        public init(frames: Int, classes: Int, values: [Float]) {
            self.frames = frames
            self.classes = classes
            self.values = values
        }
    }

    public struct LengtheningEntry: Sendable, Hashable {
        public let unit: Int
        public let maddClass: String
        public let scoring: [Int]

        public init(unit: Int, maddClass: String, scoring: [Int]) {
            self.unit = unit
            self.maddClass = maddClass
            self.scoring = scoring
        }
    }

    public struct Input: Sendable {
        public let heads: [String: HeadMatrix]
        public let calibrationJSON: Data
        public let context: String
        public let units: [Int]
        public let lengthening: [LengtheningEntry]
        public let geminate: [Int]
        public let sitePresets: [String]
        public let lengtheningPresets: [String]
        public let wordPresets: [String]
        public let optIn: Set<String>

        public init(
            heads: [String: HeadMatrix],
            calibrationJSON: Data,
            context: String,
            units: [Int],
            lengthening: [LengtheningEntry] = [],
            geminate: [Int] = [],
            sitePresets: [String] = ["strict"],
            lengtheningPresets: [String] = ["strict"],
            wordPresets: [String] = ["strict"],
            optIn: Set<String> = []
        ) {
            self.heads = heads
            self.calibrationJSON = calibrationJSON
            self.context = context
            self.units = units
            self.lengthening = lengthening
            self.geminate = geminate
            self.sitePresets = sitePresets
            self.lengtheningPresets = lengtheningPresets
            self.wordPresets = wordPresets
            self.optIn = optIn
        }
    }

    public struct ClassEval: Sendable {
        public let alternative: [Int]
        public let llrLogProbs: Double
        public let llrInter1: Double
        public let fused: Double
    }

    public struct SiteResult: Sendable {
        public let index: Int
        public let window: [Int]
        public let word: Int
        public let classes: [String: ClassEval]
        public let flaggedClasses: [String: [String]]
        public let siteClass: [String: String?]
    }

    public struct WordResult: Sendable {
        public let word: Int
        public let fused: Double
        public let alternative: [Int]
        public let cls: String
        public let flagged: [String: Bool]
    }

    public struct Span: Sendable, Equatable {
        public let unit: Int
        public let startFrame: Int
        public let endFrame: Int

        public init(unit: Int, startFrame: Int, endFrame: Int) {
            self.unit = unit
            self.startFrame = startFrame
            self.endFrame = endFrame
        }
    }

    public struct MaddItemResult: Sendable {
        public let unit: Int
        public let maddClass: String
        public let scoring: [Int]
        public let aaredAtStop: Bool
        public let ratio: Double?
        public let count: [String: Int?]
        public let flagged: [String: Bool]
    }

    public struct MaddResult: Sendable {
        public let shortVowelMedianFrames: Double?
        public let items: [MaddItemResult]
    }

    public struct QalqalahResult: Sendable {
        public let unit: Int
        public let pBurst: Double?
        public let flagged: [String: Bool]
    }

    public struct GeminationResult: Sendable {
        public let unit: Int
        public let pHeld: Double?
        public let flagged: [String: Bool]
    }

    public struct Output: Sendable {
        public let path: [Int]
        public let pathWord: [Int]
        public let sites: [SiteResult]
        public let words: [WordResult]?
        public let spans: [Span]
        public let madd: MaddResult
        public let qalqalah: [QalqalahResult]
        public let gemination: [GeminationResult]
        public let mustFlag: [String: [(Int, String)]]
    }

    private static let negInf = -Double.infinity
    private static let qalqalahIDs: Set<Int> = [3, 6, 9, 17, 22]

    public static func evaluate(_ input: Input) throws -> Output {
        let calObj = try JSONSerialization.jsonObject(with: input.calibrationJSON) as? [String: Any] ?? [:]
        let contextsObj = calObj["contexts"] as? [String: Any] ?? [:]
        let ctxObj = contextsObj[input.context] as? [String: Any] ?? [:]

        // Step 1: Path without word bars (id 1)
        var path: [Int] = []
        var pathWord: [Int] = []
        var wordIdx = 0
        for u in input.units {
            if u == 1 {
                wordIdx += 1
            } else {
                path.append(u)
                pathWord.append(wordIdx)
            }
        }

        // Step 2: Heads A (log_probs) and B (inter1_log_probs with word bar folded into blank)
        guard let headA = input.heads["log_probs"],
              let headB = input.heads["inter1_log_probs"] else {
            return Output(
                path: path, pathWord: pathWord, sites: [], words: nil, spans: [],
                madd: MaddResult(shortVowelMedianFrames: nil, items: []),
                qalqalah: [], gemination: [], mustFlag: [:]
            )
        }

        let matA = toDoubleMatrix(headA, foldBarToBlank: false)
        let matB = toDoubleMatrix(headB, foldBarToBlank: true)

        // Step 3: Precompute forward & backward tables on P for A and B
        let ctcA = CTCContext(mat: matA, frames: headA.frames, classes: headA.classes, path: path)
        let ctcB = CTCContext(mat: matB, frames: headB.frames, classes: headB.classes, path: path)

        let fusionObj = (ctxObj["fusion"] as? [String: Any]) ?? (calObj["fusion"] as? [String: Any]) ?? [:]
        // Typed once here, not cast from `Any` per alternative (thousands per take).
        let fusionA: [String: Double] = (fusionObj["a"] as? [String: Any] ?? [:])
            .compactMapValues { ($0 as? NSNumber)?.doubleValue }
        let defaultA = fusionA["default"] ?? 0.5
        let clipArr = fusionObj["clip"] as? [NSNumber]
        let clipLo = clipArr?.first?.doubleValue ?? -30.0
        let clipHi = (clipArr != nil && clipArr!.count >= 2) ? clipArr![1].doubleValue : 30.0

        let classOrder = (calObj["classes"] as? [String])
            ?? (ctxObj["classes"] as? [String])
            ?? ["cons_sub", "cons_del", "vowel_sub", "vowel_del", "vowel_ins", "short_to_long", "long_to_short"]
        let sitesCal = ctxObj["sites"] as? [String: Any] ?? [:]

        // Steps 4–9: Sites, alternatives, evidence, flags
        var siteResults: [SiteResult] = []
        var mustFlag: [String: [(Int, String)]] = [:]
        for p in input.sitePresets { mustFlag[p] = [] }

        for i in 0..<path.count {
            let u = path[i]
            guard (2...29).contains(u) else { continue }
            let hasFollowingVowel = (i + 1 < path.count) && (31...36).contains(path[i + 1])
            let winEnd = hasFollowingVowel ? i + 2 : i + 1
            let window = Array(path[i..<winEnd])

            let alts = generateAlternatives(window: window)
            var bestByClass: [String: ClassEval] = [:]

            for (altWin, cls) in alts {
                let llrARaw = ctcA.llr(replaceStart: i, replaceEnd: winEnd, with: altWin)
                let llrBRaw = ctcB.llr(replaceStart: i, replaceEnd: winEnd, with: altWin)

                let a = fusionA[cls] ?? defaultA
                var fused = a * llrARaw + (1.0 - a) * llrBRaw
                if !fused.isFinite { fused = -30.0 }
                fused = min(max(fused, clipLo), clipHi)

                let llrAClipped = min(max(llrARaw.isFinite ? llrARaw : -30.0, clipLo), clipHi)
                let llrBClipped = min(max(llrBRaw.isFinite ? llrBRaw : -30.0, clipLo), clipHi)

                if let existing = bestByClass[cls] {
                    if fused > existing.fused {
                        bestByClass[cls] = ClassEval(alternative: altWin, llrLogProbs: llrAClipped, llrInter1: llrBClipped, fused: fused)
                    }
                } else {
                    bestByClass[cls] = ClassEval(alternative: altWin, llrLogProbs: llrAClipped, llrInter1: llrBClipped, fused: fused)
                }
            }

            var flaggedByPreset: [String: [String]] = [:]
            var siteClassByPreset: [String: String?] = [:]

            for preset in input.sitePresets {
                var flagged: [String] = []
                for cls in classOrder {
                    guard let eval = bestByClass[cls],
                          let clsObj = sitesCal[cls] as? [String: Any] else { continue }
                    let status = clsObj["status"] as? String ?? "off"
                    guard statusAllows(status, checkName: cls, optIn: input.optIn) else { continue }
                    let thresholds = clsObj["thresholds"] as? [String: Any] ?? [:]
                    guard let tau = (thresholds[preset] as? NSNumber)?.doubleValue else { continue }
                    if eval.fused > tau {
                        flagged.append(cls)
                    }
                }
                flaggedByPreset[preset] = flagged

                // Site's winning class: largest fused, tie broken by calibration's `classes` order
                var winner: String?
                var winnerVal = -Double.infinity
                for cls in flagged {
                    guard let val = bestByClass[cls]?.fused else { continue }
                    if winner == nil || val > winnerVal {
                        winner = cls
                        winnerVal = val
                    }
                }
                siteClassByPreset[preset] = winner
                if let winner {
                    mustFlag[preset, default: []].append((i, winner))
                }
            }

            siteResults.append(SiteResult(
                index: i,
                window: window,
                word: pathWord[i],
                classes: bestByClass,
                flaggedClasses: flaggedByPreset,
                siteClass: siteClassByPreset
            ))
        }

        // Step 14: Per-word readout (when context has `word` block)
        var wordResults: [WordResult]? = nil
        if let wordCal = ctxObj["word"] as? [String: Any] {
            let wordStatus = wordCal["status"] as? String ?? "off"
            let wordAllowed = statusAllows(wordStatus, checkName: "word", optIn: input.optIn)
            let wordFloor = (wordCal["floor"] as? NSNumber)?.doubleValue ?? -Double.infinity
            let wordPresetsObj = wordCal["presets"] as? [String: Any] ?? [:]

            var wordsOut: [WordResult] = []
            let maxWord = pathWord.last ?? -1
            for w in 0...max(0, maxWord) {
                let indices = pathWord.enumerated().compactMap { $0.element == w ? $0.offset : nil }
                guard let firstIdx = indices.first, let lastIdx = indices.last else { continue }
                let winEnd = lastIdx + 1
                let window = Array(path[firstIdx..<winEnd])
                let alts = generateAlternatives(window: window).filter { !$0.0.isEmpty }

                var bestFused = -Double.infinity
                var bestAlt: [Int] = []
                var bestCls = ""

                for (altWin, cls) in alts {
                    let llrARaw = ctcA.llr(replaceStart: firstIdx, replaceEnd: winEnd, with: altWin)
                    let llrBRaw = ctcB.llr(replaceStart: firstIdx, replaceEnd: winEnd, with: altWin)
                    let a = fusionA[cls] ?? defaultA
                    var fused = a * llrARaw + (1.0 - a) * llrBRaw
                    if !fused.isFinite { fused = -30.0 }
                    fused = min(max(fused, clipLo), clipHi)
                    if fused > bestFused {
                        bestFused = fused
                        bestAlt = altWin
                        bestCls = cls
                    }
                }

                var flaggedMap: [String: Bool] = [:]
                for preset in input.wordPresets {
                    if wordAllowed,
                       let pObj = wordPresetsObj[preset] as? [String: Any],
                       let tau = (pObj["tau"] as? NSNumber)?.doubleValue {
                        flaggedMap[preset] = bestFused >= max(tau, wordFloor)
                    } else {
                        flaggedMap[preset] = false
                    }
                }
                wordsOut.append(WordResult(word: w, fused: bestFused, alternative: bestAlt, cls: bestCls, flagged: flaggedMap))
            }
            wordResults = wordsOut
        }

        // Step 10: Viterbi alignment on timing_log_probs
        let spans: [Span]
        if let timingHead = input.heads["timing_log_probs"] {
            spans = alignTimingViterbi(head: timingHead, path: path, pathWord: pathWord)
        } else {
            spans = []
        }
        let spanByUnit = Dictionary(uniqueKeysWithValues: spans.map { ($0.unit, $0) })

        // Step 11: Lengthening (madd)
        let maddResult = evaluateMadd(
            path: path,
            pathWord: pathWord,
            lengthening: input.lengthening,
            spanByUnit: spanByUnit,
            maddCal: ctxObj["madd"] as? [String: Any] ?? [:],
            presets: input.lengtheningPresets,
            optIn: input.optIn
        )

        // Step 12: Qalqalah
        let qalqalahResults = evaluateQalqalah(
            path: path,
            spanByUnit: spanByUnit,
            attrHead: input.heads["attr_qalqalah"],
            qalCal: ctxObj["qalqalah"] as? [String: Any] ?? [:],
            presets: input.lengtheningPresets,
            optIn: input.optIn
        )

        // Step 13: Gemination (shadda)
        let gemResults = evaluateGemination(
            geminate: input.geminate,
            spanByUnit: spanByUnit,
            gemHead: input.heads["gem"],
            gemCal: ctxObj["gemination"] as? [String: Any] ?? [:],
            presets: input.lengtheningPresets,
            optIn: input.optIn
        )

        return Output(
            path: path,
            pathWord: pathWord,
            sites: siteResults,
            words: wordResults,
            spans: spans,
            madd: maddResult,
            qalqalah: qalqalahResults,
            gemination: gemResults,
            mustFlag: mustFlag
        )
    }

    // MARK: - Helpers

    private static func statusAllows(_ status: String, checkName: String, optIn: Set<String>) -> Bool {
        switch status {
        case "validated": return true
        case "experimental", "unverified": return optIn.contains(checkName)
        default: return false
        }
    }

    private static func toDoubleMatrix(_ head: HeadMatrix, foldBarToBlank: Bool) -> [Double] {
        var out = head.values.map { Double($0) }
        if foldBarToBlank {
            let C = head.classes
            for t in 0..<head.frames {
                let base = t * C
                out[base] = logSumExp(out[base], out[base + 1])
                out[base + 1] = negInf
            }
        }
        return out
    }

    @inline(__always)
    private static func logSumExp(_ a: Double, _ b: Double) -> Double {
        if a == negInf { return b }
        if b == negInf { return a }
        if a > b { return a + log1p(exp(b - a)) }
        return b + log1p(exp(a - b))
    }

    private static func generateAlternatives(window: [Int]) -> [([Int], String)] {
        var out: [([Int], String)] = []
        for pos in 0..<window.count {
            let u = window[pos]
            let isVowel = (31...36).contains(u)
            let range = isVowel ? (31...36) : (2...30)

            // 1. Substitutions in ascending order
            for rep in range where rep != u {
                var alt = window
                alt[pos] = rep
                out.append((alt, classifySub(from: u, to: rep)))
            }

            // 2. Deletion
            var del = window
            del.remove(at: pos)
            out.append((del, isVowel ? "vowel_del" : "cons_del"))

            // 3. Vowel insertion after consonant/ikhfa with no vowel after it in window
            if !isVowel {
                let nextIsVowel = (pos + 1 < window.count) && (31...36).contains(window[pos + 1])
                if !nextIsVowel {
                    for v in 31...36 {
                        var ins = window
                        ins.insert(v, at: pos + 1)
                        out.append((ins, "vowel_ins"))
                    }
                }
            }
        }
        return out
    }

    private static func classifySub(from u: Int, to rep: Int) -> String {
        if (31...36).contains(u) && (31...36).contains(rep) {
            if rep == u + 3 { return "short_to_long" }
            if u == rep + 3 { return "long_to_short" }
            return "vowel_sub"
        }
        return "cons_sub"
    }

    // MARK: - Exact CTC Forward/Backward Context

    private final class CTCContext {
        let mat: [Double]
        let T: Int
        let C: Int
        let path: [Int]
        let baseLL: Double
        // Extended sequence: [0, p0, 0, p1, ..., p_{L-1}, 0], length S = 2*L + 1
        let ext: [Int]
        let S: Int
        let alpha: [Double] // T * S
        let beta: [Double]  // T * S

        init(mat: [Double], frames: Int, classes: Int, path: [Int]) {
            self.mat = mat
            self.T = frames
            self.C = classes
            self.path = path
            let L = path.count
            var ext = [Int](repeating: 0, count: 2 * L + 1)
            for i in 0..<L { ext[2 * i + 1] = path[i] }
            self.ext = ext
            self.S = ext.count

            guard T > 0 else {
                self.alpha = []
                self.beta = []
                self.baseLL = negInf
                return
            }

            var alpha = [Double](repeating: negInf, count: T * S)
            alpha[0] = mat[0]
            if S > 1 { alpha[1] = mat[ext[1]] }

            for t in 1..<T {
                let row = t * C
                let prev = (t - 1) * S
                let cur = t * S
                for s in 0..<S {
                    var acc = alpha[prev + s]
                    if s >= 1 { acc = logSumExp(acc, alpha[prev + s - 1]) }
                    if s >= 2 && ext[s] != 0 && ext[s] != ext[s - 2] {
                        acc = logSumExp(acc, alpha[prev + s - 2])
                    }
                    alpha[cur + s] = acc + mat[row + ext[s]]
                }
            }

            let lastRow = (T - 1) * S
            if S == 1 {
                self.baseLL = alpha[lastRow]
            } else {
                self.baseLL = logSumExp(alpha[lastRow + S - 1], alpha[lastRow + S - 2])
            }

            var beta = [Double](repeating: negInf, count: T * S)
            beta[lastRow + S - 1] = 0
            if S > 1 { beta[lastRow + S - 2] = 0 }

            if T >= 2 {
                for t in stride(from: T - 2, through: 0, by: -1) {
                    let nextMatRow = (t + 1) * C
                    let next = (t + 1) * S
                    let cur = t * S
                    for s in 0..<S {
                        var acc = beta[next + s] + mat[nextMatRow + ext[s]]
                        if s + 1 < S {
                            acc = logSumExp(acc, beta[next + s + 1] + mat[nextMatRow + ext[s + 1]])
                        }
                        if s + 2 < S && ext[s] != 0 && ext[s] != ext[s + 2] {
                            acc = logSumExp(acc, beta[next + s + 2] + mat[nextMatRow + ext[s + 2]])
                        }
                        beta[cur + s] = acc
                    }
                }
            }

            self.alpha = alpha
            self.beta = beta
        }

        /// Exact full-sequence LLR for replacing `path[replaceStart..<replaceEnd]` with `replacement`.
        func llr(replaceStart: Int, replaceEnd: Int, with replacement: [Int]) -> Double {
            guard T > 0 else { return negInf }
            // Window states in extended sequence: [blank_before, r0, 0, r1, ..., r_{K-1}, blank_after]
            // `preBlankIdx` = 2 * replaceStart (the blank right before path[replaceStart])
            // `postBlankIdx` = 2 * replaceEnd (the blank right after path[replaceEnd - 1])
            let preUnitIdx = 2 * replaceStart - 1 // < 0 if window starts at 0
            let preBlankIdx = 2 * replaceStart
            let postBlankIdx = 2 * replaceEnd
            let postUnitIdx = 2 * replaceEnd + 1  // >= S if window reaches end

            let K = replacement.count
            let W = 2 * K + 1 // window extended states: 0 is preBlank, W-1 is postBlank
            var wExt = [Int](repeating: 0, count: W)
            for k in 0..<K { wExt[2 * k + 1] = replacement[k] }

            // If K == 0 (entire window deleted), we just join pre and post directly over every frame!
            let prevUnitToken = preUnitIdx >= 0 ? ext[preUnitIdx] : 0
            let nextUnitToken = postUnitIdx < S ? ext[postUnitIdx] : 0

            var dp = [Double](repeating: negInf, count: W)
            var nextDp = [Double](repeating: negInf, count: W)

            // t = 0
            if replaceStart == 0 {
                dp[0] = mat[0]
                if W > 1 { dp[1] = mat[wExt[1]] }
            }
            // Note: if replaceStart > 0, no path can be inside the window at t=0 (must pass preUnit first).

            var totalLL = negInf
            if T == 1 {
                if replaceEnd == path.count {
                    totalLL = dp[W - 1]
                    if W > 1 { totalLL = logSumExp(totalLL, dp[W - 2]) }
                }
                return totalLL - baseLL
            }

            for t in 1..<T {
                let row = t * C
                let prevAlpha = (t - 1) * S

                // Compute dp for frame t
                for j in 0..<W {
                    var acc = dp[j]
                    if j >= 1 { acc = logSumExp(acc, dp[j - 1]) }
                    if j >= 2 && wExt[j] != 0 && wExt[j] != wExt[j - 2] {
                        acc = logSumExp(acc, dp[j - 2])
                    }
                    // Entry from prefix at frame t-1 into window state j=0 (preBlank) or j=1 (first unit of replacement)
                    if preUnitIdx >= 0 {
                        if j == 0 {
                            acc = logSumExp(acc, alpha[prevAlpha + preUnitIdx])
                        } else if j == 1 && wExt[1] != prevUnitToken {
                            acc = logSumExp(acc, alpha[prevAlpha + preUnitIdx])
                        }
                    }
                    nextDp[j] = acc + mat[row + wExt[j]]
                }

                // Swap
                swap(&dp, &nextDp)

                // Exit from window at frame t-1 into postUnit at frame t (only if postUnit exists)
                if postUnitIdx < S {
                    // Use previous frame's dp (now in nextDp)
                    var enterPost = nextDp[W - 1] // from postBlank
                    if W > 1 && nextUnitToken != wExt[W - 2] {
                        enterPost = logSumExp(enterPost, nextDp[W - 2]) // skip postBlank from last replacement unit
                    }
                    if W == 1 && preUnitIdx >= 0 && nextUnitToken != prevUnitToken {
                        // Entire window was deleted: direct skip from preUnit to postUnit!
                        enterPost = logSumExp(enterPost, alpha[prevAlpha + preUnitIdx])
                    }
                    let mass = enterPost + mat[row + nextUnitToken] + beta[t * S + postUnitIdx]
                    totalLL = logSumExp(totalLL, mass)
                }
            }

            // If window reaches the end of the path, add final frame mass
            if replaceEnd == path.count {
                let endMass = W > 1 ? logSumExp(dp[W - 1], dp[W - 2]) : dp[W - 1]
                totalLL = logSumExp(totalLL, endMass)
                if W == 1 && preUnitIdx >= 0 {
                    // Entire suffix deleted: could end directly at preUnit at T-1
                    totalLL = logSumExp(totalLL, alpha[(T - 1) * S + preUnitIdx])
                }
            } else if postUnitIdx >= S {
                // postBlank is the very last state
                totalLL = logSumExp(totalLL, dp[W - 1])
            }
            _ = preBlankIdx
            _ = postBlankIdx
            return totalLL - baseLL
        }
    }

    // MARK: - Step 10: Timing Viterbi

    private static func alignTimingViterbi(head: HeadMatrix, path: [Int], pathWord: [Int]) -> [Span] {
        let T = head.frames
        let C = head.classes
        guard T > 0, !path.isEmpty else { return [] }

        // States: blank, word0 units, blank, word1 units, ..., blank
        var stateToken: [Int] = [0]
        var stateUnitIdx: [Int?] = [nil]
        for i in 0..<path.count {
            if i > 0 && pathWord[i] != pathWord[i - 1] {
                stateToken.append(0)
                stateUnitIdx.append(nil)
            }
            stateToken.append(path[i])
            stateUnitIdx.append(i)
        }
        stateToken.append(0)
        stateUnitIdx.append(nil)

        let S = stateToken.count
        var score = [Double](repeating: negInf, count: S)
        var back = [Int](repeating: -1, count: T * S)

        score[0] = Double(head.values[0])
        if S > 1 { score[1] = Double(head.values[stateToken[1]]) }

        var nextScore = [Double](repeating: negInf, count: S)
        for t in 1..<T {
            let row = t * C
            for s in 0..<S {
                // Tie-break: stay > move > jump
                var best = score[s]
                var bestPrev = s
                if s >= 1 && score[s - 1] > best {
                    best = score[s - 1]
                    bestPrev = s - 1
                }
                if s >= 2 && stateToken[s] != 0 && stateToken[s - 1] == 0 && score[s - 2] > best {
                    best = score[s - 2]
                    bestPrev = s - 2
                }
                nextScore[s] = best + Double(head.values[row + stateToken[s]])
                back[t * S + s] = bestPrev
            }
            swap(&score, &nextScore)
        }

        // End: last blank wins on tie
        var cur = S - 1
        if S >= 2 && score[S - 2] > score[S - 1] {
            cur = S - 2
        }

        var statePerFrame = [Int](repeating: 0, count: T)
        for t in stride(from: T - 1, through: 0, by: -1) {
            statePerFrame[t] = cur
            if t > 0 { cur = back[t * S + cur] }
        }

        var firstFrame = [Int: Int]()
        var lastFrame = [Int: Int]()
        for t in 0..<T {
            if let uIdx = stateUnitIdx[statePerFrame[t]] {
                if firstFrame[uIdx] == nil { firstFrame[uIdx] = t }
                lastFrame[uIdx] = t
            }
        }

        return (0..<path.count).compactMap { i in
            guard let s = firstFrame[i], let e = lastFrame[i] else { return nil }
            return Span(unit: i, startFrame: s, endFrame: e + 1)
        }
    }

    // MARK: - Step 11: Lengthening (Madd)

    private static func evaluateMadd(
        path: [Int],
        pathWord: [Int],
        lengthening: [LengtheningEntry],
        spanByUnit: [Int: Span],
        maddCal: [String: Any],
        presets: [String],
        optIn: Set<String>
    ) -> MaddResult {
        let maddStatus = maddCal["status"] as? String ?? "off"
        let maddAllowed = statusAllows(maddStatus, checkName: "madd", optIn: optIn)
        let minShort = (maddCal["min_short_vowels"] as? NSNumber)?.intValue ?? 1
        let cutsObj = maddCal["cuts"] as? [String: Any] ?? [:]
        let presetCutsObj = maddCal["preset_cuts"] as? [String: Any] ?? [:]
        let lazimStatus = (cutsObj["lazim"] as? [String: Any])?["status"] as? String ?? "off"
        let lazimAllowed = maddAllowed && statusAllows(lazimStatus, checkName: "lazim", optIn: optIn)

        let shortLengths: [Double] = path.enumerated().compactMap { i, u in
            guard (31...33).contains(u), let sp = spanByUnit[i] else { return nil }
            return Double(sp.endFrame - sp.startFrame)
        }.sorted()

        let median: Double?
        if shortLengths.count >= minShort && !shortLengths.isEmpty {
            let mid = shortLengths.count / 2
            median = shortLengths.count % 2 == 1
                ? shortLengths[mid]
                : (shortLengths[mid - 1] + shortLengths[mid]) / 2.0
        } else {
            median = nil
        }

        var entriesByUnit = Dictionary(uniqueKeysWithValues: lengthening.map { ($0.unit, $0) })

        // Stop rule on last word: long vowel followed by exactly one more unit (a consonant 2...29)
        var aaredUnit: Int? = nil
        if path.count >= 2 {
            let lastIdx = path.count - 1
            let prevIdx = path.count - 2
            if (2...29).contains(path[lastIdx]),
               (34...36).contains(path[prevIdx]),
               pathWord[lastIdx] == pathWord[prevIdx] {
                if let existing = entriesByUnit[prevIdx] {
                    if existing.maddClass == "fixed2" {
                        entriesByUnit[prevIdx] = LengtheningEntry(unit: prevIdx, maddClass: "free", scoring: [2, 4, 6])
                        aaredUnit = prevIdx
                    }
                } else {
                    entriesByUnit[prevIdx] = LengtheningEntry(unit: prevIdx, maddClass: "free", scoring: [2, 4, 6])
                    aaredUnit = prevIdx
                }
            }
        }

        let sortedUnits = entriesByUnit.keys.sorted()
        var items: [MaddItemResult] = []
        for uIdx in sortedUnits {
            guard let entry = entriesByUnit[uIdx] else { continue }
            let isAared = (uIdx == aaredUnit)
            let ratio: Double?
            if let med = median, med > 0, let sp = spanByUnit[uIdx] {
                ratio = Double(sp.endFrame - sp.startFrame) / med
            } else {
                ratio = nil
            }

            var countMap: [String: Int?] = [:]
            var flaggedMap: [String: Bool] = [:]
            for preset in presets {
                guard let r = ratio else {
                    countMap[preset] = nil
                    flaggedMap[preset] = false
                    continue
                }
                let cutDict = ((presetCutsObj[preset] as? [String: Any])?[entry.maddClass] as? [String: Any])
                    ?? (cutsObj[entry.maddClass] as? [String: Any])
                    ?? ((presetCutsObj[preset] as? [String: Any])?["free"] as? [String: Any])
                    ?? (cutsObj["free"] as? [String: Any])
                    ?? [:]
                let c24 = (cutDict["2|4"] as? NSNumber)?.doubleValue ?? Double.infinity
                let raw46 = (cutDict["4|6"] as? NSNumber)?.doubleValue ?? Double.infinity
                let c46 = raw46 > c24 ? raw46 : c24

                let count = r < c24 ? 2 : (r < c46 ? 4 : 6)
                countMap[preset] = count

                let allowed = entry.maddClass == "lazim" ? lazimAllowed : maddAllowed
                flaggedMap[preset] = allowed && !entry.scoring.contains(count)
            }

            items.append(MaddItemResult(
                unit: uIdx,
                maddClass: entry.maddClass,
                scoring: entry.scoring,
                aaredAtStop: isAared,
                ratio: ratio,
                count: countMap,
                flagged: flaggedMap
            ))
        }

        return MaddResult(shortVowelMedianFrames: median, items: items)
    }

    // MARK: - Step 12: Qalqalah

    private static func evaluateQalqalah(
        path: [Int],
        spanByUnit: [Int: Span],
        attrHead: HeadMatrix?,
        qalCal: [String: Any],
        presets: [String],
        optIn: Set<String>
    ) -> [QalqalahResult] {
        let status = qalCal["status"] as? String ?? "off"
        let allowed = statusAllows(status, checkName: "qalqalah", optIn: optIn)
        let defaultTau = (qalCal["tau"] as? NSNumber)?.doubleValue
        let presetTau = qalCal["preset_tau"] as? [String: Any] ?? [:]

        var out: [QalqalahResult] = []
        for i in 0..<path.count {
            guard qalqalahIDs.contains(path[i]) else { continue }
            let hasVowelAfter = (i + 1 < path.count) && (31...36).contains(path[i + 1])
            guard !hasVowelAfter else { continue }

            var pBurst: Double? = nil
            if let head = attrHead, let sp = spanByUnit[i] {
                let start = sp.endFrame + 2
                if start < head.frames {
                    let end = min(sp.endFrame + 13, head.frames - 1)
                    var sum = 0.0
                    let count = end - start + 1
                    for f in start...end {
                        let base = f * head.classes
                        sum += Double(head.values[base + 1]) + Double(head.values[base + 2])
                    }
                    pBurst = sum / Double(count)
                }
            }

            var flagged: [String: Bool] = [:]
            for preset in presets {
                if allowed, let p = pBurst,
                   let tau = (presetTau[preset] as? NSNumber)?.doubleValue ?? defaultTau {
                    flagged[preset] = p < tau
                } else {
                    flagged[preset] = false
                }
            }
            out.append(QalqalahResult(unit: i, pBurst: pBurst, flagged: flagged))
        }
        return out
    }

    // MARK: - Step 13: Gemination (Shadda)

    private static func evaluateGemination(
        geminate: [Int],
        spanByUnit: [Int: Span],
        gemHead: HeadMatrix?,
        gemCal: [String: Any],
        presets: [String],
        optIn: Set<String>
    ) -> [GeminationResult] {
        let status = gemCal["status"] as? String ?? "off"
        let allowed = statusAllows(status, checkName: "gemination", optIn: optIn)
        let defaultTau = (gemCal["tau"] as? NSNumber)?.doubleValue
        let presetTau = gemCal["preset_tau"] as? [String: Any] ?? [:]

        var out: [GeminationResult] = []
        for uIdx in geminate {
            var pHeld: Double? = nil
            if let head = gemHead, let sp = spanByUnit[uIdx], sp.startFrame < head.frames {
                let end = max(sp.startFrame, min(sp.endFrame - 1, head.frames - 1))
                var sum = 0.0
                let count = end - sp.startFrame + 1
                for f in sp.startFrame...end {
                    sum += Double(head.values[f * head.classes + 1])
                }
                pHeld = sum / Double(count)
            }

            var flagged: [String: Bool] = [:]
            for preset in presets {
                if allowed, let p = pHeld,
                   let tau = (presetTau[preset] as? NSNumber)?.doubleValue ?? defaultTau {
                    flagged[preset] = p < tau
                } else {
                    flagged[preset] = false
                }
            }
            out.append(GeminationResult(unit: uIdx, pHeld: pHeld, flagged: flagged))
        }
        return out
    }
}
