import Foundation
import NoorCommon
import NoorModel
import NoorRecitation
import TajweedFormer

/// Real on-device pronunciation adapter backed by Quran Lab's TajweedFormer SDK 4.1.0.
///
/// Audio never leaves the device. Live chunks show only what the model heard;
/// post-take feedback uses `RecitationFeedbackEngine` (`ref/engine.md`) with the
/// loaded model's `calibration` and `reference` data.
@MainActor
public final class QuranLabPronunciationEngine: PronunciationEngine {
    public static let feedbackHeads = [
        "log_probs",
        "inter1_log_probs",
        "timing_log_probs",
        "attr_qalqalah",
        "gem",
    ]

    private let key: String
    private var client: TajweedClient?
    private var loadedModel: TajweedModel?
    private var activeSession: TajweedSession?
    private var streamTask: Task<Void, Never>?
    private var activeAyat: [AyahRef] = []
    private var activeOptions = RecitationOptions()
    private var tajweedTable: TajweedTable?

    public init(key: String) {
        self.key = key
    }

    public var isReady: Bool {
        loadedModel != nil
    }

    /// Downloads the model the first time the reader practises (never at
    /// launch: a product decision, so nobody gets 55 MB they didn't ask for),
    /// then opens it. `progress` gets the real download fraction, at most once
    /// per 1 %, and only while bytes are actually downloading: a model already
    /// on disk opens without any value below 1, so the UI can tell "opening"
    /// from "downloading".
    public func prepare(progress: @escaping (Double) -> Void) async throws {
        if loadedModel != nil {
            progress(1)
            return
        }
        Self.removedByReader = false
        let c = try ensureClient()
        let report = MainActorProgress(progress)
        let steps = ProgressSteps()
        try await c.prefetch(onProgress: { done, total in
            guard total > 0 else { return }
            let fraction = min(1, Double(done) / Double(total))
            guard steps.advance(to: fraction) else { return }
            Task { @MainActor in report.send(fraction) }
        })
        let model = try await c.model()
        loadedModel = model
        progress(1)
    }

    public func start(_ ayat: [AyahRef], options: RecitationOptions) -> AsyncStream<RecitationEvent> {
        activeAyat = ayat
        activeOptions = options

        let (stream, continuation) = AsyncStream<RecitationEvent>.makeStream()
        streamTask?.cancel()
        streamTask = Task { [weak self] in
            guard let self else {
                continuation.finish()
                return
            }
            do {
                if self.loadedModel == nil {
                    try await self.prepare(progress: { _ in })
                }
                guard let model = self.loadedModel else {
                    continuation.yield(.failed(.modelUnavailable))
                    continuation.finish()
                    return
                }

                let options = TajweedSessionOptions(
                    heads: Self.feedbackHeads,
                    endOnSilenceMs: 1500
                )
                let session = try await model.listen(options: options)
                self.activeSession = session
                continuation.yield(.listening)

                for await chunk in session.chunks {
                    if Task.isCancelled { break }
                    let text = chunk.decoded.text
                    if !text.isEmpty {
                        continuation.yield(.heard(text: text, settled: chunk.decoded.isFinal))
                    }
                }

                if !Task.isCancelled, self.activeAyat.count == 1, model.calibration != nil {
                    continuation.yield(.checking)
                }
                let table = self.ensureTajweedTable()
                if let checks = await self.finalizeTake(model: model, session: session, table: table),
                   !Task.isCancelled {
                    continuation.yield(.checks(checks, tokens: table.tokens))
                }
                continuation.yield(.ended)
                continuation.finish()
            } catch let err as TajweedError {
                NoorLog.debug("Recitation", "TajweedFormer error: \(err.code)")
                continuation.yield(.failed(Self.mapFailure(err)))
                continuation.finish()
            } catch {
                continuation.yield(.failed(.unknown))
                continuation.finish()
            }
        }
        return stream
    }

    public func stop() {
        guard let session = activeSession else { return }
        Task {
            _ = try? await session.finish()
        }
    }

    public func cancel() {
        streamTask?.cancel()
        streamTask = nil
        let session = activeSession
        activeSession = nil
        Task {
            await session?.cancel()
        }
    }

    #if DEBUG
    /// Plays `model.sampleClips[0]` through `model.listen(from:)` with no microphone
    /// and prints both the final decoded text and `client.diagnose()` (skill steps 7–8).
    public func runSampleClipAndDiagnose() async {
        print("[QuranLabSample] Starting sample clip check...")
        do {
            let c = try ensureClient()
            let model = try await c.model()
            loadedModel = model
            guard let clip = model.sampleClips.first else {
                print("[QuranLabSample] No sample clips available.")
                return
            }
            let options = TajweedSessionOptions(
                heads: Self.feedbackHeads,
                backend: .cpu,
                pace: .fast
            )
            let session = try await model.listen(from: clip, options: options)
            var finalText = ""
            for await chunk in session.chunks {
                if !chunk.decoded.text.isEmpty {
                    finalText = chunk.decoded.text
                }
            }
            let heads = try await session.finish()
            let diag = await c.diagnose()
            print("[QuranLabSample] Clip: \(clip.name) | Backend: \(session.backend)")
            print("[QuranLabSample] Heard: \(finalText)")
            print("[QuranLabSample] Heads frames: log_probs=\(heads["log_probs"]?.frames ?? 0)")
            print("[QuranLabSample] Diagnose: \(diag)")
        } catch {
            print("[QuranLabSample] Error: \(error)")
            if let c = client {
                let diag = await c.diagnose()
                print("[QuranLabSample] Diagnose: \(diag)")
            }
        }
    }
    #endif

    private func ensureClient() throws -> TajweedClient {
        if let existing = client { return existing }
        let created = try TajweedClient(key: key)
        client = created
        return created
    }

