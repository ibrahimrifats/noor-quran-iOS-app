import Foundation
import NoorModel

/// On-device Ramadan reading plan store (Task 021).
public protocol RamadanPlanStore: Sendable {
    func plan() async -> RamadanPlan?
    func save(_ plan: RamadanPlan) async throws
    func record(_ event: ReadingEvent) async throws
}

public actor UserDefaultsRamadanPlanStore: RamadanPlanStore {
    private let defaults: UserDefaults
    private let key: String
    private var cached: RamadanPlan?

    public init(suiteName: String? = nil, key: String = "noor.ramadan.plan.v1") {
        let resolved = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.defaults = resolved
        self.key = key
        if let data = resolved.data(forKey: key),
           let decoded = try? JSONDecoder().decode(RamadanPlan.self, from: data) {
            self.cached = decoded
        } else {
            self.cached = nil
        }
    }

    public func plan() async -> RamadanPlan? { cached }

    public func save(_ plan: RamadanPlan) async throws {
        cached = plan
        let data = try JSONEncoder().encode(plan)
        defaults.set(data, forKey: key)
    }

    public func record(_ event: ReadingEvent) async throws {
        guard var current = cached else { return }
        current.pagesCompleted = min(current.totalPagesTarget, current.pagesCompleted + event.pagesRead)
        try await save(current)
    }
}

public actor InMemoryRamadanPlanStore: RamadanPlanStore {
    private var cached: RamadanPlan?

    public init(initial: RamadanPlan? = nil) {
        self.cached = initial
    }

    public func plan() async -> RamadanPlan? { cached }

    public func save(_ plan: RamadanPlan) async throws {
        cached = plan
    }

    public func record(_ event: ReadingEvent) async throws {
        guard var current = cached else { return }
        current.pagesCompleted = min(current.totalPagesTarget, current.pagesCompleted + event.pagesRead)
        cached = current
    }
}
