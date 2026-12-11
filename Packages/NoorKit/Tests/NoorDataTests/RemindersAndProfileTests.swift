import Foundation
import Testing
import NoorModel
@testable import NoorData

struct VerseOfTheDayTests {
    let surahs = BundledSurahCatalog()

    private func calendar(_ zone: String) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: zone)!
        return cal
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, in cal: Calendar) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    @Test func epochIsDayZero() {
        let cal = calendar("UTC")
        #expect(VerseOfTheDay.dayIndex(for: date(2026, 1, 1, in: cal), calendar: cal) == 0)
        #expect(VerseOfTheDay.dayIndex(for: date(2026, 1, 2, 0, in: cal), calendar: cal) == 1)
        #expect(VerseOfTheDay.dayIndex(for: date(2025, 12, 31, 23, in: cal), calendar: cal) == -1)
    }

    @Test func sameLocalDayGivesSameAyah() async {
        let cal = calendar("Asia/Dhaka")
        let list = await surahs.list()
        let morning = VerseOfTheDay.ayah(for: date(2026, 3, 10, 6, in: cal), calendar: cal, surahs: list)
        let night = VerseOfTheDay.ayah(for: date(2026, 3, 10, 23, in: cal), calendar: cal, surahs: list)
        #expect(morning != nil)
        #expect(morning == night)
    }

    @Test func everyPickIsARealAyah() async {
        let list = await surahs.list()
        let counts = Dictionary(uniqueKeysWithValues: list.map { ($0.number, $0.ayahCount) })
        for day in -50..<400 {
            guard let ayah = VerseOfTheDay.ayah(forDay: day, surahs: list) else {
                Issue.record("no ayah for day \(day)")
                continue
            }
            #expect(ayah.ayah <= counts[ayah.surah, default: 0])
        }
    }

    @Test func neighbouringDaysDiffer() async {
        let list = await surahs.list()
        let picks = (0..<30).compactMap { VerseOfTheDay.ayah(forDay: $0, surahs: list) }
        #expect(Set(picks).count > 25)
    }

    @Test func emptyCatalogGivesNothing() {
        #expect(VerseOfTheDay.ayah(forDay: 3, surahs: []) == nil)
    }
}

struct ReminderPlannerTests {
    let texts = ReminderTexts(
        dailyTitle: "Keep your streak",
        dailyBody: { "\($0) minutes" },
        verseTitle: "Verse of the Day",
        verseBody: { "\($0) \($1)" },
        nightMulkTitle: "Surah Al-Mulk",
        nightMulkBody: "Al-Mulk before sleep",
        nightQulsTitle: "The three Quls",
        nightQulsBody: "Quls before sleep"
    )

    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func at(_ h: Int, _ m: Int) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 5, day: 4, hour: h, minute: m))!
    }

    @Test func nothingWhenAllOff() async {
        let list = await BundledSurahCatalog().list()
        let out = ReminderPlanner.requests(plan: ReminderPlan(), dailyMinutes: 10, from: at(5, 0), calendar: cal, surahs: list, texts: texts)
        #expect(out.isEmpty)
    }

    @Test func dailyOnlyRepeats() async {
        let list = await BundledSurahCatalog().list()
        let plan = ReminderPlan(dailyReminderOn: true, hour: 6, minute: 30)
        let out = ReminderPlanner.requests(plan: plan, dailyMinutes: 15, from: at(5, 0), calendar: cal, surahs: list, texts: texts)
        #expect(out.count == 1)
        #expect(out[0].id == ReminderPlanner.dailyID)
        #expect(out[0].repeatsDaily)
        #expect(out[0].body == "15 minutes")
        #expect(out[0].hour == 6 && out[0].minute == 30)
    }

    @Test func versesStartTodayBeforeTheTime() async {
        let list = await BundledSurahCatalog().list()
        let plan = ReminderPlan(hour: 6, minute: 30, verseOfDayOn: true)
        let out = ReminderPlanner.requests(plan: plan, dailyMinutes: 10, from: at(5, 0), calendar: cal, surahs: list, texts: texts)
        #expect(out.count == ReminderPlanner.defaultDays)
        #expect(out.first?.id == "noor.reminder.verse.2026-05-04")
        #expect(out.allSatisfy { !$0.repeatsDaily && $0.ayah != nil })
        #expect(Set(out.map(\.id)).count == out.count)
    }

    @Test func versesStartTomorrowAfterTheTime() async {
        let list = await BundledSurahCatalog().list()
        let plan = ReminderPlan(hour: 6, minute: 30, verseOfDayOn: true)
        let out = ReminderPlanner.requests(plan: plan, dailyMinutes: 10, from: at(7, 0), calendar: cal, surahs: list, texts: texts)
        #expect(out.first?.id == "noor.reminder.verse.2026-05-05")
    }

    @Test func verseMatchesTheRule() async throws {
        let list = await BundledSurahCatalog().list()
        let plan = ReminderPlan(hour: 6, minute: 30, verseOfDayOn: true)
        let out = ReminderPlanner.requests(plan: plan, dailyMinutes: 10, from: at(5, 0), calendar: cal, surahs: list, texts: texts, days: 1)
        let first = try #require(out.first)
        #expect(first.ayah == VerseOfTheDay.ayah(for: at(12, 0), calendar: cal, surahs: list))
        #expect(first.body.hasSuffix(first.ayah!.description))
    }

    @Test func staysUnderTheSystemLimit() async {
        let list = await BundledSurahCatalog().list()
        let plan = ReminderPlan(dailyReminderOn: true, verseOfDayOn: true, nightSurahsOn: true)
        let out = ReminderPlanner.requests(plan: plan, dailyMinutes: 10, from: at(5, 0), calendar: cal, surahs: list, texts: texts)
        #expect(out.count == 1 + ReminderPlanner.defaultDays + 2)
        #expect(out.count <= 64)
        #expect(Set(out.map(\.id)).count == out.count)
    }

    @Test func nightSurahsAreTwoSeparateRemindersAtNine() async throws {
        let list = await BundledSurahCatalog().list()
        let out = ReminderPlanner.requests(plan: ReminderPlan(nightSurahsOn: true), dailyMinutes: 10, from: at(22, 0), calendar: cal, surahs: list, texts: texts)
        #expect(out.count == 2)
        let mulk = try #require(out.first { $0.id == ReminderPlanner.nightMulkID })
        let quls = try #require(out.first { $0.id == ReminderPlanner.nightQulsID })
        #expect(mulk.ayah == AyahRef(surah: 67, ayah: 1) && mulk.kind == .nightMulk)
        #expect(quls.ayah == AyahRef(surah: 112, ayah: 1) && quls.kind == .nightQuls)
        #expect(out.allSatisfy { $0.hour == 21 && $0.minute == 0 && $0.repeatsDaily })
        #expect(mulk.title == "Surah Al-Mulk" && quls.body == "Quls before sleep")
    }

    @Test func nightSurahsKeepTheirTimeWhateverTheDailyTime() async {
        let list = await BundledSurahCatalog().list()
        let plan = ReminderPlan(dailyReminderOn: true, hour: 5, minute: 15, nightSurahsOn: true)
        let out = ReminderPlanner.requests(plan: plan, dailyMinutes: 10, from: at(4, 0), calendar: cal, surahs: list, texts: texts)
        #expect(out.first { $0.kind == .daily }?.hour == 5)
        #expect(out.filter { $0.kind == .nightMulk || $0.kind == .nightQuls }.allSatisfy { $0.hour == 21 })
    }

    @Test func everyRequestSaysWhichReminderItIs() async {
        let list = await BundledSurahCatalog().list()
        let plan = ReminderPlan(dailyReminderOn: true, verseOfDayOn: true, nightSurahsOn: true)
        let out = ReminderPlanner.requests(plan: plan, dailyMinutes: 10, from: at(5, 0), calendar: cal, surahs: list, texts: texts, days: 2)
        #expect(out.map(\.kind) == [.daily, .nightMulk, .nightQuls, .verse, .verse])
    }
}

