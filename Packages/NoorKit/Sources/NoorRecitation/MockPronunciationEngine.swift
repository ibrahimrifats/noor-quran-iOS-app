import NoorModel

/// Stand-in used until the SDK adapter lands, and in previews and tests. It
/// opens no microphone and judges nothing: it only walks through the states
/// a screen must handle (listening, optional sample checks, then ended).
@MainActor
public final class MockPronunciationEngine: PronunciationEngine {
    /// Preview stand-in; the real app uses the model's tokens.
    public static let sampleTokens: [String] = [
        "", "|",
        "ʔ", "b", "t", "th", "j", "ḥ", "kh", "d", "dh", "r", "z", "s", "sh",
        "ṣ", "ḍ", "ṭ", "ẓ", "ʕ", "gh", "f", "q", "k", "l", "m", "n", "h", "w", "y",
        "ñ", "a", "i", "u", "aa", "ii", "uu", "?",
    ]

    public static let sampleChecks: [RecitationCheck] = [
        RecitationCheck(
            id: "cons_sub@0",
            checkID: "cons_sub",
            category: .letters,
            kind: .heardAs(expected: [13, 31], heard: [15, 31]),
            wordIndex: 0,
            isValidated: false
        ),
        RecitationCheck(
            id: "vowel_sub@4",
            checkID: "vowel_sub",
            category: .harakat,
            kind: .heardAs(expected: [24, 32], heard: [24, 31]),
            wordIndex: 1,
            isValidated: false
        ),
        RecitationCheck(
            id: "short_to_long@8",
            checkID: "short_to_long",
            category: .vowelLength,
            kind: .heardAs(expected: [11, 31], heard: [11, 34]),
            wordIndex: 2,
            isValidated: false
        ),
        RecitationCheck(
            id: "madd@9",
            checkID: "madd",
            category: .tajweed,
            kind: .madd(count: 2, allowed: [4, 5]),
            wordIndex: 2,
            isValidated: false
        ),
        RecitationCheck(
            id: "gemination@5",
            checkID: "gemination",
            category: .tajweed,
            kind: .shaddaNotHeard(letter: 24),
            wordIndex: 1,
            isValidated: false
        ),
    ]

    public private(set) var isReady = false
    private var continuation: AsyncStream<RecitationEvent>.Continuation?
    private var activeOptions = RecitationOptions()

    public init() {}

    public func prepare(progress: @escaping (Double) -> Void) async throws {
        progress(1)
        isReady = true
    }

    public func start(_ ayat: [AyahRef], options: RecitationOptions) -> AsyncStream<RecitationEvent> {
        activeOptions = options
        let (stream, continuation) = AsyncStream<RecitationEvent>.makeStream()
        self.continuation = continuation
        continuation.yield(.listening)
        return stream
    }

    public func stop() {
        guard let continuation else { return }
        if activeOptions.showsUnvalidatedChecks {
            continuation.yield(.checking)
            continuation.yield(.checks(Self.sampleChecks, tokens: Self.sampleTokens))
        }
        continuation.yield(.ended)
        continuation.finish()
        self.continuation = nil
    }

    public func cancel() {
        continuation?.yield(.ended)
        continuation?.finish()
        continuation = nil
    }
}
