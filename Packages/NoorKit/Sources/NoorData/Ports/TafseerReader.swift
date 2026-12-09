import NoorModel

/// Loads verified tafseer for one ayah (Task 008).
public protocol TafseerReader: Sendable {
    /// nil when this ayah has no tafseer in `languageCode` yet.
    func forAyah(surah: Surah, ayah: Int, languageCode: String) async throws -> Tafseer?
}
