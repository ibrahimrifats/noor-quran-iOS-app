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

    @Test func bengaliDefaultsToIndopak() {
        #expect(LocaleDefaults.arabicScript(for: "bn") == .indopak)
        #expect(LocaleDefaults.arabicScript(for: "en") == .uthmani)
    }
}
