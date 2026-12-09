import Foundation
import NoorData
import NoorModel
import Observation

public struct TranslationGroup: Identifiable, Hashable, Sendable {
    public let languageCode: String
    public let languageName: String
    public let translations: [TranslationInfo]

    public var id: String { languageCode }
}

@Observable
@MainActor
public final class TranslationPickerModel {
    public var query: String = ""
    public private(set) var allTranslations: [TranslationInfo] = []
    public private(set) var selectedId: String?
    public private(set) var isLoading = false

    private let catalog: any TranslationCatalog
    private let settings: any SettingsStore
    private let languageCode: String
    private let displayLocale: Locale

    public init(
        catalog: any TranslationCatalog,
        settings: any SettingsStore,
        languageCode: String,
        displayLocale: Locale = .current
    ) {
        self.catalog = catalog
        self.settings = settings
        self.languageCode = languageCode
        self.displayLocale = displayLocale
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        let current = await settings.current()
        selectedId = current.translationId(for: languageCode)
        allTranslations = (try? await catalog.list()) ?? []
        if selectedId == nil {
            selectedId = (try? await catalog.defaultFor(languageCode: languageCode))?.id
        }
    }

    public var groups: [TranslationGroup] {
        Self.groupAndFilter(allTranslations, query: query, displayLocale: displayLocale)
    }

    public func select(_ translation: TranslationInfo) async {
        selectedId = translation.id
        let lang = languageCode
        let id = translation.id
        await settings.update { s in
            s.translationByLanguage[lang] = id
        }
    }

    public static func displayName(for translation: TranslationInfo) -> String {
        let parts = translation.id.split(separator: "_")
        if parts.count > 1 {
            return parts.dropFirst().map { $0.capitalized }.joined(separator: " ")
        }
        return translation.id.capitalized
    }

    public static func groupAndFilter(
        _ translations: [TranslationInfo],
        query: String,
        displayLocale: Locale = .current
    ) -> [TranslationGroup] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = translations.filter { info in
            guard !trimmed.isEmpty else { return true }
            let langName = displayLocale.localizedString(forLanguageCode: info.languageCode) ?? info.languageCode
            let name = displayName(for: info)
            return langName.localizedCaseInsensitiveContains(trimmed)
                || name.localizedCaseInsensitiveContains(trimmed)
                || info.id.localizedCaseInsensitiveContains(trimmed)
                || info.languageCode.localizedCaseInsensitiveContains(trimmed)
        }

        let grouped = Dictionary(grouping: filtered, by: \.languageCode)
        return grouped.map { code, items in
            let langName = displayLocale.localizedString(forLanguageCode: code)?.capitalized ?? code.uppercased()
            return TranslationGroup(languageCode: code, languageName: langName, translations: items)
        }.sorted { lhs, rhs in
            lhs.languageName.localizedCaseInsensitiveCompare(rhs.languageName) == .orderedAscending
        }
    }
}
