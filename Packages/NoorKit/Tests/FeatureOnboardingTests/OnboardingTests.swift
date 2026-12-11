import Foundation
import Testing
import NoorAuth
import NoorData
import NoorModel
@testable import FeatureOnboarding

struct OnboardingFlowTests {
    private func answers(reminders: ReminderPlan = ReminderPlan(dailyReminderOn: true, verseOfDayOn: true)) -> OnboardingAnswers {
        var a = OnboardingAnswers(language: "en", country: "BD", script: .uthmani)
        a.reminders = reminders
        return a
    }

    private let fresh = OnboardingFlow.Context(canAskNotifications: true, isSignedIn: false)

    @Test func progressCountsElevenQuestionScreens() {
        #expect(OnboardingStep.welcome.progressIndex == nil)
        #expect(OnboardingStep.language.progressIndex == 1)
        #expect(OnboardingStep.sync.progressIndex == 11)
        #expect(OnboardingStep.done.progressIndex == nil)
    }

    @Test func walksEveryScreenWhenNothingIsSkipped() {
        var step = OnboardingStep.welcome
        var seen = [step]
        while let next = OnboardingFlow.next(after: step, answers: answers(), context: fresh) {
            seen.append(next)
            step = next
        }
        #expect(seen == OnboardingStep.allCases)
    }

    @Test func skipsNotificationsWhenNoReminderIsOn() {
        let next = OnboardingFlow.next(after: .daily, answers: answers(reminders: ReminderPlan()), context: fresh)
        #expect(next == .mic)
    }

    @Test func skipsNotificationsWhenAlreadyAnswered() {
        let asked = OnboardingFlow.Context(canAskNotifications: false, isSignedIn: false)
        #expect(OnboardingFlow.next(after: .daily, answers: answers(), context: asked) == .mic)
    }

    @Test func skipsSyncWhenSignedIn() {
        let signedIn = OnboardingFlow.Context(canAskNotifications: true, isSignedIn: true)
        #expect(OnboardingFlow.next(after: .model, answers: answers(), context: signedIn) == .done)
        #expect(OnboardingFlow.next(after: .done, answers: answers(), context: signedIn) == nil)
    }

    @Test func learnersGetReadingHelp() {
        #expect(OnboardingFlow.wantsReadingHelp(.starting))
        #expect(OnboardingFlow.wantsReadingHelp(.slow))
        #expect(!OnboardingFlow.wantsReadingHelp(.fluent))
        #expect(!OnboardingFlow.wantsReadingHelp(.hafiz))
    }

    @Test func previewDropsAyahMarkers() {
        let words = OnboardingFlow.previewWords("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ ١")
        #expect(words.count == 4)
    }

    @Test func namesTranslationsAndFlags() {
        #expect(OnboardingFlow.translationName("english_saheeh") == "Saheeh")
        #expect(OnboardingFlow.flag("bd") == "🇧🇩")
    }
}

@MainActor
struct OnboardingViewModelTests {
    private struct Fixture {
        let settings = InMemorySettingsStore()
        let activity = InMemoryActivityStore()
        let profiles = InMemoryReaderProfileStore()
        let reminders: InMemoryReminderScheduler
        let auth = MockAuthSession()
        let analytics = InMemoryAnalyticsTracker()

        init(reminders: InMemoryReminderScheduler = InMemoryReminderScheduler()) {
            self.reminders = reminders
        }

        var dependencies: OnboardingDependencies {
            OnboardingDependencies(
                settings: settings, auth: auth, activity: activity, profiles: profiles,
                reminders: reminders, translations: StubTranslations(),
                scripture: StubScripture(), wordByWord: StubWords(),
                analytics: analytics
            )
        }
    }

    @Test func finishSavesEveryAnswerThenTheFlag() async {
        let fx = Fixture()
        let exit = ExitBox()
        let model = OnboardingViewModel(dependencies: fx.dependencies) { exit.value = $0 }
        await model.start()
        model.answers.language = "tr"
        model.answers.country = "TR"
        model.answers.firstName = "  Yusuf "
        model.answers.greeting = .brother
        model.toggleGoal(.recite)
        model.selectLevel(.slow)
        model.setScript(.indopak)
        model.answers.dailyMinutes = 15

        await model.finish(.readFatihah)

        let settings = await fx.settings.current()
        #expect(settings.appLanguageCode == "tr")
        #expect(settings.countryCode == "TR")
        #expect(settings.arabicScript == .indopak)
        #expect(settings.showWordByWord && settings.showTransliteration)
        #expect(settings.hasCompletedOnboarding)
        #expect(await fx.activity.log().dailyGoalMinutes == 15)
        let profile = await fx.profiles.current()
        #expect(profile.firstName == "Yusuf")
        #expect(profile.goals == [.recite])
        #expect(profile.arabicLevel == .slow)
        #expect(exit.value == .readFatihah)
        #expect(fx.analytics.events.last == .onboardingComplete(
            exit: "read_fatihah", dailyMinutes: 15, arabicLevel: .slow, goals: [.recite]
        ))
    }

    @Test func theFunnelCountsEachScreenReached() async {
        let fx = Fixture()
        let model = OnboardingViewModel(dependencies: fx.dependencies) { _ in }
        await model.start()
        model.goNext()
        #expect(fx.analytics.events == [
            .onboardingStepView(step: "welcome", index: 0),
            .onboardingStepView(step: "language", index: 1),
        ])
    }

    @Test func aTouchedSwitchSurvivesALevelChange() {
        let model = OnboardingViewModel(dependencies: Fixture().dependencies) { _ in }
        model.setWordByWord(false)
        model.selectLevel(.starting)
        #expect(model.answers.showWordByWord == false)
    }

    @Test func notNowTurnsRemindersOffWithoutAPrompt() async {
        let fx = Fixture()
        let model = OnboardingViewModel(dependencies: fx.dependencies) { _ in }
        model.skipNotifications()
        #expect(!model.answers.reminders.isAnyOn)
        #expect(await fx.reminders.promptCount == 0)
    }

    @Test func aDeniedPromptTurnsRemindersOff() async {
        let fx = Fixture(reminders: InMemoryReminderScheduler(answer: .denied))
        let model = OnboardingViewModel(dependencies: fx.dependencies) { _ in }
        await model.allowNotifications()
        #expect(await fx.reminders.promptCount == 1)
        #expect(fx.analytics.events.contains(.notificationPermission(allowed: false, source: .onboarding)))
        #expect(!model.answers.reminders.isAnyOn)
    }

    @Test func backReturnsToTheScreenBefore() {
        let model = OnboardingViewModel(dependencies: Fixture().dependencies) { _ in }
        model.goNext()
        model.goNext()
        #expect(model.step == .country)
        model.goBack()
        #expect(model.step == .language)
    }
}

@MainActor
private final class ExitBox {
    var value: OnboardingExit?
}

private struct StubTranslations: TranslationCatalog {
    func list() async throws -> [TranslationInfo] {
        [TranslationInfo(id: "english_saheeh", languageCode: "en", sourceURL: "", ayahCount: 6236)]
    }

    func defaultFor(languageCode: String) async throws -> TranslationInfo {
        try await list()[0]
    }
}

private struct StubScripture: ScriptureReader {
    func read(surah: Int, translationId: String) async throws -> SurahText? { nil }
}

private struct StubWords: WordByWordReader {
    func words(surah: Int, glossLanguage: String) async throws -> [AyahWords]? { nil }
    func glossLanguages() async throws -> [String] { ["en"] }
}
