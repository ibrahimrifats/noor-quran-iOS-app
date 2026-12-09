/// Verified tafseer entry for an ayah (or range of ayat), rendered strictly as plain text.
public struct Tafseer: Hashable, Sendable {
    public let languageCode: String
    public let sourceName: String
    public let sourceDescription: String?
    public let paragraphs: [String]
    public let ayahFrom: Int
    public let ayahTo: Int

    public init(
        languageCode: String,
        sourceName: String,
        sourceDescription: String? = nil,
        paragraphs: [String],
        ayahFrom: Int,
        ayahTo: Int
    ) {
        self.languageCode = languageCode
        self.sourceName = sourceName
        self.sourceDescription = sourceDescription
        self.paragraphs = paragraphs
        self.ayahFrom = ayahFrom
        self.ayahTo = ayahTo
    }
}
