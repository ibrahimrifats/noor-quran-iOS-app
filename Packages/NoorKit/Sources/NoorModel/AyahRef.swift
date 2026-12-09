/// One ayah's address, e.g. 2:255. Invalid numbers give nil at creation,
/// not a broken URL deep inside the audio player.
public struct AyahRef: Hashable, Sendable, Codable, CustomStringConvertible {
    public let surah: Int
    public let ayah: Int

    /// Al-Baqarah, the longest surah.
    public static let maxAyah = 286

    public init?(surah: Int, ayah: Int) {
        guard Surah.numbers.contains(surah), (1...Self.maxAyah).contains(ayah) else { return nil }
        self.surah = surah
        self.ayah = ayah
    }

    public var description: String { "\(surah):\(ayah)" }
}
