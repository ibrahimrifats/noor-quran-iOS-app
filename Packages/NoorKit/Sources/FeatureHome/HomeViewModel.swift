import NoorData
import NoorModel
import Observation

/// Gets its port through the initializer, so tests and previews pass a fake catalog.
@MainActor
@Observable
public final class HomeViewModel {
    public private(set) var surahs: [Surah] = []
    private let catalog: any SurahCatalog

    public init(catalog: any SurahCatalog) {
        self.catalog = catalog
    }

    public func load() async {
        surahs = await catalog.list()
    }
}
