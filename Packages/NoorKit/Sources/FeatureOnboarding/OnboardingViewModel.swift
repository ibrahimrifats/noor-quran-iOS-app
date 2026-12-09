import Foundation
import NoorAuth
import NoorData
import NoorI18n
import NoorModel
import Observation

public enum OnboardingStep: Int, CaseIterable, Sendable {
    case language = 0
    case country = 1
    case account = 2
}

public struct LanguageOption: Identifiable, Hashable, Sendable {
    public let code: String
    public let nativeName: String
    public let localizedName: String

    public var id: String { code }
}

public struct CountryOption: Identifiable, Hashable, Sendable {
    public let code: String
    public let name: String
    public let flag: String

    public var id: String { code }
}

@Observable
@MainActor
public final class OnboardingViewModel {
    public var step: OnboardingStep = .language
    public var selectedLanguage: String
    public var selectedCountry: String
    public var languageQuery: String = ""
    public var countryQuery: String = ""
    public var isSigningIn: Bool = false
    public var authErrorMessage: String?

    public let languages: [LanguageOption]
    public let countries: [CountryOption]

    private let settings: any SettingsStore
    private let auth: any AuthSession
    private let onComplete: @MainActor () -> Void

    public init(
        settings: any SettingsStore,
        auth: any AuthSession,
        onComplete: @escaping @MainActor () -> Void
    ) {
        self.settings = settings
        self.auth = auth
        self.onComplete = onComplete

        let systemLang = Locale.current.language.languageCode?.identifier ?? "en"
        let supported = L10n.supportedLanguageCodes
        self.selectedLanguage = supported.contains(systemLang) ? systemLang : "en"
        self.selectedCountry = Locale.current.region?.identifier ?? "US"

        let currentLocale = Locale.current
        self.languages = supported.map { code in
            let native = Locale(identifier: code).localizedString(forLanguageCode: code)?.capitalized ?? code
            let localized = currentLocale.localizedString(forLanguageCode: code)?.capitalized ?? native
            return LanguageOption(code: code, nativeName: native, localizedName: localized)
        }.sorted { lhs, rhs in
            if lhs.code == "en" { return true }
            if rhs.code == "en" { return false }
            return lhs.localizedName.localizedCaseInsensitiveCompare(rhs.localizedName) == .orderedAscending
        }

        self.countries = Locale.Region.isoRegions
            .filter { $0.subRegions.isEmpty && $0.identifier.count == 2 && $0.identifier.allSatisfy(\.isLetter) }
            .compactMap { region -> CountryOption? in
                let code = region.identifier.uppercased()
                guard let name = currentLocale.localizedString(forRegionCode: code) else { return nil }
                return CountryOption(code: code, name: name, flag: Self.flagEmoji(for: code))
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    public var filteredLanguages: [LanguageOption] {
        let q = languageQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return languages }
        return languages.filter {
            $0.localizedName.localizedCaseInsensitiveContains(q)
                || $0.nativeName.localizedCaseInsensitiveContains(q)
                || $0.code.localizedCaseInsensitiveContains(q)
        }
    }

    public var filteredCountries: [CountryOption] {
        let q = countryQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return countries }
        return countries.filter {
            $0.name.localizedCaseInsensitiveContains(q)
                || $0.code.localizedCaseInsensitiveContains(q)
        }
    }

    public func selectLanguage(_ code: String) {
        selectedLanguage = code
        L10n.setLanguage(code)
    }

    public func advance() {
        switch step {
        case .language:
            step = .country
        case .country:
            step = .account
        case .account:
            Task { await finish() }
        }
    }

    public func goBack() {
        switch step {
        case .language: break
        case .country: step = .language
        case .account: step = .country
        }
    }

    public func signInWithGoogle() async {
        authErrorMessage = nil
        isSigningIn = true
        defer { isSigningIn = false }
        do {
            try await auth.signInWithGoogle()
            if await auth.user != nil {
                await finish()
            }
        } catch AuthError.notConfigured {
            authErrorMessage = L10n.text(.authNotConfigured)
        } catch {
            authErrorMessage = L10n.text(.authError)
        }
    }

    public func finish() async {
        let lang = selectedLanguage
        let country = selectedCountry
        L10n.setLanguage(lang)
        await settings.update { s in
            s.appLanguageCode = lang
            s.countryCode = country
            s.hasCompletedOnboarding = true
        }
        onComplete()
    }

    private static func flagEmoji(for countryCode: String) -> String {
        let base: UInt32 = 127397
        return countryCode.unicodeScalars.compactMap { UnicodeScalar(base + $0.value) }.map(String.init).joined()
    }
}
