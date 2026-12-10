import Foundation
import NoorModel
import Testing

struct ReaderSettingsTests {
    @Test func legacyJSONWithoutShowTajweedChecksDecodesToFalse() throws {
        let legacyJSON = """
        {
          "showArabic": true,
          "showTranslation": true,
          "showTransliteration": false,
          "showWordByWord": false,
          "translationByLanguage": {},
          "wordByWordByLanguage": {},
          "hasCompletedOnboarding": true
        }
        """
        let decoded = try JSONDecoder().decode(ReaderSettings.self, from: Data(legacyJSON.utf8))
        #expect(decoded.showTajweedChecks == false)
        #expect(decoded.hasCompletedOnboarding == true)
    }

    @Test func showTajweedChecksRoundTripsThroughJSON() throws {
        var settings = ReaderSettings.default
        #expect(settings.showTajweedChecks == false)
        settings.showTajweedChecks = true

        let encoded = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(ReaderSettings.self, from: encoded)
        #expect(decoded.showTajweedChecks == true)
    }
}
