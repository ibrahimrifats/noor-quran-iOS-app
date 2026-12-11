import Foundation
import NoorAuth
import NoorData
import NoorI18n
import NoorModel
import Observation

/// The ports onboarding reads and writes, wired in `AppContainer`.
public struct OnboardingDependencies: Sendable {
    public let settings: any SettingsStore
    public let auth: any AuthSession
    public let activity: any ActivityStore
    public let profiles: any ReaderProfileStore
    public let reminders: any ReminderScheduler
    public let translations: any TranslationCatalog
    public let scripture: any ScriptureReader
    public let wordByWord: any WordByWordReader
    public let analytics: any AnalyticsTracker

    public init(
        settings: any SettingsStore,
        auth: any AuthSession,
        activity: any ActivityStore,
        profiles: any ReaderProfileStore,
        reminders: any ReminderScheduler,
        translations: any TranslationCatalog,
        scripture: any ScriptureReader,
        wordByWord: any WordByWordReader,
        analytics: any AnalyticsTracker = NoAnalyticsTracker()
    ) {
        self.settings = settings
        self.auth = auth
        self.activity = activity
        self.profiles = profiles
        self.reminders = reminders
        self.translations = translations
        self.scripture = scripture
        self.wordByWord = wordByWord
        self.analytics = analytics
    }
}

public struct LanguageOption: Identifiable, Hashable, Sendable {
    public let code: String
    /// The language's name in itself ("العربية", "Türkçe"), as the design asks.
    public let nativeName: String
    /// The name in the current UI language, shown under the native one.
    public let localizedName: String

    public var id: String { code }
}

public struct CountryOption: Identifiable, Hashable, Sendable {
    public let code: String
    public let name: String

    public var id: String { code }
}

/// One word of the 1:1 preview on the reading-view step.
public struct PreviewWord: Identifiable, Hashable, Sendable {
    public let id: Int
    public let arabic: String
    public let gloss: String?
    public let transliteration: String?
}

@Observable
@MainActor
public final class OnboardingViewModel {
    public private(set) var step: OnboardingStep = .welcome
    /// Direction of the last move, for the slide transition.
    public private(set) var movedForward = true
    public var answers: OnboardingAnswers
    public var countryQuery = ""
    public private(set) var translations: [TranslationInfo] = []
    public private(set) var previewWords: [PreviewWord] = []
    public private(set) var previewTranslation = ""
    public private(set) var isSigningIn = false
    public private(set) var signInError: String?
    public private(set) var isFinishing = false
    /// Bumped to rebuild every screen after the UI language changes.
    public private(set) var languageRevision = 0

    public let detectedCountry: String?
    private var history: [OnboardingStep] = []
    private var context = OnboardingFlow.Context(canAskNotifications: true, isSignedIn: false)
    @ObservationIgnored private var countriesByLanguage: [String: [CountryOption]] = [:]
    @ObservationIgnored private var previewTask: Task<Void, Never>?
    private let deps: OnboardingDependencies
    private let onComplete: @MainActor (OnboardingExit) -> Void

    public init(dependencies: OnboardingDependencies, onComplete: @escaping @MainActor (OnboardingExit) -> Void) {
        self.deps = dependencies
        self.onComplete = onComplete
        let language = L10n.activeLanguageCode()
        let region = Locale.current.region?.identifier.uppercased()
        self.detectedCountry = region.flatMap { $0.count == 2 ? $0 : nil }
        self.answers = OnboardingAnswers(
            language: language,
            country: detectedCountry ?? "",
            script: LocaleDefaults.arabicScript(for: language)
        )
    }

    /// Reads what the screens need up front: sign-in and notification state, and the translations.
    public func start() async {
        context.isSignedIn = await deps.auth.user != nil
        context.canAskNotifications = await deps.reminders.authorization() == .notDetermined
        logStepView()
        await loadTranslations()
    }

    // MARK: Navigation

    public var canGoBack: Bool { !history.isEmpty && step != .done }

    public func goNext() {
        guard let next = OnboardingFlow.next(after: step, answers: answers, context: context) else { return }
        history.append(step)
        movedForward = true
        step = next
        logStepView()
        if next == .style { refreshPreview() }
    }

