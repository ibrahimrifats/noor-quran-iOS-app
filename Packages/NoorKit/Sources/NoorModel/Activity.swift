import Foundation

/// A single on-device reading or recitation practice event (never uploaded).
public struct ActivityEvent: Hashable, Sendable, Codable {
    public let date: Date
    public let surah: Int
    public let ayatCount: Int
    public let minutes: Int
    public let isPractice: Bool

    public init(date: Date = Date(), surah: Int, ayatCount: Int, minutes: Int, isPractice: Bool = false) {
        self.date = date
        self.surah = surah
        self.ayatCount = max(0, ayatCount)
        self.minutes = max(0, minutes)
        self.isPractice = isPractice
    }
}

/// Aggregated reading activity for one local calendar day (`yyyy-MM-dd`).
public struct DailyActivity: Hashable, Sendable, Codable, Identifiable {
    public let dayKey: String
    public var minutes: Int
    public var ayatRead: Int
    public var practiceSessions: Int

    public var id: String { dayKey }

    public init(dayKey: String, minutes: Int = 0, ayatRead: Int = 0, practiceSessions: Int = 0) {
        self.dayKey = dayKey
        self.minutes = minutes
        self.ayatRead = ayatRead
        self.practiceSessions = practiceSessions
    }
}

/// Full on-device reading activity log (Task 015).
public struct ActivityLog: Hashable, Sendable, Codable {
    public var dailyGoalMinutes: Int
    public var days: [String: DailyActivity]
    public var recentSurahs: [Int]

    public static let empty = ActivityLog()

    public init(dailyGoalMinutes: Int = 15, days: [String: DailyActivity] = [:], recentSurahs: [Int] = []) {
        self.dailyGoalMinutes = max(5, min(dailyGoalMinutes, 180))
        self.days = days
        self.recentSurahs = recentSurahs
    }

    public func stats(now: Date = Date(), calendar: Calendar = .current) -> ActivityStats {
        let todayKey = Self.dayKey(for: now, calendar: calendar)
        let today = days[todayKey] ?? DailyActivity(dayKey: todayKey)

        let totalMinutes = days.values.reduce(0) { $0 + $1.minutes }
        let totalAyat = days.values.reduce(0) { $0 + $1.ayatRead }
        let totalPractice = days.values.reduce(0) { $0 + $1.practiceSessions }

        // Last 7 local days (oldest -> today)
        var weekPoints: [DailyActivity] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            if let d = calendar.date(byAdding: .day, value: -offset, to: now) {
                let key = Self.dayKey(for: d, calendar: calendar)
                weekPoints.append(days[key] ?? DailyActivity(dayKey: key))
            }
        }

        // Current streak (local midnight)
        var currentStreak = 0
        var cursor = now
        while true {
            let key = Self.dayKey(for: cursor, calendar: calendar)
            if let entry = days[key], (entry.minutes > 0 || entry.ayatRead > 0) {
                currentStreak += 1
                guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
                cursor = prev
            } else if currentStreak == 0, calendar.isDate(cursor, inSameDayAs: now) {
                // Allow streak to continue if user hasn't read yet today but read yesterday.
                guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
                cursor = prev
                let prevKey = Self.dayKey(for: cursor, calendar: calendar)
                if let entry = days[prevKey], (entry.minutes > 0 || entry.ayatRead > 0) {
                    continue
                } else {
                    break
                }
            } else {
                break
            }
        }

        // Longest streak
        let activeKeys = days.values
            .filter { $0.minutes > 0 || $0.ayatRead > 0 }
            .map(\.dayKey)
            .sorted()
        var longest = 0
        var run = 0
        var lastDate: Date?
        for key in activeKeys {
            guard let date = Self.date(from: key, calendar: calendar) else { continue }
            if let prev = lastDate,
               let nextExpected = calendar.date(byAdding: .day, value: 1, to: prev),
               calendar.isDate(nextExpected, inSameDayAs: date) {
                run += 1
            } else {
                run = 1
            }
            longest = max(longest, run)
            lastDate = date
        }

        return ActivityStats(
            todayMinutes: today.minutes,
            todayAyat: today.ayatRead,
            dailyGoalMinutes: dailyGoalMinutes,
            currentStreak: currentStreak,
            longestStreak: max(longest, currentStreak),
            totalMinutes: totalMinutes,
            totalAyat: totalAyat,
            totalPracticeSessions: totalPractice,
            lastSevenDays: weekPoints
        )
    }

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }

    public static func date(from dayKey: String, calendar: Calendar = .current) -> Date? {
        let parts = dayKey.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

public struct ActivityStats: Hashable, Sendable {
    public let todayMinutes: Int
    public let todayAyat: Int
    public let dailyGoalMinutes: Int
    public let currentStreak: Int
    public let longestStreak: Int
    public let totalMinutes: Int
    public let totalAyat: Int
    public let totalPracticeSessions: Int
    public let lastSevenDays: [DailyActivity]

    public var goalProgress: Double {
        guard dailyGoalMinutes > 0 else { return 0 }
        return min(1.0, Double(todayMinutes) / Double(dailyGoalMinutes))
    }
}
