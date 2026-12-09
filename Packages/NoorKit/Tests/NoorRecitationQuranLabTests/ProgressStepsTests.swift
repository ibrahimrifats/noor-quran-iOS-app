import Testing
@testable import NoorRecitationQuranLab

struct ProgressStepsTests {
    @Test func letsThroughOnlyWholeStepsForward() {
        let steps = ProgressSteps(step: 0.1)
        #expect(steps.advance(to: 0))
        #expect(!steps.advance(to: 0.05))
        #expect(steps.advance(to: 0.1))
        #expect(!steps.advance(to: 0.02))
        #expect(steps.advance(to: 0.5))
    }

    @Test func alwaysLetsTheEndThroughOnce() {
        let steps = ProgressSteps(step: 0.1)
        #expect(steps.advance(to: 0.95))
        #expect(steps.advance(to: 1))
        #expect(!steps.advance(to: 1))
    }
}
