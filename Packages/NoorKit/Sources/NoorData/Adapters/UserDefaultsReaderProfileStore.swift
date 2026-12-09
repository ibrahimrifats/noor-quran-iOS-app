import Foundation
import NoorModel

/// Stores `ReaderProfile` as JSON in one `UserDefaults` key, on the device only.
public actor UserDefaultsReaderProfileStore: ReaderProfileStore {
    private let defaults: UserDefaults
    private let key: String
    private var cached: ReaderProfile

    public init(suiteName: String? = nil, key: String = "noor.reader.profile.v1") {
        let resolved = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.defaults = resolved
        self.key = key
        if let data = resolved.data(forKey: key),
           let decoded = try? JSONDecoder().decode(ReaderProfile.self, from: data) {
            self.cached = decoded
        } else {
            self.cached = .empty
        }
    }

    public func current() async -> ReaderProfile { cached }

    public func save(_ profile: ReaderProfile) async {
        cached = profile
        if let data = try? JSONEncoder().encode(profile) {
            defaults.set(data, forKey: key)
        }
    }
}

/// In-memory profile store for tests and previews.
public actor InMemoryReaderProfileStore: ReaderProfileStore {
    private var state: ReaderProfile

    public init(initial: ReaderProfile = .empty) {
        self.state = initial
    }

    public func current() async -> ReaderProfile { state }

    public func save(_ profile: ReaderProfile) async {
        state = profile
    }
}
