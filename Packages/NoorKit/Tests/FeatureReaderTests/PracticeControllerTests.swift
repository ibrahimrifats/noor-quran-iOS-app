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

    func start(_ ayat: [AyahRef]) -> AsyncStream<RecitationEvent> {
        AsyncStream { $0.yield(.listening) }
    }

    func stop() {}
    func cancel() {}
}
