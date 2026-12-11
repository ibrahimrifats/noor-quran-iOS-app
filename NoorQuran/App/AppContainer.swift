import FeatureOnboarding
import FeatureProfile
import Foundation
import NoorAnalyticsFirebase
import NoorAuth
import NoorData
import NoorI18n
import NoorModel
import NoorNetwork
import NoorRecitation
import NoorRecitationQuranLab
import NoorReminders
import NoorStorage

/// Composition root: the only place that decides which adapter backs each
/// port (manual dependency injection, no framework, so "where does this come
/// from?" is answered by reading one file). A new data feature is a new
/// port, a new adapter and one line here.
@MainActor
final class AppContainer {
    let storage: StorageAreas
    let appConfig: any AppConfigSource
    let quranFiles: any QuranDataFiles
    let surahs: any SurahCatalog
    let scripture: any ScriptureReader
    let translations: any TranslationCatalog
    let wordByWord: any WordByWordReader
    let tafseer: any TafseerReader
    let bookmarks: any BookmarkStore
    let likes: any LikeStore
    let settings: any SettingsStore
    let auth: any AuthSession
    let activity: any ActivityStore
    let ramadan: any RamadanPlanStore
    let feedback: any FeedbackSender
    /// What the reader shared in onboarding (on the device only).
    let profiles: any ReaderProfileStore
    /// Local reminders; also the notification delegate, so taps reach `RootView`.
    let reminderScheduler: UserNotificationReminderScheduler
    var reminders: any ReminderScheduler { reminderScheduler }
    /// Real Quran Lab TajweedFormer SDK adapter when `QURANLAB_KEY` is configured.
    let pronunciation: any PronunciationEngine
    let quranLabEngine: QuranLabPronunciationEngine?
    /// The AI model as a download in Settings; nil without a Quran Lab key.
    var recitationModel: (any RecitationModelStorage)? { quranLabEngine }
    /// Anonymous usage events (ADR 0007). Firebase only in release builds with
    /// keys, or a debug run launched with -FIRDebugEnabled; otherwise a no-op.
    let analytics: any AnalyticsTracker
    private let firebaseAnalytics: FirebaseAnalyticsTracker?

    init(secrets: BuildSecrets = .fromInfoPlist()) {
        let webOrigin = secrets.webOrigin.hasSuffix("/") ? String(secrets.webOrigin.dropLast()) : secrets.webOrigin

        // Debug builds may reach the local web app over plain HTTP; release builds never.
        #if DEBUG
        let cleartextHosts: Set<String> = webOrigin.hasPrefix("http://") ? Set([URLComponents(string: webOrigin)?.host].compactMap { $0 }) : []
        #else
        let cleartextHosts: Set<String> = []
        #endif

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let http = RetryingHTTPClient(inner: URLSessionHTTPClient(policy: URLPolicy(cleartextHosts: cleartextHosts), appVersion: version))

        let files = FileManager.default
        let caches = files.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let support = files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        storage = StorageAreas(
            cache: DiskFileStore(root: caches.appendingPathComponent("noor-data")),
            downloads: DiskFileStore(root: support.appendingPathComponent("noor-downloads"))
        )

        appConfig = RemoteAppConfigSource(
            url: "\(webOrigin)/quran/app-config.json",
            supabaseURL: secrets.supabaseURL,
            http: http,
            cache: storage.cache
        )
        quranFiles = CachedQuranDataFiles(
            config: appConfig,
            http: http,
            cache: storage.cache,
            downloads: storage.downloads,
            bundled: BundledQuranFiles.read
        )
        surahs = BundledSurahCatalog()
        scripture = StaticScriptureReader(files: quranFiles)
        translations = StaticTranslationCatalog(files: quranFiles)
        wordByWord = StaticWordByWordReader(files: quranFiles)
        tafseer = APITafseerReader(config: appConfig, http: http, cache: storage.cache)
        bookmarks = UserDefaultsBookmarkStore()
        likes = UserDefaultsLikeStore()
        settings = UserDefaultsSettingsStore()
        auth = SupabaseAuthSession(
            supabaseURL: secrets.supabaseURL,
            publishableKey: secrets.supabasePublishableKey
        )
        activity = UserDefaultsActivityStore()
        ramadan = UserDefaultsRamadanPlanStore()
        feedback = SupabaseFeedbackSender(
            supabaseURL: secrets.supabaseURL,
            publishableKey: secrets.supabasePublishableKey,
            appVersion: version
        )
        profiles = UserDefaultsReaderProfileStore()
        let scheduler = UserNotificationReminderScheduler()
        // Before launch finishes, so a tap that opened the app is not lost.
        scheduler.becomeDelegate()
        reminderScheduler = scheduler
        // No launch prefetch: the ~55 MB model downloads the first time the
        // reader practises (product decision), with the water-fill bar.
        if !secrets.quranLabKey.isEmpty {
            let ql = QuranLabPronunciationEngine(key: secrets.quranLabKey)
            quranLabEngine = ql
            pronunciation = ql
        } else {
            quranLabEngine = nil
            pronunciation = MockPronunciationEngine()
        }

        #if DEBUG
        let wantsAnalytics = ProcessInfo.processInfo.arguments.contains("-FIRDebugEnabled")
        #else
        let wantsAnalytics = true
        #endif
        if wantsAnalytics, secrets.firebase.isComplete {
            // Starts enabled so the launch's first events are buffered;
            // `startAnalytics()` applies the reader's choice before anything is sent.
            let tracker = FirebaseAnalyticsTracker(keys: secrets.firebase, enabled: true)
            firebaseAnalytics = tracker
            analytics = tracker
        } else {
            firebaseAnalytics = nil
            analytics = NoAnalyticsTracker()
        }
    }

