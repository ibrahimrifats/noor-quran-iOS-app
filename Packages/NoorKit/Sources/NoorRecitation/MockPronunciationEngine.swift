import NoorModel

/// Stand-in used until the SDK adapter lands, and in previews and tests. It
/// opens no microphone and judges nothing: it only walks through the states
/// a screen must handle (listening, then ended).
@MainActor
public final class MockPronunciationEngine: PronunciationEngine {
    public private(set) var isReady = false
    private var continuation: AsyncStream<RecitationEvent>.Continuation?

    public init() {}

    public func prepare(progress: @escaping (Double) -> Void) async throws {
        progress(1)
        isReady = true
    }

    public func start(_ ayat: [AyahRef]) -> AsyncStream<RecitationEvent> {
        let (stream, continuation) = AsyncStream<RecitationEvent>.makeStream()
        self.continuation = continuation
        continuation.yield(.listening)
        return stream
    }

    public func stop() {
        continuation?.yield(.ended)
        continuation?.finish()
        continuation = nil
    }

    public func cancel() {
        stop()
    }
}
