import NoorModel

public struct RecitationOptions: Sendable, Equatable {
    /// Show checks whose calibration status is `unverified` or `experimental`.
    public var showsUnvalidatedChecks: Bool

    public init(showsUnvalidatedChecks: Bool = false) {
        self.showsUnvalidatedChecks = showsUnvalidatedChecks
    }
}

/// On-device recitation practice, the same contract as the web's
/// PronunciationEngine (apps/web/src/types/pronunciation.ts).
///
/// The real adapter wraps the Quran Lab TajweedFormer SDK and is added by its
/// own task, following .agents/skills/quranlab-sdk/SKILL.md: any mistake,
/// highlight or score shown must come from that skill's documented engine,
/// never from comparing decoded text with the ayah. Audio never leaves the
/// device (INVARIANTS: privacy).
@MainActor
public protocol PronunciationEngine: AnyObject {
    /// Downloads (resumable) and opens the model. `progress` gets the download
    /// fraction 0...1 while bytes download; a model already on disk reports
    /// only 1, when it is open.
    func prepare(progress: @escaping (Double) -> Void) async throws
    /// True when `prepare` would return at once.
    var isReady: Bool { get }
    /// Listens while the reader recites `ayat`; the stream ends after `stop()` or `cancel()`.
    func start(_ ayat: [AyahRef], options: RecitationOptions) -> AsyncStream<RecitationEvent>
    /// Ends the take gracefully: what is still being processed is reported first.
    func stop()
    /// Ends the take and drops anything not yet reported.
    func cancel()
}

public extension PronunciationEngine {
    func start(_ ayat: [AyahRef]) -> AsyncStream<RecitationEvent> {
        start(ayat, options: .init())
    }
}

/// What a take reports. Judgements are added with the SDK adapter, from its engine only.
public enum RecitationEvent: Equatable, Sendable {
    case listening
    /// Text the model heard so far: shown as "heard", never as a verdict.
    case heard(text: String, settled: Bool)
    case checking
    case checks([RecitationCheck], tokens: [String])
    case ended
    case failed(RecitationFailure)
}

public enum RecitationFailure: Equatable, Sendable {
    case microphoneDenied, modelUnavailable, deviceUnsupported, unknown
}
