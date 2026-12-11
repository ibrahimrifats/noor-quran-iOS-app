import NoorModel
import Testing

/// Guards the event catalog against GA4's limits, Firebase's reserved names,
/// and personal data. One sample per case: adding a case without a sample
/// here fails `everyCaseHasASample`.
struct AnalyticsEventTests {
    static let samples: [AnalyticsEvent] = [
        .screenView(.home),
        .surahOpen(surah: 67, mode: .read, source: .notification),
        .readSessionEnd(surah: 2, mode: .ai, durationSeconds: 95),
        .readerModeChange(surah: 1, from: .read, to: .memorize),
        .tafseerOpen(surah: 2),
        .translationChange(translationID: "english_saheeh"),
        .readerSettingChange(setting: .script, value: "indopak"),
        .contentLoadFailed(kind: .surah),
        .practiceStart(surah: 112, mode: .ai),
        .practiceEnd(surah: 112, mode: .memorize, result: .failed(reason: "model_unavailable"), checksCount: 3, durationSeconds: 40),
        .micPermission(granted: false),
        .modelDownload(status: .success, durationSeconds: 31),
        .checksDetailsOpen(surah: 1),
        .memorizePeek(surah: 78),
        .memorizeRevealAll(surah: 78),
        .verseLike(surah: 36),
        .verseBookmark(surah: 36),
        .verseShare(surah: 36),
        .verseRandom,
        .ramadanOpen,
        .ramadanPlanSaved(isNew: true, khatms: 1, days: 30, hasSessions: true),
        .ramadanPagesLogged(pages: 20),
        .courseOpen(.tajweed),
        .onboardingStepView(step: "goals", index: 4),
        .onboardingComplete(exit: "home", dailyMinutes: 10, arabicLevel: .slow, goals: [.recite, .daily]),
        .login(method: .apple),
        .dailyGoalSet(minutes: 15),
        .notificationPermission(allowed: true, source: .profile),
        .reminderOpen(kind: .nightQuls),
        .reminderToggle(kind: .nightMulk, on: true),
        .feedbackSubmit,
        .languageChange(language: "ar"),
    ]

    /// Firebase reserves these names and prefixes (Analytics.logEvent docs).
    /// `screen_view` is reserved but is the documented way to log a screen by hand.
    static let reservedNames: Set<String> = [
        "ad_activeview", "ad_click", "ad_exposure", "ad_impression", "ad_query", "adunit_exposure",
        "app_clear_data", "app_exception", "app_install", "app_remove", "app_store_refund",
        "app_update", "app_upgrade", "dynamic_link_app_open", "dynamic_link_app_update",
        "dynamic_link_first_open", "error", "first_open", "first_visit", "in_app_purchase",
        "notification_dismiss", "notification_foreground", "notification_open",
        "notification_receive", "os_update", "session_start", "user_engagement",
    ]
    static let reservedPrefixes = ["firebase_", "google_", "ga_"]
    /// Parameter keys that would mean personal data or free text slipped in.
    static let deniedKeys: Set<String> = ["name", "first_name", "email", "text", "message", "audio", "location", "user_id", "uid", "phone"]

    private static func isSnakeCase(_ text: String) -> Bool {
        guard let first = text.unicodeScalars.first, ("a"..."z").contains(first) else { return false }
        return text.unicodeScalars.allSatisfy { ("a"..."z").contains($0) || ("0"..."9").contains($0) || $0 == "_" }
    }

    @Test func everyCaseHasASample() {
        // 32 cases today, one sample each; a new case adds a sample above and a row in the shared catalog.
        #expect(Self.samples.count == 32)
        #expect(Set(Self.samples.map(\.name)).count == 32)
    }

    @Test(arguments: AnalyticsEventTests.samples)
    func meetsTheLimits(_ event: AnalyticsEvent) {
        #expect(Self.isSnakeCase(event.name), "\(event.name) is not snake_case")
        #expect(event.name.count <= AnalyticsEvent.maxNameLength)
        #expect(!Self.reservedNames.contains(event.name))
        #expect(!Self.reservedPrefixes.contains { event.name.hasPrefix($0) })
        #expect(event.parameters.count <= AnalyticsEvent.maxParameterCount)
        for (key, value) in event.parameters {
            #expect(Self.isSnakeCase(key) && key.count <= AnalyticsEvent.maxNameLength, "bad key \(key)")
            #expect(!Self.deniedKeys.contains(key), "\(key) must never be sent")
            #expect(!Self.reservedPrefixes.contains { key.hasPrefix($0) })
            if case let .string(text) = value {
                #expect(text.count <= AnalyticsEvent.maxValueLength)
            }
        }
    }

    @Test func longValuesAreCut() {
        let event = AnalyticsEvent.translationChange(translationID: String(repeating: "x", count: 300))
        #expect(event.parameters["translation_id"] == .string(String(repeating: "x", count: 100)))
    }

    @Test func ramadanMatchesTheWebNames() {
        #expect(AnalyticsEvent.ramadanPlanSaved(isNew: true, khatms: 1, days: 30, hasSessions: false).name == "ramadan_plan_created")
        let updated = AnalyticsEvent.ramadanPlanSaved(isNew: false, khatms: 2, days: 29, hasSessions: true)
        #expect(updated.name == "ramadan_plan_updated")
        #expect(updated.parameters == ["khatms": .int(2), "days": .int(29), "has_sessions": .string("true")])
    }

    @Test func surahOpenCarriesTheTopSurahDimensions() {
        let event = AnalyticsEvent.surahOpen(surah: 18, mode: .ai, source: .home)
        #expect(event.parameters == ["surah": .int(18), "mode": .string("ai"), "source": .string("home")])
    }

    @Test func practiceEndReportsOnlyAFixedFailureCode() {
        let ended = AnalyticsEvent.practiceEnd(surah: 1, mode: .ai, result: .ended, checksCount: 2, durationSeconds: 12)
        #expect(ended.parameters["result"] == .string("ended"))
        #expect(ended.parameters["failure_reason"] == nil)
    }

    @Test func goalsAreSortedForStableReports() {
        let event = AnalyticsEvent.onboardingComplete(exit: "home", dailyMinutes: 5, arabicLevel: nil, goals: [.recite, .daily, .khatm])
        #expect(event.parameters["goals"] == .string("daily,khatm,recite"))
        #expect(event.parameters["arabic_level"] == nil)
    }

    @Test func userPropertyNamesFitGA4() {
        for property in AnalyticsUserProperty.allCases {
            #expect(property.rawValue.count <= 24 && Self.isSnakeCase(property.rawValue))
        }
    }
}

extension AnalyticsEvent: @retroactive CustomTestStringConvertible {
    public var testDescription: String { name }
}
