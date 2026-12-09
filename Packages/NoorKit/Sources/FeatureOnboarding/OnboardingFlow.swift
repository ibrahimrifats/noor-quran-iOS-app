import Foundation
import NoorModel

/// The 13 screens of the onboarding design, in order.
public enum OnboardingStep: Int, CaseIterable, Sendable, Comparable {
    case welcome
    case language
    case country
    case about
    case goals
    case level
    case style
    case daily
    case notify
    case mic
    case model
    case sync
    case done

    /// The progress bar counts the 11 question screens, not Welcome or All set.
    public static let progressCount = 11

    /// 1…11 for the progress bar; nil on Welcome and All set.
    public var progressIndex: Int? {
        (1...Self.progressCount).contains(rawValue) ? rawValue : nil
    }

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Where the reader goes after "All set".
public enum OnboardingExit: Sendable, Equatable {
    case home
    case readFatihah
}

/// Everything the reader chose. Nothing is saved until they finish, except
/// the UI language, which has to change at once so the next screens read in it.
public struct OnboardingAnswers: Equatable, Sendable {
    public var language: String
    public var country: String
    public var firstName = ""
    public var greeting: ReaderGreeting?
    public var goals: Set<ReadingGoal> = []
    public var level: ArabicLevel?
    public var script: ArabicScript
    public var translationId: String?
    public var showWordByWord = false
    public var showTransliteration = false
    /// Set once the reader flips a reading-view switch, so a later change of
    /// Arabic level no longer overrides their choice.
    public var styleTouched = false
    public var dailyMinutes = 10
    public var reminders = ReminderPlan(dailyReminderOn: true, verseOfDayOn: true)

    public init(language: String, country: String, script: ArabicScript) {
        self.language = language
        self.country = country
        self.script = script
    }

    /// The `ReaderProfile` to store when onboarding finishes.
    public var profile: ReaderProfile {
        ReaderProfile(
            firstName: firstName,
            greeting: greeting,
            goals: goals,
            arabicLevel: level,
            dailyMinutes: dailyMinutes,
            reminders: reminders
        )
    }
}

/// The daily goals the design offers, with their labels' meaning.
public enum DailyGoalChoice: Int, CaseIterable, Sendable {
    case easy = 5
    case steady = 10
    case focused = 15
    case serious = 30
}

/// Pure navigation rules, kept apart from the view model so they are tested alone.
public enum OnboardingFlow {
    public struct Context: Equatable, Sendable {
        /// The system notification prompt has not been answered yet.
        public var canAskNotifications: Bool
        public var isSignedIn: Bool

        public init(canAskNotifications: Bool, isSignedIn: Bool) {
            self.canAskNotifications = canAskNotifications
            self.isSignedIn = isSignedIn
        }
    }

    /// The step after `step`, skipping screens that have nothing to ask:
    /// - Notifications, when no reminder is on (INVARIANTS #4: a permission is
    ///   asked only for a feature the reader turned on) or the prompt was answered.
    /// - Sync, when the reader is already signed in.
    public static func next(after step: OnboardingStep, answers: OnboardingAnswers, context: Context) -> OnboardingStep? {
        var candidate = OnboardingStep(rawValue: step.rawValue + 1)
        while let current = candidate, shouldSkip(current, answers: answers, context: context) {
            candidate = OnboardingStep(rawValue: current.rawValue + 1)
        }
        return candidate
    }

    static func shouldSkip(_ step: OnboardingStep, answers: OnboardingAnswers, context: Context) -> Bool {
        switch step {
        case .notify: !answers.reminders.isAnyOn || !context.canAskNotifications
        case .sync: context.isSignedIn
        default: false
        }
    }

    /// Readers who are still learning get word-by-word meanings and
    /// transliteration switched on (the design's note under the levels).
    public static func wantsReadingHelp(_ level: ArabicLevel) -> Bool {
        switch level {
        case .starting, .slow: true
        case .fluent, .hafiz: false
        }
    }

    /// Splits an ayah into words for the preview, dropping anything without an
    /// Arabic letter (ayah-end markers, digits).
    public static func previewWords(_ arabic: String) -> [String] {
        arabic.split(whereSeparator: \.isWhitespace)
            .map(String.init)
            .filter { word in word.unicodeScalars.contains { (0x0620...0x064A).contains($0.value) || (0x0671...0x06D3).contains($0.value) } }
    }

    /// "english_saheeh" → "Saheeh". Same rule as the reader's translation picker.
    public static func translationName(_ id: String) -> String {
        let parts = id.split(separator: "_")
        guard parts.count > 1 else { return id.capitalized }
        return parts.dropFirst().map(\.capitalized).joined(separator: " ")
    }

    /// Regional-indicator flag for an ISO 3166 code ("BD" → 🇧🇩).
    public static func flag(_ code: String) -> String {
        code.uppercased().unicodeScalars
            .compactMap { UnicodeScalar(127_397 + $0.value) }
            .map(String.init)
            .joined()
    }
}