    private func ensureTajweedTable() -> TajweedTable {
        if let existing = tajweedTable { return existing }
        let created = TajweedTable()
        tajweedTable = created
        return created
    }

    private func finalizeTake(
        model: TajweedModel,
        session: TajweedSession,
        table: TajweedTable
    ) async -> [RecitationCheck]? {
        defer { activeSession = nil }
        guard let heads = try? await session.finish() else { return nil }

        // Report recited ayah range whenever the app knows it (skill rule: Recited ayahs).
        if let first = activeAyat.first, let last = activeAyat.last, first.surah == last.surah {
            try? session.reportRecited(surah: first.surah, ayahFrom: first.ayah, ayahTo: last.ayah)
        }

        // Run calibrated feedback engine after the take when calibration + reference exist.
        guard let calibration = model.calibration,
              let reference = model.reference,
              activeAyat.count == 1,
              let target = activeAyat.first else {
            return nil
        }

        do {
            if !reference.isDownloaded {
                try await reference.fetch()
            }
            let ref = try reference.units(surah: target.surah, ayah: target.ayah)
            let calStatus = try CalibrationStatus(
                calibrationJSON: calibration.data,
                context: model.defaultContext
            )

            let ayahTajweed: AyahTajweed
            if !table.tokensSHA256.isEmpty, table.tokensSHA256 == calStatus.tokensSHA256 {
                ayahTajweed = await table.ayah(surah: target.surah, ayah: target.ayah)
            } else {
                NoorLog.debug(
                    "Recitation",
                    "TajweedTable tokens_sha256 mismatch (\(table.tokensSHA256) vs \(calStatus.tokensSHA256 ?? "nil")); skipping madd/shadda/qalqalah table."
                )
                ayahTajweed = .empty
            }

            var headMap: [String: RecitationFeedbackEngine.HeadMatrix] = [:]
            for name in Self.feedbackHeads {
                if let h = heads[name] {
                    headMap[name] = RecitationFeedbackEngine.HeadMatrix(
                        frames: h.frames,
                        classes: h.classes,
                        values: h.values
                    )
                }
            }
            let input = RecitationFeedbackEngine.Input(
                heads: headMap,
                calibrationJSON: calibration.data,
                context: model.defaultContext,
                units: ref.units,
                lengthening: ayahTajweed.lengthening,
                geminate: ayahTajweed.geminate,
                optIn: CheckMapper.optIn(for: activeOptions)
            )
            // ~10^8 logSumExp steps for a long ayah: off the main actor so the
            // UI never freezes after a take. Same input, same math.
            let output = try await Task.detached(priority: .userInitiated) {
                try RecitationFeedbackEngine.evaluate(input)
            }.value

            var ruleIds = Set<String>()
            ruleIds.formUnion(ayahTajweed.maddCiteRule.values)
            ruleIds.formUnion(ayahTajweed.maddAaredRule.values)
            ruleIds.formUnion(ayahTajweed.geminateCiteRule.values)
            ruleIds.formUnion(ayahTajweed.qalqalahCiteRule.values)
            var rules: [String: RuleInfo] = [:]
            for id in ruleIds {
                if let info = await table.rule(id) {
                    rules[id] = info
                }
            }

            return CheckMapper.map(
                output: output,
                status: calStatus,
                ayah: ayahTajweed
            ) { rules[$0] }
        } catch {
            NoorLog.debug("Recitation", "Post-take feedback skipped: \(error.localizedDescription)")
            return nil
        }
    }

    private static func mapFailure(_ error: TajweedError) -> RecitationFailure {
        switch error.code {
        case "microphone_denied": return .microphoneDenied
        case "runtime_unsupported": return .deviceUnsupported
        default: return .modelUnavailable
        }
    }
}

// MARK: - RecitationModelStorage (Settings → AI recitation model)

extension QuranLabPronunciationEngine: RecitationModelStorage {
    private static let removedByReaderKey = "noor.recitationModel.removedByReader"

    /// Set when the reader deletes the model; cleared by Download or practice.
    fileprivate static var removedByReader: Bool {
        get { UserDefaults.standard.bool(forKey: removedByReaderKey) }
        set { UserDefaults.standard.set(newValue, forKey: removedByReaderKey) }
    }

    public func installedBytes() async -> Int64 {
        guard !key.isEmpty, let c = try? ensureClient() else { return 0 }
        // `storage` lists the model folder on disk: read it off the main actor.
        return await Task.detached(priority: .utility) {
            c.storage.models.reduce(0) { $0 + $1.bytes }
        }.value
    }

    public func download(progress: @escaping @MainActor (Double) -> Void) async throws {
        Self.removedByReader = false
        let c = try ensureClient()
        let steps = ProgressSteps()
        try await c.prefetch(onProgress: { done, total in
            guard total > 0 else { return }
            let fraction = min(1, Double(done) / Double(total))
            // One main-actor hop per 1 % step, not one per downloaded chunk.
            guard steps.advance(to: fraction) else { return }
            Task { @MainActor in progress(fraction) }
        })
        progress(1)
    }

    public func remove() async throws {
        cancel()
        if let model = loadedModel {
            loadedModel = nil
            await model.close()
        }
        let c = try ensureClient()
        try c.removeModels()
        Self.removedByReader = true
    }
}

/// Carries a non-Sendable progress callback across the SDK's background
/// callback: the box is main-actor isolated, so it is only ever called there.
@MainActor
private final class MainActorProgress {
    private let callback: (Double) -> Void

    init(_ callback: @escaping (Double) -> Void) {
        self.callback = callback
    }

    func send(_ fraction: Double) {
        callback(fraction)
    }
}