struct ReaderProfileTests {
    @Test func cleansTheName() {
        #expect(ReaderProfile.cleanName("  Amina \n") == "Amina")
        #expect(ReaderProfile.cleanName("   ") == nil)
        #expect(ReaderProfile.cleanName("A\u{0007}li") == "Ali")
        #expect(ReaderProfile.cleanName(String(repeating: "x", count: 100))?.count == ReaderProfile.maxNameLength)
    }

    @Test func clampsTheReminderTime() {
        let plan = ReminderPlan(hour: 30, minute: -5)
        #expect(plan.hour == 23 && plan.minute == 0)
    }

    @Test func roundTripsAndSurvivesBadData() throws {
        let profile = ReaderProfile(
            firstName: "Yusuf", greeting: .brother, goals: [.recite, .daily],
            arabicLevel: .slow, dailyMinutes: 15,
            reminders: ReminderPlan(dailyReminderOn: true, hour: 5, minute: 45, verseOfDayOn: true)
        )
        let data = try JSONEncoder().encode(profile)
        #expect(try JSONDecoder().decode(ReaderProfile.self, from: data) == profile)

        let broken = Data(#"{"firstName": 3, "goals": ["recite", "unknown"], "arabicLevel": "x"}"#.utf8)
        let decoded = try JSONDecoder().decode(ReaderProfile.self, from: broken)
        #expect(decoded.firstName == nil)
        #expect(decoded.goals == [.recite])
        #expect(decoded.arabicLevel == nil)
        #expect(decoded.reminders == ReminderPlan())
    }

    @Test func aPlanSavedBeforeNightRemindersDecodesWithThemOff() throws {
        let old = Data(#"{"dailyReminderOn": true, "hour": 7, "minute": 0, "verseOfDayOn": true}"#.utf8)
        let plan = try JSONDecoder().decode(ReminderPlan.self, from: old)
        #expect(plan.dailyReminderOn && plan.verseOfDayOn)
        #expect(plan.nightSurahsOn == false)
        #expect(ReminderPlan(nightSurahsOn: true).isAnyOn)
    }

    @Test func storePersistsAcrossInstances() async {
        let suite = "noor.tests.profile.\(UUID().uuidString)"
        let profile = ReaderProfile(firstName: "Maryam", greeting: .sister)
        await UserDefaultsReaderProfileStore(suiteName: suite).save(profile)
        #expect(await UserDefaultsReaderProfileStore(suiteName: suite).current() == profile)
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }
}

struct AnalyticsSettingsTests {
    @Test func analyticsIsOnForSettingsSavedBeforeTheSwitchExisted() throws {
        let old = Data(#"{"showArabic": true, "hasCompletedOnboarding": true}"#.utf8)
        #expect(try JSONDecoder().decode(ReaderSettings.self, from: old).analyticsEnabled)
        let off = ReaderSettings(analyticsEnabled: false)
        let roundTrip = try JSONDecoder().decode(ReaderSettings.self, from: JSONEncoder().encode(off))
        #expect(roundTrip.analyticsEnabled == false)
    }

    @Test func aDisabledTrackerRecordsNothing() {
        let tracker = InMemoryAnalyticsTracker()
        tracker.log(.verseRandom)
        tracker.setEnabled(false)
        tracker.log(.ramadanOpen)
        tracker.setUserProperty("ar", for: .appLanguage)
        #expect(tracker.names == ["verse_random"])
        #expect(tracker.properties.isEmpty)
    }
}
