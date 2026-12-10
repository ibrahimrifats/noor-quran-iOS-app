import NoorModel
import NoorRecitation
import Testing

@MainActor
struct MockPronunciationEngineTests {
    @Test func optedInYieldsListeningCheckingChecksEnded() async {
        let engine = MockPronunciationEngine()
        let stream = engine.start(
            [AyahRef(surah: 1, ayah: 1)],
            options: RecitationOptions(showsUnvalidatedChecks: true)
        )

        var events: [RecitationEvent] = []
        let collector = Task {
            for await event in stream {
                events.append(event)
            }
        }

        await Task.yield()
        engine.stop()
        await collector.value

        #expect(events.count == 4)
        #expect(events[0] == .listening)
        #expect(events[1] == .checking)
        if case let .checks(checks, tokens) = events[2] {
            #expect(checks.count == 5)
            #expect(tokens.count == 38)
        } else {
            Issue.record("Expected .checks event at index 2, got \(events[2])")
        }
        #expect(events[3] == .ended)
    }

    @Test func optedOutYieldsListeningAndEndedOnly() async {
        let engine = MockPronunciationEngine()
        let stream = engine.start([AyahRef(surah: 1, ayah: 1)])

        var events: [RecitationEvent] = []
        let collector = Task {
            for await event in stream {
                events.append(event)
            }
        }

        await Task.yield()
        engine.stop()
        await collector.value

        #expect(events == [.listening, .ended])
    }
}
