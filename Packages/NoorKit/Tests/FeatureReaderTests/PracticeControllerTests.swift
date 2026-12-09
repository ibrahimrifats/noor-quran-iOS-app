import FeatureReader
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
}
