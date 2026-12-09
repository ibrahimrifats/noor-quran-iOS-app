import Foundation

public enum RamadanUnit: String, CaseIterable, Hashable, Sendable, Codable {
    case pages
    case juz
}

/// A reading event recorded against the Ramadan plan (Task 021).
public struct ReadingEvent: Hashable, Sendable, Codable {
    public let date: Date
    public let pagesRead: Int

    public init(date: Date = Date(), pagesRead: Int) {
        self.date = date
        self.pagesRead = max(0, pagesRead)
    }
}

/// On-device Ramadan Quran reading plan (Madani 604-page Mushaf math).
public struct RamadanPlan: Hashable, Sendable, Codable {
    public static let madaniTotalPages = 604

    public var khatmTarget: Int
    public var totalDays: Int
    public var unit: RamadanUnit
    public var startDate: Date
    public var pagesCompleted: Int
    public var sessionsPerDay: Int

    public init(
        khatmTarget: Int = 1,
        totalDays: Int = 30,
        unit: RamadanUnit = .pages,
        startDate: Date = Date(),
        pagesCompleted: Int = 0,
        sessionsPerDay: Int = 5
    ) {
        self.khatmTarget = max(1, min(khatmTarget, 5))
        self.totalDays = max(1, min(totalDays, 30))
        self.unit = unit
        self.startDate = startDate
        self.pagesCompleted = max(0, pagesCompleted)
        self.sessionsPerDay = max(1, min(sessionsPerDay, 6))
    }

    public var totalPagesTarget: Int {
        Self.madaniTotalPages * khatmTarget
    }

    public var pagesPerDay: Int {
        Int(ceil(Double(totalPagesTarget) / Double(totalDays)))
    }

    public var pagesPerSession: Int {
        Int(ceil(Double(pagesPerDay) / Double(sessionsPerDay)))
    }

    public var pagesRemaining: Int {
        max(0, totalPagesTarget - pagesCompleted)
    }

    public var progressFraction: Double {
        guard totalPagesTarget > 0 else { return 0 }
        return min(1.0, Double(pagesCompleted) / Double(totalPagesTarget))
    }

    public var currentPageInMushaf: Int {
        min(Self.madaniTotalPages, (pagesCompleted % Self.madaniTotalPages) + 1)
    }

    public var currentJuz: Int {
        min(30, max(1, Int(ceil(Double(currentPageInMushaf) / 20.13))))
    }

    public func currentDay(now: Date = Date(), calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: startDate)
        let today = calendar.startOfDay(for: now)
        let diff = calendar.dateComponents([.day], from: start, to: today).day ?? 0
        return min(totalDays, max(1, diff + 1))
    }

    public func daysRemaining(now: Date = Date(), calendar: Calendar = .current) -> Int {
        max(0, totalDays - currentDay(now: now, calendar: calendar) + 1)
    }
}
