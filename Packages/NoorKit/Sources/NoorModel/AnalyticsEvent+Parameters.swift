/// GA4 names and parameters for each event. The limits below are GA4's
/// (developers.google.com/analytics/devguides/collection/protocol/ga4/sending-events#limitations);
/// `AnalyticsEventTests` checks every case against them.
public extension AnalyticsEvent {
    static let maxNameLength = 40
    static let maxParameterCount = 25
    static let maxValueLength = 100

    var name: String {
        switch self {
        case .screenView: "screen_view"
        case .surahOpen: "surah_open"
        case .readSessionEnd: "read_session_end"
        case .readerModeChange: "reader_mode_change"
        case .tafseerOpen: "tafseer_open"
        case .translationChange: "translation_change"
        case .readerSettingChange: "reader_setting_change"
        case .contentLoadFailed: "content_load_failed"
        case .practiceStart: "practice_start"
        case .practiceEnd: "practice_end"
        case .micPermission: "mic_permission"
        case .modelDownload: "model_download"
        case .checksDetailsOpen: "checks_details_open"
        case .memorizePeek: "memorize_peek"
        case .memorizeRevealAll: "memorize_reveal_all"
        case .verseLike: "verse_like"
        case .verseBookmark: "verse_bookmark"
        case .verseShare: "verse_share"
        case .verseRandom: "verse_random"
        case .ramadanOpen: "ramadan_open"
        case let .ramadanPlanSaved(isNew, _, _, _): isNew ? "ramadan_plan_created" : "ramadan_plan_updated"
        case .ramadanPagesLogged: "ramadan_pages_logged"
        case .courseOpen: "course_open"
        case .onboardingStepView: "onboarding_step_view"
        case .onboardingComplete: "onboarding_complete"
        case .login: "login"
        case .dailyGoalSet: "daily_goal_set"
        case .notificationPermission: "notification_permission"
        case .reminderOpen: "reminder_open"
        case .reminderToggle: "reminder_toggle"
        case .feedbackSubmit: "feedback_submit"
        case .languageChange: "language_change"
        }
    }

    /// Parameters with string values cut to GA4's 100 characters.
    var parameters: [String: AnalyticsValue] {
        rawParameters.mapValues { value in
            if case let .string(text) = value, text.count > Self.maxValueLength {
                return .string(String(text.prefix(Self.maxValueLength)))
            }
            return value
        }
    }

    private var rawParameters: [String: AnalyticsValue] {
        switch self {
        case let .screenView(screen):
            return ["screen_name": .string(screen.rawValue), "screen_class": .string(screen.rawValue)]
        case let .surahOpen(surah, mode, source):
            return ["surah": .int(surah), "mode": .string(mode.rawValue), "source": .string(source.rawValue)]
        case let .readSessionEnd(surah, mode, seconds):
            return ["surah": .int(surah), "mode": .string(mode.rawValue), "duration_sec": .int(max(seconds, 0))]
        case let .readerModeChange(surah, from, to):
            return ["surah": .int(surah), "from": .string(from.rawValue), "to": .string(to.rawValue)]
        case let .tafseerOpen(surah), let .checksDetailsOpen(surah), let .memorizePeek(surah),
             let .memorizeRevealAll(surah), let .verseLike(surah), let .verseBookmark(surah), let .verseShare(surah):
            return ["surah": .int(surah)]
        case let .translationChange(id):
            return ["translation_id": .string(id)]
        case let .readerSettingChange(setting, value):
            return ["setting": .string(setting.rawValue), "value": .string(value)]
        case let .contentLoadFailed(kind):
            return ["kind": .string(kind.rawValue)]
        case let .practiceStart(surah, mode):
            return ["surah": .int(surah), "mode": .string(mode.rawValue)]
        case let .practiceEnd(surah, mode, result, checksCount, seconds):
            var params: [String: AnalyticsValue] = [
                "surah": .int(surah),
                "mode": .string(mode.rawValue),
                "checks_count": .int(max(checksCount, 0)),
                "duration_sec": .int(max(seconds, 0)),
            ]
            switch result {
            case .ended: params["result"] = .string("ended")
            case .cancelled: params["result"] = .string("cancelled")
            case let .failed(reason):
                params["result"] = .string("failed")
                params["failure_reason"] = .string(reason)
            }
            return params
        case let .micPermission(granted):
            return ["result": .string(granted ? "granted" : "denied")]
        case let .modelDownload(status, seconds):
            var params: [String: AnalyticsValue] = ["status": .string(status.rawValue)]
            if let seconds { params["duration_sec"] = .int(max(seconds, 0)) }
            return params
        case .verseRandom, .ramadanOpen, .feedbackSubmit:
            return [:]
        case let .ramadanPlanSaved(_, khatms, days, hasSessions):
            // GA4 receives the web's booleans as "true"/"false" text too.
            return ["khatms": .int(khatms), "days": .int(days), "has_sessions": .string(hasSessions ? "true" : "false")]
        case let .ramadanPagesLogged(pages):
            return ["pages": .int(pages)]
        case let .courseOpen(course):
            return ["course": .string(course.rawValue), "status": .string("coming_soon")]
        case let .onboardingStepView(step, index):
            return ["step": .string(step), "index": .int(index)]
        case let .onboardingComplete(exit, minutes, level, goals):
            var params: [String: AnalyticsValue] = [
                "exit": .string(exit),
                "daily_minutes": .int(minutes),
                "goals": .string(goals.map(\.rawValue).sorted().joined(separator: ",")),
            ]
            if let level { params["arabic_level"] = .string(level.rawValue) }
            return params
        case let .login(method):
            return ["method": .string(method.rawValue)]
        case let .dailyGoalSet(minutes):
            return ["minutes": .int(minutes)]
        case let .notificationPermission(allowed, source):
            return ["result": .string(allowed ? "allowed" : "denied"), "source": .string(source.rawValue)]
        case let .reminderOpen(kind):
            return ["kind": .string(kind.rawValue)]
        case let .reminderToggle(kind, on):
            return ["kind": .string(kind.rawValue), "on": .string(on ? "true" : "false")]
        case let .languageChange(language):
            return ["lang": .string(language)]
        }
    }
}
