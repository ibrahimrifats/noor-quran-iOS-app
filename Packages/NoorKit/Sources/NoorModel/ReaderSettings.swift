import Foundation

/// The reader's on-device settings, matching the web's `ReaderSettings`
/// (`apps/web/src/lib/reader/reader-settings.ts`). Never uploaded.
public struct ReaderSettings: Hashable, Sendable, Codable {
    public static let arabicSizeRange: ClosedRange<Int> = 20...56
    public static let translationSizeRange: ClosedRange<Int> = 13...26
    public static let defaultPhoneArabicSize = 24
    public static let defaultPhoneTranslationSize = 14

    public var showArabic: Bool
    public var showTranslation: Bool
    public var showTransliteration: Bool
    public var showWordByWord: Bool
    public var translationByLanguage: [String: String]
    public var wordByWordByLanguage: [String: String]
    /// nil means "use the language's default script" (IndoPak for bn/ur/hi/as/pa, Uthmani otherwise).
    public var arabicScript: ArabicScript?
    /// nil means "use the responsive default size" (24 on phone).
    public var arabicFontSize: Int?
    /// nil means "use the responsive default size" (14 on phone).
    public var translationFontSize: Int?
    /// User's chosen app UI language code (e.g. "en", "ar", "bn"). nil follows system locale.
    public var appLanguageCode: String?
    /// User's chosen country ISO region code (stored locally only).
    public var countryCode: String?
    /// Light or dark; nil follows the system setting.
    public var appearance: AppAppearance?
    public var hasCompletedOnboarding: Bool
    /// Learner opt-in for unvalidated post-take tajweed checks (default off).
    public var showTajweedChecks: Bool
    /// Anonymous usage events (Profile switch). On unless the reader turns it off (ADR 0007).
    public var analyticsEnabled: Bool

    public static let `default` = ReaderSettings()

    public init(
        showArabic: Bool = true,
        showTranslation: Bool = true,
        showTransliteration: Bool = false,
        showWordByWord: Bool = false,
        translationByLanguage: [String: String] = [:],
        wordByWordByLanguage: [String: String] = [:],
        arabicScript: ArabicScript? = nil,
        arabicFontSize: Int? = nil,
        translationFontSize: Int? = nil,
        appLanguageCode: String? = nil,
        countryCode: String? = nil,
        appearance: AppAppearance? = nil,
        hasCompletedOnboarding: Bool = false,
        showTajweedChecks: Bool = false,
        analyticsEnabled: Bool = true
    ) {
        self.showArabic = showArabic
        self.showTranslation = showTranslation
        self.showTransliteration = showTransliteration
        self.showWordByWord = showWordByWord
        self.translationByLanguage = translationByLanguage
        self.wordByWordByLanguage = wordByWordByLanguage
        self.arabicScript = arabicScript
        self.arabicFontSize = arabicFontSize.map(Self.clampArabic)
        self.translationFontSize = translationFontSize.map(Self.clampTranslation)
        self.appLanguageCode = appLanguageCode
        self.countryCode = countryCode
        self.appearance = appearance
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.showTajweedChecks = showTajweedChecks
        self.analyticsEnabled = analyticsEnabled
    }

    public static func clampArabic(_ size: Int) -> Int {
        min(max(size, arabicSizeRange.lowerBound), arabicSizeRange.upperBound)
    }

    public static func clampTranslation(_ size: Int) -> Int {
        min(max(size, translationSizeRange.lowerBound), translationSizeRange.upperBound)
    }

    public var effectiveArabicFontSize: Int {
        Self.clampArabic(arabicFontSize ?? Self.defaultPhoneArabicSize)
    }

    public var effectiveTranslationFontSize: Int {
        Self.clampTranslation(translationFontSize ?? Self.defaultPhoneTranslationSize)
    }

    public var effectiveLanguageCode: String {
        appLanguageCode ?? Locale.current.language.languageCode?.identifier ?? "en"
    }

    public func translationId(for languageCode: String) -> String? {
        translationByLanguage[languageCode]
    }

    public func wordByWordLanguage(for languageCode: String) -> String? {
        wordByWordByLanguage[languageCode]
    }

    /// Field-by-field decoding so corrupt or partial data falls back to defaults without crashing.
    public init(from decoder: any Decoder) {
        let container = try? decoder.container(keyedBy: CodingKeys.self)
        self.showArabic = (try? container?.decodeIfPresent(Bool.self, forKey: .showArabic)) ?? true
        self.showTranslation = (try? container?.decodeIfPresent(Bool.self, forKey: .showTranslation)) ?? true
        self.showTransliteration = (try? container?.decodeIfPresent(Bool.self, forKey: .showTransliteration)) ?? false
        self.showWordByWord = (try? container?.decodeIfPresent(Bool.self, forKey: .showWordByWord)) ?? false
        self.translationByLanguage = (try? container?.decodeIfPresent([String: String].self, forKey: .translationByLanguage)) ?? [:]
        self.wordByWordByLanguage = (try? container?.decodeIfPresent([String: String].self, forKey: .wordByWordByLanguage)) ?? [:]
        self.arabicScript = try? container?.decodeIfPresent(ArabicScript.self, forKey: .arabicScript)
        self.arabicFontSize = (try? container?.decodeIfPresent(Int.self, forKey: .arabicFontSize)).map(Self.clampArabic)
        self.translationFontSize = (try? container?.decodeIfPresent(Int.self, forKey: .translationFontSize)).map(Self.clampTranslation)
        self.appLanguageCode = try? container?.decodeIfPresent(String.self, forKey: .appLanguageCode)
        self.countryCode = try? container?.decodeIfPresent(String.self, forKey: .countryCode)
        self.appearance = try? container?.decodeIfPresent(AppAppearance.self, forKey: .appearance)
        self.hasCompletedOnboarding = (try? container?.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding)) ?? false
        self.showTajweedChecks = (try? container?.decodeIfPresent(Bool.self, forKey: .showTajweedChecks)) ?? false
        self.analyticsEnabled = (try? container?.decodeIfPresent(Bool.self, forKey: .analyticsEnabled)) ?? true
    }
}
