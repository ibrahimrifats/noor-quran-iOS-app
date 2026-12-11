import FeatureProfile
import Foundation
import NoorAuth
import NoorData
import NoorModel
import Testing

@MainActor
struct RemindersSettingsModelTests {
    @MainActor
    private final class Counter {
        var value = 0
    }

    @Test func turningNightOnAsksOnceThenSavesAndReschedules() async {
        let profiles = InMemoryReaderProfileStore()
        let scheduler = InMemoryReminderScheduler(answer: .allowed)
        let tracker = InMemoryAnalyticsTracker()
        let reschedules = Counter()
        let model = RemindersSettingsModel(profiles: profiles, scheduler: scheduler, analytics: tracker) {
            reschedules.value += 1
        }
        await model.load()

        await model.setOn(true, for: .nightMulk)

        #expect(model.plan.nightSurahsOn)
        #expect(await profiles.current().reminders.nightSurahsOn)
        #expect(await scheduler.promptCount == 1)
        #expect(reschedules.value == 1)
        #expect(tracker.events == [
            .notificationPermission(allowed: true, source: .profile),
            .reminderToggle(kind: .nightMulk, on: true),
        ])
    }

    @Test func aDeniedPromptLeavesTheReminderOff() async {
        let profiles = InMemoryReaderProfileStore()
        let scheduler = InMemoryReminderScheduler(answer: .denied)
        let reschedules = Counter()
        let model = RemindersSettingsModel(profiles: profiles, scheduler: scheduler) { reschedules.value += 1 }
        await model.load()

        await model.setOn(true, for: .verse)

        #expect(!model.plan.verseOfDayOn)
        #expect(model.isDenied)
        #expect(reschedules.value == 0)
    }

    @Test func turningOffNeverPrompts() async {
        let profiles = InMemoryReaderProfileStore(initial: ReaderProfile(reminders: ReminderPlan(dailyReminderOn: true)))
        let scheduler = InMemoryReminderScheduler(state: .allowed)
        let model = RemindersSettingsModel(profiles: profiles, scheduler: scheduler) {}
        await model.load()

        await model.setOn(false, for: .daily)

        #expect(await scheduler.promptCount == 0)
        #expect(await profiles.current().reminders.dailyReminderOn == false)
    }

    @Test func aNewTimeKeepsTheOtherAnswers() async {
        let profiles = InMemoryReaderProfileStore(initial: ReaderProfile(firstName: "Amina", reminders: ReminderPlan(dailyReminderOn: true)))
        let model = RemindersSettingsModel(profiles: profiles, scheduler: InMemoryReminderScheduler(state: .allowed)) {}
        await model.load()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 20, minute: 45)) ?? Date()

        await model.setTime(date, calendar: calendar)

        let saved = await profiles.current()
        #expect(saved.reminders.hour == 20 && saved.reminders.minute == 45)
        #expect(saved.reminders.dailyReminderOn)
        #expect(saved.firstName == "Amina")
    }
}

@MainActor
struct UsageDataSwitchTests {
    @Test func turningItOffStopsEventsAndIsSaved() async {
        let settings = InMemorySettingsStore()
        let tracker = InMemoryAnalyticsTracker()
        let model = ProfileViewModel(auth: MockAuthSession(), settings: settings, analytics: tracker)
        await model.load()
        #expect(model.settings.analyticsEnabled)

        await model.setAnalyticsEnabled(false)

        #expect(await settings.current().analyticsEnabled == false)
        #expect(!tracker.isEnabled)
    }
}
