import Foundation

/// Composition root: the only place that decides which adapter backs each port.
/// A new data feature is a new protocol, a new adapter and one line here.
enum Services {
    static let surahs: any SurahCatalog = BundledSurahCatalog()
}
