import Foundation
import NoorModel

/// The surah list from the copy of quran/surahs.json shipped in the app
/// (Sources/NoorData/Resources/surahs.json, refreshed by `make contract`).
/// The list never changes, so there is no network call at all.
public struct BundledSurahCatalog: SurahCatalog {
    private let surahs: [Surah]

    public init() {
        self.init(json: BundledResource.data(named: "surahs"))
    }

    init(json: Data) {
        let index = try? JSONDecoder().decode(SurahIndexDTO.self, from: json)
        surahs = index?.surahs.map { $0.toModel() } ?? []
    }

    public func list() async -> [Surah] { surahs }

    public func find(number: Int) async -> Surah? { surahs.first { $0.number == number } }
}

enum BundledResource {
    static func data(named name: String) -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            preconditionFailure("Missing bundled resource \(name).json in NoorData")
        }
        return data
    }
}