    /// One event per screen reached going forward: the drop-off funnel.
    private func logStepView() {
        deps.analytics.log(.onboardingStepView(step: String(describing: step), index: step.rawValue))
    }

    public func goBack() {
        guard let previous = history.popLast() else { return }
        movedForward = false
        step = previous
    }

    // MARK: Language and country

    public var languages: [LanguageOption] {
        let display = Locale(identifier: answers.language)
        return L10n.supportedLanguageCodes.map { code in
            let native = Locale(identifier: code).localizedString(forLanguageCode: code) ?? code
            let localized = display.localizedString(forLanguageCode: code) ?? native
            return LanguageOption(code: code, nativeName: native.capitalized(with: Locale(identifier: code)), localizedName: localized)
        }
    }

    /// Writes the UI language at once (and only it), so the rest of
    /// onboarding, and right-to-left layout, follow the choice.
    public func selectLanguage(_ code: String) async {
        guard code != answers.language else { return }
        answers.language = code
        answers.script = LocaleDefaults.arabicScript(for: code)
        answers.translationId = nil
        L10n.setLanguage(code)
        languageRevision += 1
        await deps.settings.update { $0.appLanguageCode = code }
        await loadTranslations()
    }

    /// Countries named in the UI language, sorted for it. Built once per language.
    public var countries: [CountryOption] {
        let all = countryList(for: answers.language)
        let query = countryQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return all }
        return all.filter { $0.name.localizedCaseInsensitiveContains(query) || $0.code.localizedCaseInsensitiveContains(query) }
    }

    public func countryName(_ code: String) -> String {
        Locale(identifier: answers.language).localizedString(forRegionCode: code) ?? code
    }

    private func countryList(for language: String) -> [CountryOption] {
        if let cached = countriesByLanguage[language] { return cached }
        let locale = Locale(identifier: language)
        let list = Locale.Region.isoRegions
            .filter { $0.subRegions.isEmpty && $0.identifier.count == 2 && $0.identifier.allSatisfy(\.isLetter) }
            .compactMap { region -> CountryOption? in
                let code = region.identifier.uppercased()
                guard let name = locale.localizedString(forRegionCode: code) else { return nil }
                return CountryOption(code: code, name: name)
            }
            .sorted { $0.name.compare($1.name, locale: locale) == .orderedAscending }
        countriesByLanguage[language] = list
        return list
    }

    // MARK: About, goals, level

    public func toggleGoal(_ goal: ReadingGoal) {
        if answers.goals.contains(goal) {
            answers.goals.remove(goal)
        } else {
            answers.goals.insert(goal)
        }
    }

    public func selectLevel(_ level: ArabicLevel) {
        answers.level = level
        guard !answers.styleTouched else { return }
        let help = OnboardingFlow.wantsReadingHelp(level)
        answers.showWordByWord = help
        answers.showTransliteration = help
    }

    // MARK: Reading view

    public func setScript(_ script: ArabicScript) {
        answers.script = script
        refreshPreview()
    }

    public func setTranslation(_ id: String) {
        answers.translationId = id
        refreshPreview()
    }

    public func setWordByWord(_ on: Bool) {
        answers.showWordByWord = on
        answers.styleTouched = true
    }

    public func setTransliteration(_ on: Bool) {
        answers.showTransliteration = on
        answers.styleTouched = true
    }

    public var translationLabel: String {
        guard let id = answers.translationId else { return "" }
        let language = translations.first { $0.id == id }?.languageCode ?? answers.language
        let languageName = Locale(identifier: answers.language).localizedString(forLanguageCode: language) ?? language
        return "\(languageName.capitalized(with: Locale(identifier: answers.language))) · \(OnboardingFlow.translationName(id))"
    }

    private func loadTranslations() async {
        translations = (try? await deps.translations.list()) ?? []
        if answers.translationId == nil {
            answers.translationId = (try? await deps.translations.defaultFor(languageCode: answers.language))?.id
        }
        if step == .style { refreshPreview() }
    }

    /// Loads Al-Fatihah 1:1 through the ports (bundled, so it works offline).
    private func refreshPreview() {
        previewTask?.cancel()
        let deps = deps
        let script = answers.script
        let translationId = answers.translationId ?? "english_saheeh"
        let language = answers.language
        previewTask = Task { [weak self] in
            let text = try? await deps.scripture.read(surah: 1, translationId: translationId)
            let indopak = script == .indopak ? (try? await deps.scripture.indopakWords(surah: 1))?.first : nil
            let glossLanguages = (try? await deps.wordByWord.glossLanguages()) ?? []
            let gloss = GlossLanguageResolver.resolve(chosen: nil, locale: language, available: glossLanguages)
            let words = (try? await deps.wordByWord.words(surah: 1, glossLanguage: gloss))?.first
            guard !Task.isCancelled, let self else { return }
            let arabic = indopak ?? OnboardingFlow.previewWords(text?.ayat.first?.arabic ?? "")
            self.previewWords = arabic.enumerated().map { index, word in
                PreviewWord(
                    id: index,
                    arabic: word,
                    gloss: words?.glosses[safe: index] ?? nil,
                    transliteration: words?.transliterations[safe: index] ?? nil
                )
            }
            self.previewTranslation = text?.ayat.first?.translation ?? ""
        }
    }

    // MARK: Daily goal and reminders

    public var reminderTime: Date {
        get {
            Calendar.current.date(
                from: DateComponents(hour: answers.reminders.hour, minute: answers.reminders.minute)
            ) ?? Date()
        }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            answers.reminders.hour = parts.hour ?? ReminderPlan.defaultHour
            answers.reminders.minute = parts.minute ?? ReminderPlan.defaultMinute
        }
    }

    public var reminderTimeText: String {
        reminderTime.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(Locale(identifier: answers.language)))
    }

    /// Shows the system prompt (the reader asked for reminders on the step before).
    public func allowNotifications() async {
        let result = await deps.reminders.requestAuthorization()
        deps.analytics.log(.notificationPermission(allowed: result == .allowed, source: .onboarding))
        context.canAskNotifications = false
        if result != .allowed {
            answers.reminders.dailyReminderOn = false
            answers.reminders.verseOfDayOn = false
        }
        goNext()
    }

    /// "Not now": no prompt, and no reminders, so nothing is promised that can't be shown.
    public func skipNotifications() {
        answers.reminders.dailyReminderOn = false
        answers.reminders.verseOfDayOn = false
        goNext()
    }

    // MARK: Sync

    public func signInWithApple() async {
        await signIn(.apple) { try await $0.signInWithApple() }
    }

    public func signInWithGoogle() async {
        await signIn(.google) { try await $0.signInWithGoogle() }
    }

    private func signIn(_ method: SignInMethod, _ action: (any AuthSession) async throws -> Void) async {
        signInError = nil
        isSigningIn = true
        defer { isSigningIn = false }
        do {
            try await action(deps.auth)
            if await deps.auth.user != nil {
                deps.analytics.log(.login(method: method))
                context.isSignedIn = true
                goNext()
            }
        } catch AuthError.notConfigured {
            signInError = L10n.text(.authNotConfigured)
        } catch {
            signInError = L10n.text(.onboardingSyncError)
        }
    }

    // MARK: Finish

    /// Saves every answer, then marks onboarding done. The order matters: the
    /// flag goes last, so an interrupted finish shows onboarding again rather
    /// than a half-set-up app.
    public func finish(_ exit: OnboardingExit) async {
        guard !isFinishing else { return }
        isFinishing = true
        let chosen = answers
        await deps.settings.update { s in
            s.appLanguageCode = chosen.language
            s.countryCode = chosen.country.isEmpty ? nil : chosen.country
            s.arabicScript = chosen.script
            if let id = chosen.translationId {
                s.translationByLanguage[chosen.language] = id
            }
            s.showWordByWord = chosen.showWordByWord
            s.showTransliteration = chosen.showTransliteration
        }
        await deps.activity.setDailyGoal(chosen.dailyMinutes)
        await deps.profiles.save(chosen.profile)
        await deps.settings.update { $0.hasCompletedOnboarding = true }
        deps.analytics.log(.onboardingComplete(
            exit: exit == .readFatihah ? "read_fatihah" : "home",
            dailyMinutes: chosen.dailyMinutes,
            arabicLevel: chosen.profile.arabicLevel,
            goals: chosen.profile.goals
        ))
        onComplete(exit)
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
