import Foundation
import NoorData
import NoorModel
import Testing

struct ActivityRamadanFeedbackTests {
    @Test func activityLogTracksStreakAndTotals() async {
        let store = InMemoryActivityStore()
        let cal = Calendar.current
        let today = Date()
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!

        await store.record(ActivityEvent(date: yesterday, surah: 1, ayatCount: 7, minutes: 5, isPractice: false))
        await store.record(ActivityEvent(date: today, surah: 112, ayatCount: 4, minutes: 10, isPractice: true))

        let stats = await store.log().stats(now: today, calendar: cal)
        #expect(stats.todayMinutes == 10)
        #expect(stats.totalMinutes == 15)
        #expect(stats.totalAyat == 11)
        #expect(stats.totalPracticeSessions == 1)
        #expect(stats.currentStreak == 2)
        #expect(stats.longestStreak == 2)
    }

    @Test func ramadanPlanComputesDailyPagesAndRecordsProgress() async throws {
        let plan = RamadanPlan(khatmTarget: 1, totalDays: 30, unit: .pages, sessionsPerDay: 5)
        #expect(plan.totalPagesTarget == 604)
        #expect(plan.pagesPerDay == 21)
        #expect(plan.pagesPerSession == 5)

        let store = InMemoryRamadanPlanStore()
        try await store.save(plan)
        try await store.record(ReadingEvent(pagesRead: 21))

        let updated = await store.plan()
        #expect(updated?.pagesCompleted == 21)
        #expect(updated?.pagesRemaining == 583)
    }

    @Test func feedbackValidationCapsLengthAndSendsValidInput() async throws {
        let empty = FeedbackInput(rating: 5, type: .idea, area: .reader, message: "   ", pagePath: "dashboard")
        #expect(!empty.isValid)

        let tooLong = FeedbackInput(rating: 5, type: .bug, area: .reader, message: String(repeating: "a", count: 1001), pagePath: "dashboard")
        #expect(!tooLong.isValid)

        let valid = FeedbackInput(rating: 5, type: .praise, area: .aiPractice, message: "Great app!", pagePath: "profile")
        #expect(valid.isValid)

        let sender = MockFeedbackSender()
        try await sender.send(valid)
        #expect(await sender.sent.count == 1)
    }
}
