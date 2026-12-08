/// The server's settings for this app (quran/app-config.json in the web repo,
/// docs/api/mobile-contract.md §1). Lets the server move audio sources, ask
/// for an update or switch a feature off without an app release.
public struct AppConfig: Equatable, Sendable {
    public let contractVersion: Int
    /// Static data hosts, tried in order. Already resolved: no "{supabaseStorage}" token left.
    public let dataBaseURLs: [String]
    public let apiBaseURL: String
    public let audio: AudioConfig
    /// Below this version the app asks for an update (reading keeps working).
    public let minAppVersion: String
    private let features: [String: Bool]

    public init(
        contractVersion: Int, dataBaseURLs: [String], apiBaseURL: String,
        audio: AudioConfig, minAppVersion: String, features: [String: Bool]
    ) {
        self.contractVersion = contractVersion
        self.dataBaseURLs = dataBaseURLs
        self.apiBaseURL = apiBaseURL
        self.audio = audio
        self.minAppVersion = minAppVersion
        self.features = features
    }

    /// A feature the server doesn't mention is on, so an older config never hides a newer feature.
    public func isEnabled(_ feature: Feature) -> Bool {
        features[feature.rawValue] ?? true
    }
}

public struct AudioConfig: Equatable, Sendable {
    public let reciter: String
    /// Per-ayah MP3 folders in failover order: EveryAyah first, then our backup copy.
    public let sources: [String]
    public let startTimeoutMs: Int

    public init(reciter: String, sources: [String], startTimeoutMs: Int) {
        self.reciter = reciter
        self.sources = sources
        self.startTimeoutMs = startTimeoutMs
    }
}

/// Remote switches; the raw value is the name in app-config.json "features".
public enum Feature: String, Sendable, CaseIterable {
    case tafseer
    case wordByWord
    case offlineDownloads
    case recitationPractice
    case signIn
    case ramadanPlanner
    case feedback
    case verseCards
}
