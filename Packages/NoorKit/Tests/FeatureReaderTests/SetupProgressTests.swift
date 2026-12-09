import Foundation
import Testing
@testable import FeatureReader

/// Same cases as the web's setup-progress tests, so both bars behave alike.
struct SetupProgressTests {
    @Test func introFillsTwentyPercentInThreeSeconds() {
        #expect(SetupProgress.displayedPercent(realPercent: 0, elapsed: 0, idle: 0) == 0)
        #expect(SetupProgress.displayedPercent(realPercent: 0, elapsed: 1.5, idle: 1.5) == 10)
        #expect(SetupProgress.displayedPercent(realPercent: 0, elapsed: 3, idle: 0) == 20)
    }

    @Test func downloadFillsTheOtherEightyPercent() {
        #expect(SetupProgress.displayedPercent(realPercent: 50, elapsed: 10, idle: 0) == 60)
    }

    @Test func creepIsCappedAndOnlyAfterTheIntro() {
        #expect(SetupProgress.displayedPercent(realPercent: 0, elapsed: 2, idle: 2) == 13)
        #expect(SetupProgress.displayedPercent(realPercent: 0, elapsed: 100, idle: 100) == 25)
    }

    @Test func waitsAtTheCeilingUntilTheRealEnd() {
        #expect(SetupProgress.displayedPercent(realPercent: 99.9, elapsed: 60, idle: 30) == 99)
        #expect(SetupProgress.displayedPercent(realPercent: 100, elapsed: 0, idle: 0) == 100)
    }

    @Test func trackerNeverMovesBackwards() {
        let tracker = SetupProgressTracker()
        let start = Date()
        let high = tracker.percent(real: 0.5, now: start.addingTimeInterval(10))
        let after = tracker.percent(real: 0.1, now: start.addingTimeInterval(10.2))
        #expect(after >= high)
    }
}
