import NoorModel

/// The 114 surahs. Views depend on this protocol, never on where the list
/// comes from. Same contract as the web's SurahCatalog
/// (apps/web/src/data/ports/quran-ports.ts).
public protocol SurahCatalog: Sendable {
    func list() async -> [Surah]
    /// nil when the number is outside 1...114.
    func find(number: Int) async -> Surah?
}
