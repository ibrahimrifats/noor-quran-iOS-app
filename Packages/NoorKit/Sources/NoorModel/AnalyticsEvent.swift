/// The usage events the app may send, one case per row of the shared catalog
/// (`learn-quran-with-ai/docs/analytics/events.md`, used by iOS, Android and
/// the web). Typed so a call site cannot invent a name or attach personal
/// data: there is no case that carries a name, email, free text, audio or a
/// place. Surah and ayah numbers are public facts, not personal data.
public enum AnalyticsEvent: Sendable, Equatable {
    case screenView(AnalyticsScreen)

    // Reading
    case surahOpen(surah: Int, mode: ReaderMode, source: SurahOpenSource)
    case readSessionEnd(surah: Int, mode: ReaderMode, durationSeconds: Int)
    case readerModeChange(surah: Int, from: ReaderMode, to: ReaderMode)
    case tafseerOpen(surah: Int)
    case translationChange(translationID: String)
    case readerSettingChange(setting: ReaderSettingName, value: String)
    case contentLoadFailed(kind: ContentKind)

    // Read with AI and Memorise
    case practiceStart(surah: Int, mode: ReaderMode)
    case practiceEnd(surah: Int, mode: ReaderMode, result: PracticeResult, checksCount: Int, durationSeconds: Int)
    case micPermission(granted: Bool)
    case modelDownload(status: ModelDownloadStatus, durationSeconds: Int?)
    case checksDetailsOpen(surah: Int)
    case memorizePeek(surah: Int)
    case memorizeRevealAll(surah: Int)

    // Verse Flow
    case verseLike(surah: Int)
    case verseBookmark(surah: Int)
    case verseShare(surah: Int)
    case verseRandom

    // Ramadan plan (same names and parameters as the web's ramadan-app.tsx)
    case ramadanOpen
    case ramadanPlanSaved(isNew: Bool, khatms: Int, days: Int, hasSessions: Bool)
    case ramadanPagesLogged(pages: Int)

    // Courses (coming soon: counts interest before they ship)
    case courseOpen(Course)

    // Onboarding and account
    case onboardingStepView(step: String, index: Int)
    case onboardingComplete(exit: String, dailyMinutes: Int, arabicLevel: ArabicLevel?, goals: Set<ReadingGoal>)
    case login(method: SignInMethod)

    // Habits and reminders
    case dailyGoalSet(minutes: Int)
    case notificationPermission(allowed: Bool, source: PermissionSource)
    case reminderOpen(kind: ReminderKind)
    case reminderToggle(kind: ReminderKind, on: Bool)

    // App
    case feedbackSubmit
    case languageChange(language: String)
}

public enum AnalyticsScreen: String, Sendable, CaseIterable {
    case home, verseFlow = "verse_flow", dashboard, profile, reader, ramadan, learn, onboarding, feedback
}

public enum SurahOpenSource: String, Sendable, CaseIterable {
    case home, dashboard, notification, ramadan
    case verseFlow = "verse_flow"
    case onboarding
    case nextPrevious = "next_prev"
}

public enum ReaderSettingName: String, Sendable, CaseIterable {
    case script, wordByWord = "word_by_word", transliteration, showTranslation = "show_translation"
}

public enum ContentKind: String, Sendable, CaseIterable {
    case surah
}

public enum PracticeResult: Sendable, Equatable {
    case ended
    case cancelled
    /// A short, fixed code (e.g. "model_unavailable"), never an error message.
    case failed(reason: String)
}

public enum ModelDownloadStatus: String, Sendable, CaseIterable {
    case start, success, fail
}

public enum Course: String, Sendable, CaseIterable {
    case arabicLetters = "arabic_letters", tajweed, vocabulary, grammar
}

public enum SignInMethod: String, Sendable, CaseIterable {
    case apple, google
}

public enum PermissionSource: String, Sendable, CaseIterable {
    case onboarding, profile
}

/// Which local reminder a notification is. Also its analytics label.
public enum ReminderKind: String, Sendable, CaseIterable, Codable {
    case daily
    case verse
    case nightMulk = "night_mulk"
    case nightQuls = "night_quls"
}

/// Properties of the reader that help group usage (never who they are).
public enum AnalyticsUserProperty: String, Sendable, CaseIterable {
    case appLanguage = "app_language"
    case script
    case arabicLevel = "arabic_level"
    case hasAccount = "has_account"
    case remindersOn = "reminders_on"
}

/// A parameter value GA4 accepts: text or a whole number.
public enum AnalyticsValue: Sendable, Equatable {
    case string(String)
    case int(Int)
}
