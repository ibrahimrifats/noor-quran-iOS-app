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
    private var uthmaniWordsByAyah: [Int: [String]] = [:]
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
    /// Usage events; also handed to the screen's `PracticeController`.
    public let analytics: any AnalyticsTracker
    @ObservationIgnored private var sessionStart: ContinuousClock.Instant?

    public init(
        surah: Int,
        catalog: any SurahCatalog,
        reader: any ScriptureReader,
        translations: any TranslationCatalog,
        languageCode: String,
        settings: any SettingsStore = InMemorySettingsStore(),
        wordByWord: (any WordByWordReader)? = nil,
        analytics: any AnalyticsTracker = NoAnalyticsTracker()
    ) {
        self.surahNumber = surah
        self.catalog = catalog
        self.reader = reader
        self.translations = translations
        self.languageCode = languageCode
        self.settingsStore = settings
        self.wordByWord = wordByWord
        self.analytics = analytics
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
            analytics.log(.contentLoadFailed(kind: .surah))
            return
        }

        do {
            let translationInfo = try await resolveTranslation()
            guard let text = try await reader.read(surah: surahNumber, translationId: translationInfo.id) else {
                state = .unavailable
                analytics.log(.contentLoadFailed(kind: .surah))
                return
            }
            let creditInfo = try await creditFor(translationId: text.translationId, fallback: translationInfo)
            currentTranslation = creditInfo
            state = .ready(surah: surah, text: text, credit: creditInfo.sourceURL)

            await loadOptionalEnhancements(surah: surah, text: text)
        } catch {
            state = .unavailable
            analytics.log(.contentLoadFailed(kind: .surah))
        }
    }

    /// Saves a change and reports what it changed. Reported here, where the
    /// reader made the change, so other screens watching settings never log it twice.
    public func updateSettings(_ change: @escaping @Sendable (inout ReaderSettings) -> Void) async {
        let before = await settingsStore.current()
        await settingsStore.update(change)
        let after = await settingsStore.current()
        logChanges(from: before, to: after)
    }

    // MARK: Usage events (screen intents)

    public func readingStarted() {
        sessionStart = .now
    }

    /// Ends the visit started by `readingStarted()`; a second call does nothing.
    public func readingEnded(mode: ReaderMode) {
        guard let start = sessionStart else { return }
        sessionStart = nil
        let seconds = Int((ContinuousClock.now - start).components.seconds)
        analytics.log(.readSessionEnd(surah: surahNumber, mode: mode, durationSeconds: seconds))
    }

    public func modeChanged(from old: ReaderMode, to new: ReaderMode) {
        guard old != new else { return }
        analytics.log(.readerModeChange(surah: surahNumber, from: old, to: new))
    }

    public func tafseerOpened() { analytics.log(.tafseerOpen(surah: surahNumber)) }
    public func checksDetailsOpened() { analytics.log(.checksDetailsOpen(surah: surahNumber)) }
    public func memorizePeeked() { analytics.log(.memorizePeek(surah: surahNumber)) }
    public func memorizeRevealedAll() { analytics.log(.memorizeRevealAll(surah: surahNumber)) }

    private func logChanges(from before: ReaderSettings, to after: ReaderSettings) {
        if let id = after.translationId(for: languageCode), id != before.translationId(for: languageCode) {
            analytics.log(.translationChange(translationID: id))
        }
        if before.arabicScript != after.arabicScript, let script = after.arabicScript {
            analytics.log(.readerSettingChange(setting: .script, value: script.rawValue))
        }
        if before.showWordByWord != after.showWordByWord {
            analytics.log(.readerSettingChange(setting: .wordByWord, value: Self.onOff(after.showWordByWord)))
        }
        if before.showTransliteration != after.showTransliteration {
            analytics.log(.readerSettingChange(setting: .transliteration, value: Self.onOff(after.showTransliteration)))
        }
        if before.showTranslation != after.showTranslation {
            analytics.log(.readerSettingChange(setting: .showTranslation, value: Self.onOff(after.showTranslation)))
        }
    }

    private static func onOff(_ on: Bool) -> String { on ? "on" : "off" }

    public func arabicDisplayText(for ayah: AyahText) -> String {
        if effectiveScript == .indopak, let words = indopakByAyah[ayah.number], !words.isEmpty {
            return words.joined(separator: " ")
        }
        return ayah.arabic
    }

    /// Words for the word-by-word grid. Split once per surah (off the main
    /// thread) rather than on every row render: splitting walks Arabic text
    /// grapheme by grapheme and allocates one string per word.
    public func arabicWords(for ayah: AyahText) -> [String] {
        if effectiveScript == .indopak, let words = indopakByAyah[ayah.number], !words.isEmpty {
            return words
        }
        return uthmaniWordsByAyah[ayah.number] ?? Self.split(ayah.arabic)
    }

    private nonisolated static func split(_ arabic: String) -> [String] {
        arabic.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    private nonisolated static func splitWords(_ ayat: [AyahText]) async -> [Int: [String]] {
        Dictionary(uniqueKeysWithValues: ayat.map { ($0.number, split($0.arabic)) })
    }

    private func startObservingSettingsIfNeeded() {
        guard settingsTask == nil else { return }
        // `self` stays weak across the loop: the settings stream never ends, so a
        // strong `self` here would keep every reader (and its surah text) alive
        // for the whole session. A released model ends the loop at the next
        // change, which also unregisters the stream.
        settingsTask = Task { [weak self, settingsStore] in
            for await updated in settingsStore.changes() {
                guard let self, !Task.isCancelled else { return }
                await self.apply(updated)
            }
        }
    }

    private func apply(_ updated: ReaderSettings) async {
        let previous = settings
        settings = updated
        let translationChanged = previous.translationId(for: languageCode) != updated.translationId(for: languageCode)
        let scriptChanged = previous.arabicScript != updated.arabicScript
        let wordsChanged = previous.showWordByWord != updated.showWordByWord
            || previous.showTransliteration != updated.showTransliteration
            || previous.wordByWordLanguage(for: languageCode) != updated.wordByWordLanguage(for: languageCode)

        if translationChanged {
            await reloadContent()
        } else if (scriptChanged || wordsChanged), case let .ready(surah, text, _) = state {
            await loadOptionalEnhancements(surah: surah, text: text)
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

        if settings.showWordByWord, uthmaniWordsByAyah.isEmpty {
            uthmaniWordsByAyah = await Self.splitWords(text.ayat)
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
