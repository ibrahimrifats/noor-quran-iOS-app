import Foundation
import NoorModel

/// Stores `ReaderSettings` as JSON in one `UserDefaults` key.
public actor UserDefaultsSettingsStore: SettingsStore {
    private let defaults: UserDefaults
    private let key: String
    private var cached: ReaderSettings
    private var continuations: [UUID: AsyncStream<ReaderSettings>.Continuation] = [:]

    public init(suiteName: String? = nil, key: String = "noor.reader.settings.v1") {
        let resolvedDefaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.defaults = resolvedDefaults
        self.key = key
        self.cached = Self.load(from: resolvedDefaults, key: key)
    }

    public func current() async -> ReaderSettings {
        cached
    }

    public func update(_ change: @Sendable (inout ReaderSettings) -> Void) async {
        var next = cached
        change(&next)
        next.arabicFontSize = next.arabicFontSize.map(ReaderSettings.clampArabic)
        next.translationFontSize = next.translationFontSize.map(ReaderSettings.clampTranslation)
        cached = next
        if let data = try? JSONEncoder().encode(next) {
            defaults.set(data, forKey: key)
        }
        for continuation in continuations.values {
            continuation.yield(next)
        }
    }

    public nonisolated func changes() -> AsyncStream<ReaderSettings> {
        let id = UUID()
        return AsyncStream { continuation in
            Task { await self.register(id: id, continuation: continuation) }
            continuation.onTermination = { @Sendable _ in
                Task { await self.unregister(id: id) }
            }
        }
    }

    private func register(id: UUID, continuation: AsyncStream<ReaderSettings>.Continuation) {
        continuations[id] = continuation
        continuation.yield(cached)
    }

    private func unregister(id: UUID) {
        continuations.removeValue(forKey: id)
    }

    private static func load(from defaults: UserDefaults, key: String) -> ReaderSettings {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(ReaderSettings.self, from: data) else {
            return .default
        }
        return decoded
    }
}

/// In-memory `SettingsStore` for unit tests and SwiftUI previews.
public actor InMemorySettingsStore: SettingsStore {
    private var state: ReaderSettings
    private var continuations: [UUID: AsyncStream<ReaderSettings>.Continuation] = [:]

    public init(initial: ReaderSettings = .default) {
        self.state = initial
    }

    public func current() async -> ReaderSettings { state }

    public func update(_ change: @Sendable (inout ReaderSettings) -> Void) async {
        var next = state
        change(&next)
        next.arabicFontSize = next.arabicFontSize.map(ReaderSettings.clampArabic)
        next.translationFontSize = next.translationFontSize.map(ReaderSettings.clampTranslation)
        state = next
        for continuation in continuations.values {
            continuation.yield(next)
        }
    }

    public nonisolated func changes() -> AsyncStream<ReaderSettings> {
        let id = UUID()
        return AsyncStream { continuation in
            Task { await self.register(id: id, continuation: continuation) }
            continuation.onTermination = { @Sendable _ in
                Task { await self.unregister(id: id) }
            }
        }
    }

    private func register(id: UUID, continuation: AsyncStream<ReaderSettings>.Continuation) {
        continuations[id] = continuation
        continuation.yield(state)
    }

    private func unregister(id: UUID) {
        continuations.removeValue(forKey: id)
    }
}
