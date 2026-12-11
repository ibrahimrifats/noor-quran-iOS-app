import Foundation

/// How the reader would like to be addressed. Used only for wording; never shared.
public enum ReaderGreeting: String, Codable, Sendable, CaseIterable {
    case brother
    case sister
    case preferNot
}

/// Why the reader opened the app. Used to suggest a first step.
public enum ReadingGoal: String, Codable, Sendable, CaseIterable, Hashable {
    case daily
    case meaning
    case recite
    case memorize
    case khatm
}

/// The reader's own sense of their Arabic reading. It is not a test or a grade.
public enum ArabicLevel: String, Codable, Sendable, CaseIterable {
    case starting
    case slow
    case fluent
    case hafiz
}

/// Local reminders the reader chose. Scheduled on the device only (INVARIANTS #4).
public struct ReminderPlan: Codable, Sendable, Equatable {
    public var dailyReminderOn: Bool
    public var hour: Int
    public var minute: Int
    public var verseOfDayOn: Bool
    /// Two reminders at 9 PM: Surah Al-Mulk, and Al-Ikhlas, Al-Falaq and An-Nas.
    public var nightSurahsOn: Bool

    public static let defaultHour = 6
    public static let defaultMinute = 30
    /// Fixed at 9 PM (product decision); not a reader setting.
    public static let nightHour = 21
    public static let nightMinute = 0

    public init(
        dailyReminderOn: Bool = false,
        hour: Int = ReminderPlan.defaultHour,
        minute: Int = ReminderPlan.defaultMinute,
        verseOfDayOn: Bool = false,
        nightSurahsOn: Bool = false
    ) {
        self.dailyReminderOn = dailyReminderOn
        self.hour = min(max(hour, 0), 23)
        self.minute = min(max(minute, 0), 59)
        self.verseOfDayOn = verseOfDayOn
        self.nightSurahsOn = nightSurahsOn
    }

    public var isAnyOn: Bool { dailyReminderOn || verseOfDayOn || nightSurahsOn }

    public init(from decoder: any Decoder) {
        let c = try? decoder.container(keyedBy: CodingKeys.self)
        self.init(
            dailyReminderOn: (try? c?.decodeIfPresent(Bool.self, forKey: .dailyReminderOn)) ?? false,
            hour: (try? c?.decodeIfPresent(Int.self, forKey: .hour)) ?? Self.defaultHour,
            minute: (try? c?.decodeIfPresent(Int.self, forKey: .minute)) ?? Self.defaultMinute,
            verseOfDayOn: (try? c?.decodeIfPresent(Bool.self, forKey: .verseOfDayOn)) ?? false,
            nightSurahsOn: (try? c?.decodeIfPresent(Bool.self, forKey: .nightSurahsOn)) ?? false
        )
    }
}

/// What the reader told us during onboarding. Kept on the device only.
public struct ReaderProfile: Codable, Sendable, Equatable {
    public var firstName: String?
    public var greeting: ReaderGreeting?
    public var goals: Set<ReadingGoal>
    public var arabicLevel: ArabicLevel?
    public var dailyMinutes: Int?
    public var reminders: ReminderPlan

    public static let empty = ReaderProfile()
    public static let maxNameLength = 40

    public init(
        firstName: String? = nil,
        greeting: ReaderGreeting? = nil,
        goals: Set<ReadingGoal> = [],
        arabicLevel: ArabicLevel? = nil,
        dailyMinutes: Int? = nil,
        reminders: ReminderPlan = ReminderPlan()
    ) {
        self.firstName = Self.cleanName(firstName)
        self.greeting = greeting
        self.goals = goals
        self.arabicLevel = arabicLevel
        self.dailyMinutes = dailyMinutes
        self.reminders = reminders
    }

    /// Trims spaces, drops control characters and caps the length, so a pasted
    /// paragraph cannot end up in a notification or a header.
    public static func cleanName(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let kept = raw.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) }
        let trimmed = String(String.UnicodeScalarView(kept)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(maxNameLength))
    }

    /// Field-by-field decoding so corrupt or partial data falls back to defaults.
    public init(from decoder: any Decoder) {
        let c = try? decoder.container(keyedBy: CodingKeys.self)
        let rawGoals = (try? c?.decodeIfPresent([String].self, forKey: .goals)) ?? []
        self.init(
            firstName: try? c?.decodeIfPresent(String.self, forKey: .firstName),
            greeting: try? c?.decodeIfPresent(ReaderGreeting.self, forKey: .greeting),
            goals: Set(rawGoals.compactMap(ReadingGoal.init(rawValue:))),
            arabicLevel: try? c?.decodeIfPresent(ArabicLevel.self, forKey: .arabicLevel),
            dailyMinutes: try? c?.decodeIfPresent(Int.self, forKey: .dailyMinutes),
            reminders: (try? c?.decodeIfPresent(ReminderPlan.self, forKey: .reminders)) ?? ReminderPlan()
        )
    }
}
