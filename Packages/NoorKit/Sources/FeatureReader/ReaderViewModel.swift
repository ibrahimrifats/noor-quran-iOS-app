import Foundation
import NoorData
import NoorI18n
import NoorModel
import Observation

public enum ReaderState: Equatable, Sendable {
    case loading
    case ready(surah: Surah, text: SurahText, credit: String)
    case unavailable
}

@Observable
@MainActor
public final class ReaderViewModel {
    public private(set) var state: ReaderState = .loading
    public private(set) var settings: ReaderSettings = .default
    public private(set) var indopakByAyah: [Int: [String]] = [:]
    public private(set) var wordsByAyah: [Int: AyahWords] = [:]
    public private(set) var availableGlossLanguages: [String] = []
    public private(set) var currentTranslation: TranslationInfo?

    public let surahNumber: Int
    public let languageCode: String

    private let catalog: any SurahCatalog
    private let reader: any ScriptureReader
    private let translations: any TranslationCatalog
    private let settingsStore: any SettingsStore
    private let wordByWord: (any WordByWordReader)?
    private var settingsTask: Task<Void, Never>?

    public init(
        surah: Int,
        catalog: any SurahCatalog,
        reader: any ScriptureReader,
        translations: any TranslationCatalog,
        languageCode: String,
        settings: any SettingsStore = InMemorySettingsStore(),
        wordByWord: (any WordByWordReader)? = nil
    ) {
        self.surahNumber = surah
        self.catalog = catalog
        self.reader = reader
        self.translations = translations
        self.languageCode = languageCode
        self.settingsStore = settings
        self.wordByWord = wordByWord
    }

    public var effectiveScript: ArabicScript {
        settings.arabicScript ?? LocaleDefaults.arabicScript(for: languageCode)
    }

    public var translationCatalog: any TranslationCatalog { translations }
    public var store: any SettingsStore { settingsStore }

    public func load() async {
        settings = await settingsStore.current()
        startObservingSettingsIfNeeded()
        await reloadContent()
    }

    public func reloadContent() async {
        state = .loading
        guard let surah = await catalog.find(number: surahNumber) else {
            state = .unavailable
            return
        }

        do {
            let translationInfo = try await resolveTranslation()
            guard let text = try await reader.read(surah: surahNumber, translationId: translationInfo.id) else {
                state = .unavailable
                return
            }
            let creditInfo = try await creditFor(translationId: text.translationId, fallback: translationInfo)
            currentTranslation = creditInfo
            state = .ready(surah: surah, text: text, credit: creditInfo.sourceURL)

            await loadOptionalEnhancements(surah: surah, text: text)
        } catch {
            state = .unavailable
        }
    }

    public func updateSettings(_ change: @escaping @Sendable (inout ReaderSettings) -> Void) async {
        await settingsStore.update(change)
    }

    public func arabicDisplayText(for ayah: AyahText) -> String {
        if effectiveScript == .indopak, let words = indopakByAyah[ayah.number], !words.isEmpty {
            return words.joined(separator: " ")
        }
        return ayah.arabic
    }

    public func arabicWords(for ayah: AyahText) -> [String] {
        if effectiveScript == .indopak, let words = indopakByAyah[ayah.number], !words.isEmpty {
            return words
        }
        return ayah.arabic.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    private func startObservingSettingsIfNeeded() {
        guard settingsTask == nil else { return }
        settingsTask = Task { [weak self] in
            guard let self else { return }
            for await updated in self.settingsStore.changes() {
                if Task.isCancelled { break }
                let previous = self.settings
                self.settings = updated
                let translationChanged = previous.translationId(for: self.languageCode) != updated.translationId(for: self.languageCode)
                let scriptChanged = previous.arabicScript != updated.arabicScript
                let wordsChanged = previous.showWordByWord != updated.showWordByWord
                    || previous.showTransliteration != updated.showTransliteration
                    || previous.wordByWordLanguage(for: self.languageCode) != updated.wordByWordLanguage(for: self.languageCode)

                if translationChanged {
                    await self.reloadContent()
                } else if (scriptChanged || wordsChanged), case let .ready(surah, text, _) = self.state {
                    await self.loadOptionalEnhancements(surah: surah, text: text)
                }
            }
        }
    }

    private func resolveTranslation() async throws -> TranslationInfo {
        if let chosenId = settings.translationId(for: languageCode),
           let all = try? await translations.list(),
           let match = all.first(where: { $0.id == chosenId }) {
            return match
        }
        return try await translations.defaultFor(languageCode: languageCode)
    }

    private func creditFor(translationId: String, fallback: TranslationInfo) async throws -> TranslationInfo {
        if translationId == fallback.id { return fallback }
        if let all = try? await translations.list(),
           let match = all.first(where: { $0.id == translationId }) {
            return match
        }
        return fallback
    }

    private func loadOptionalEnhancements(surah: Surah, text: SurahText) async {
        if effectiveScript == .indopak && indopakByAyah.isEmpty {
            if let rows = try? await reader.indopakWords(surah: surah.number) {
                var map: [Int: [String]] = [:]
                for (index, words) in rows.enumerated() where index < text.ayat.count {
                    map[text.ayat[index].number] = words
                }
                indopakByAyah = map
            }
        }

        if let wordByWord, (settings.showWordByWord || settings.showTransliteration) {
            if availableGlossLanguages.isEmpty {
                availableGlossLanguages = (try? await wordByWord.glossLanguages()) ?? []
            }
            let resolvedGloss = GlossLanguageResolver.resolve(
                chosen: settings.wordByWordLanguage(for: languageCode),
                locale: languageCode,
                available: availableGlossLanguages
            )
            if let rows = try? await wordByWord.words(surah: surah.number, glossLanguage: resolvedGloss) {
                wordsByAyah = Dictionary(uniqueKeysWithValues: rows.map { ($0.ayah, $0) })
            }
        }
    }
}
