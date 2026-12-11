@testable import FeatureReader
import NoorData
import NoorModel
import NoorRecitation
import Testing

@MainActor
struct PracticeControllerTests {
    @Test func transitionsThroughListeningAndEndedWithMockEngine() async {
        let engine = MockPronunciationEngine()
        let activity = InMemoryActivityStore()
        let controller = PracticeController(
            engine: engine,
            activity: activity,
            requestMicPermission: { true }
        )

        #expect(controller.phase == .idle)
        await controller.start(surah: 112, ayahNumbers: [1, 2, 3, 4])
        try? await Task.sleep(for: .milliseconds(30))
        #expect(controller.phase == .listening)

        controller.stop()
        try? await Task.sleep(for: .milliseconds(30))
        #expect(controller.phase == .ended)
        #expect(await activity.log().stats().totalPracticeSessions == 1)
    }

    @Test func aFinishedTakeIsReportedOnceAsEnded() async {
        let tracker = InMemoryAnalyticsTracker()
        let controller = PracticeController(engine: MockPronunciationEngine(), analytics: tracker, requestMicPermission: { true })
        await controller.start(surah: 112, ayahNumbers: [1, 2], mode: .memorize)
        try? await Task.sleep(for: .milliseconds(30))
        controller.stop()
        try? await Task.sleep(for: .milliseconds(30))
        controller.reset() // after the end: no second report

        let ends = tracker.events.filter { if case .practiceEnd = $0 { true } else { false } }
        #expect(ends.count == 1)
        if case let .practiceEnd(surah, mode, result, _, _) = ends.first {
            #expect(surah == 112 && mode == .memorize && result == .ended)
        }
        #expect(tracker.events.first == .micPermission(granted: true))
        #expect(tracker.events.contains(.practiceStart(surah: 112, mode: .memorize)))
    }

    @Test func leavingMidTakeIsReportedAsCancelled() async {
        let tracker = InMemoryAnalyticsTracker()
        let controller = PracticeController(engine: ScriptedChecksEngine(), analytics: tracker, requestMicPermission: { true })
        await controller.start(surah: 1, ayahNumbers: [1])
        controller.reset()
        #expect(tracker.names == ["mic_permission", "practice_start", "practice_end"])
        if case let .practiceEnd(_, mode, result, _, _) = tracker.events.last {
            #expect(mode == .ai && result == .cancelled)
        }
    }

    @Test func aDeniedMicrophoneIsReportedWithoutATake() async {
        let tracker = InMemoryAnalyticsTracker()
        let controller = PracticeController(engine: MockPronunciationEngine(), analytics: tracker, requestMicPermission: { false })
        await controller.start(surah: 1, ayahNumbers: [1])
        #expect(tracker.events == [.micPermission(granted: false)])
    }

    @Test func reportsPermissionDeniedWithoutStartingEngine() async {
        let engine = MockPronunciationEngine()
        let controller = PracticeController(
            engine: engine,
            requestMicPermission: { false }
        )

        await controller.start(surah: 1, ayahNumbers: [1])
        #expect(controller.phase == .permissionDenied)
        #expect(engine.isReady == false)
    }

    @Test func downloadBarStartsAsOpeningAndNeverMovesBack() async {
        let engine = DownloadingEngine(reports: [0.4, 0.2, 0.6])
        let controller = PracticeController(engine: engine, requestMicPermission: { true })
        let take = Task { await controller.start(surah: 1, ayahNumbers: [1]) }
        while !engine.isWaiting { await Task.yield() }
        for _ in 0..<10 { await Task.yield() }
        #expect(controller.phase == .preparing(progress: 0.6))

        controller.showDownload(0.5)
        #expect(controller.phase == .preparing(progress: 0.6))

        engine.release()
        await take.value
        try? await Task.sleep(for: .milliseconds(30))
        #expect(controller.phase == .listening)
        controller.showDownload(0.9) // a late hop after the take began changes nothing
        #expect(controller.phase == .listening)
    }

    @Test func handlesCheckingChecksAndResetWithFakeEngine() async {
        let engine = ScriptedChecksEngine()
        let controller = PracticeController(engine: engine, requestMicPermission: { true })

        await controller.start(surah: 1, ayahNumbers: [2], showUnvalidatedChecks: true)
        #expect(engine.lastOptions == RecitationOptions(showsUnvalidatedChecks: true))
        #expect(controller.checkedAyah == 2)

        engine.send(.listening)
        try? await Task.sleep(for: .milliseconds(20))
        #expect(controller.phase == .listening)

        engine.send(.checking)
        try? await Task.sleep(for: .milliseconds(20))
        #expect(controller.phase == .checking)

        engine.send(.checks(MockPronunciationEngine.sampleChecks, tokens: MockPronunciationEngine.sampleTokens))
        engine.send(.ended)
        engine.finish()
        try? await Task.sleep(for: .milliseconds(20))

        #expect(controller.phase == .ended)
        #expect(controller.didReceiveChecks == true)
        #expect(controller.checks == MockPronunciationEngine.sampleChecks)
        #expect(controller.checkTokens == MockPronunciationEngine.sampleTokens)

        controller.reset()
        #expect(controller.phase == .idle)
        #expect(controller.checks.isEmpty)
        #expect(controller.checkTokens.isEmpty)
        #expect(controller.checkedAyah == nil)
        #expect(controller.didReceiveChecks == false)
    }
}

@MainActor
private final class ScriptedChecksEngine: PronunciationEngine {
    let isReady = true
    private(set) var lastOptions: RecitationOptions?
    private var continuation: AsyncStream<RecitationEvent>.Continuation?

    func prepare(progress: @escaping (Double) -> Void) async throws {
        progress(1)
    }

    func start(_ ayat: [AyahRef], options: RecitationOptions) -> AsyncStream<RecitationEvent> {
        lastOptions = options
        let (stream, continuation) = AsyncStream<RecitationEvent>.makeStream()
        self.continuation = continuation
        return stream
    }

    func send(_ event: RecitationEvent) {
        continuation?.yield(event)
    }

    func finish() {
        continuation?.finish()
        continuation = nil
    }

    func stop() {}
    func cancel() { finish() }
}

/// Reports some download values, then waits until the test releases it.
@MainActor
private final class DownloadingEngine: PronunciationEngine {
    private let reports: [Double]
    private var gate: CheckedContinuation<Void, Never>?
    private(set) var isReady = false
    var isWaiting: Bool { gate != nil }

    init(reports: [Double]) {
        self.reports = reports
    }

    func prepare(progress: @escaping (Double) -> Void) async throws {
        reports.forEach(progress)
        await withCheckedContinuation { gate = $0 }
        isReady = true
        progress(1)
    }

    func release() {
        gate?.resume()
        gate = nil
    }

    func start(_ ayat: [AyahRef], options: RecitationOptions) -> AsyncStream<RecitationEvent> {
        AsyncStream { $0.yield(.listening) }
    }

    func stop() {}
    func cancel() {}
}
