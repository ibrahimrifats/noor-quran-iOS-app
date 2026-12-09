import Foundation
import NoorData
import NoorModel
import Observation

public enum SurahFilter: String, CaseIterable, Sendable {
    case all
    case meccan
    case medinan
}

/// Gets its port through the initializer, so tests and previews pass a fake catalog.
@MainActor
@Observable
public final class HomeViewModel {
    public private(set) var surahs: [Surah] = []
    public var searchQuery: String = ""
    public var filter: SurahFilter = .all

    private let catalog: any SurahCatalog

    public init(catalog: any SurahCatalog) {
        self.catalog = catalog
    }

    public func load() async {
        surahs = await catalog.list()
    }

    public var filteredSurahs: [Surah] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return surahs.filter { surah in
            switch filter {
            case .all: break
            case .meccan:
                if surah.revelationPlace != .meccan { return false }
            case .medinan:
                if surah.revelationPlace != .medinan { return false }
            }
            guard !query.isEmpty else { return true }
            if let num = Int(query), surah.number == num { return true }
            return surah.nameTransliterated.localizedCaseInsensitiveContains(query)
                || surah.nameTranslated.localizedCaseInsensitiveContains(query)
                || surah.nameArabic.contains(query)
        }
    }
}
