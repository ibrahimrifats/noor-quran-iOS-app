import Testing
@testable import NoorI18n

struct L10nTests {
    @Test func englishTextResolves() {
        #expect(L10n.text(.brandName) == "Noor")
    }

    @Test func pluralsPickTheRightForm() {
        #expect(L10n.text(.dashboardDays, 1).contains("day"))
        #expect(L10n.text(.dashboardDays, 3).contains("3"))
    }

    @Test func offersExactlySevenLanguages() {
        #expect(L10n.supportedLanguageCodes == ["en", "ar", "tr", "es", "ja", "id", "zh"])
    }

    @Test func systemLanguageFallsBackToAnOfferedOne() {
        #expect(L10n.systemLanguageCode(preferred: ["fr-FR", "tr-TR"]) == "tr")
        #expect(L10n.systemLanguageCode(preferred: ["zh-Hans-CN"]) == "zh")
        #expect(L10n.systemLanguageCode(preferred: ["bn-BD"]) == "en")
        #expect(L10n.systemLanguageCode(preferred: []) == "en")
    }

    /// Every offered language has its own onboarding text (no English fallback).
    @Test func onboardingIsTranslatedInEveryOfferedLanguage() {
        for code in L10n.supportedLanguageCodes where code != "en" {
            for key in [L10nKey.onboardingWelcomeStart, .onboardingSyncWithout, .onboardingDoneStart] {
                #expect(L10n.hasOwnText(key, in: code), "\(code) lacks \(key.key)")
            }
        }
    }

    @Test func bengaliDefaultsToIndopak() {
        #expect(LocaleDefaults.arabicScript(for: "bn") == .indopak)
        #expect(LocaleDefaults.arabicScript(for: "en") == .uthmani)
    }
}
