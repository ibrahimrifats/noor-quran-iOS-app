/// The three reading/practice modes shared across Home, Learn, and Reader.
public enum ReaderMode: String, CaseIterable, Hashable, Sendable, Codable {
    case read
    case ai
    case memorize
}

/// Route payload for opening a surah in a chosen mode.
public struct ReaderDestination: Hashable, Sendable {
    public let surahNumber: Int
    public let mode: ReaderMode

    public init(surahNumber: Int, mode: ReaderMode = .read) {
        self.surahNumber = surahNumber
        self.mode = mode
    }
}
