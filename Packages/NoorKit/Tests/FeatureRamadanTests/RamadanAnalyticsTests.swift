import FeatureRamadan
import NoorData
import NoorModel
import Testing

@MainActor
struct RamadanAnalyticsTests {
    @Test func firstSaveIsCreatedThenUpdatedWithTheWebParameters() async {
        let tracker = InMemoryAnalyticsTracker()
        let model = RamadanViewModel(store: InMemoryRamadanPlanStore(), analytics: tracker)
        await model.load()
        model.draftKhatmTarget = 2
        model.draftTotalDays = 29
        model.draftSessionsPerDay = 0
        await model.savePlan()
        await model.savePlan()

        #expect(tracker.names == ["ramadan_plan_created", "ramadan_plan_updated"])
        #expect(tracker.events.first?.parameters == ["khatms": .int(2), "days": .int(29), "has_sessions": .string("false")])
    }

    @Test func loggedPagesAreCounted() async {
        let tracker = InMemoryAnalyticsTracker()
        let model = RamadanViewModel(store: InMemoryRamadanPlanStore(), analytics: tracker)
        await model.savePlan()
        await model.logPages(12)
        #expect(tracker.events.last == .ramadanPagesLogged(pages: 12))
    }
}
