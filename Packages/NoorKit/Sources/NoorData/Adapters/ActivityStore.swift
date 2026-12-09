import Foundation
import NoorModel

/// On-device reading activity store (Task 015). Never uploaded.
public protocol ActivityStore: Sendable {
    func log() async -> ActivityLog
    func record(_ event: ActivityEvent) async
    func setDailyGoal(_ minutes: Int) async
    func clear() async
}

public actor UserDefaultsActivityStore: ActivityStore {
    private let defaults: UserDefaults
    private let key: String
    private var cached: ActivityLog

    public init(suiteName: String? = nil, key: String = "noor.activity.log.v1") {
        let resolved = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.defaults = resolved
        self.key = key
        if let data = resolved.data(forKey: key),
           let decoded = try? JSONDecoder().decode(ActivityLog.self, from: data) {
            self.cached = decoded
        } else {
            self.cached = .empty
        }
    }

    public func log() async -> ActivityLog { cached }

    public func record(_ event: ActivityEvent) async {
        let dayKey = ActivityLog.dayKey(for: event.date)
        var entry = cached.days[dayKey] ?? DailyActivity(dayKey: dayKey)
        entry.minutes += event.minutes
        entry.ayatRead += event.ayatCount
        if event.isPractice { entry.practiceSessions += 1 }
        cached.days[dayKey] = entry

        cached.recentSurahs.removeAll { $0 == event.surah }
        cached.recentSurahs.insert(event.surah, at: 0)
        if cached.recentSurahs.count > 10 {
            cached.recentSurahs = Array(cached.recentSurahs.prefix(10))
        }
        persist()
    }

    public func setDailyGoal(_ minutes: Int) async {
        cached.dailyGoalMinutes = max(5, min(minutes, 180))
        persist()
    }

    public func clear() async {
        cached = ActivityLog(dailyGoalMinutes: cached.dailyGoalMinutes)
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(cached) {
            defaults.set(data, forKey: key)
        }
    }
}

public actor InMemoryActivityStore: ActivityStore {
    private var cached: ActivityLog

    public init(initial: ActivityLog = .empty) {
        self.cached = initial
    }

    public func log() async -> ActivityLog { cached }

    public func record(_ event: ActivityEvent) async {
        let dayKey = ActivityLog.dayKey(for: event.date)
        var entry = cached.days[dayKey] ?? DailyActivity(dayKey: dayKey)
        entry.minutes += event.minutes
        entry.ayatRead += event.ayatCount
        if event.isPractice { entry.practiceSessions += 1 }
        cached.days[dayKey] = entry
    }

    public func setDailyGoal(_ minutes: Int) async {
        cached.dailyGoalMinutes = max(5, min(minutes, 180))
    }

    public func clear() async {
        cached = ActivityLog(dailyGoalMinutes: cached.dailyGoalMinutes)
    }
}