    /// Configures Firebase after the first frame (no launch cost), with the
    /// reader's on/off choice applied first, then sets the grouping properties.
    func startAnalytics() async {
        guard let firebaseAnalytics else { return }
        let current = await settings.current()
        firebaseAnalytics.setEnabled(current.analyticsEnabled)
        firebaseAnalytics.start()
        await refreshAnalyticsProperties()
    }

    /// Grouping properties, never identity: language, script, Arabic level,
    /// signed in or not, reminders on or not.
    func refreshAnalyticsProperties() async {
        let current = await settings.current()
        let profile = await profiles.current()
        let signedIn = await auth.user != nil
        let script = current.arabicScript ?? LocaleDefaults.arabicScript(for: current.effectiveLanguageCode)
        analytics.setUserProperty(current.effectiveLanguageCode, for: .appLanguage)
        analytics.setUserProperty(script.rawValue, for: .script)
        analytics.setUserProperty(profile.arabicLevel?.rawValue, for: .arabicLevel)
        analytics.setUserProperty(signedIn ? "true" : "false", for: .hasAccount)
        analytics.setUserProperty(profile.reminders.isAnyOn ? "true" : "false", for: .remindersOn)
    }

    /// Reschedules every local reminder from the saved plan, in the current
    /// UI language. Idempotent: run at each launch (keeps the 30-day Verse of
    /// the Day window rolling), after onboarding and after a language change.
    func refreshReminders() async {
        let plan = await profiles.current().reminders
        let goal = await activity.log().dailyGoalMinutes
        let surahList = await surahs.list()
        let texts = ReminderTexts(
            dailyTitle: L10n.text(.onboardingNotifyReminderTitle),
            dailyBody: { L10n.text(.onboardingNotifyReminderBody, String($0)) },
            verseTitle: L10n.text(.onboardingDailyVerse),
            verseBody: { L10n.text(.onboardingNotifyVerseBody, $0, $1) },
            nightMulkTitle: L10n.text(.remindersNightMulkTitle),
            nightMulkBody: L10n.text(.remindersNightMulkBody),
            nightQulsTitle: L10n.text(.remindersNightQulsTitle),
            nightQulsBody: L10n.text(.remindersNightQulsBody)
        )
        let requests = ReminderPlanner.requests(
            plan: plan,
            dailyMinutes: goal,
            from: Date(),
            calendar: .current,
            surahs: surahList,
            texts: texts
        )
        await reminderScheduler.replaceAll(with: requests)
    }

    func onboardingDependencies() -> OnboardingDependencies {
        OnboardingDependencies(
            settings: settings,
            auth: auth,
            activity: activity,
            profiles: profiles,
            reminders: reminders,
            translations: translations,
            scripture: scripture,
            wordByWord: wordByWord,
            analytics: analytics
        )
    }

    func remindersSettings() -> RemindersSettingsModel {
        RemindersSettingsModel(
            profiles: profiles,
            scheduler: reminders,
            analytics: analytics,
            reschedule: { [weak self] in
                await self?.refreshReminders()
                await self?.refreshAnalyticsProperties()
            }
        )
    }
}
