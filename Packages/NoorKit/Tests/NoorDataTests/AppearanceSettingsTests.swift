import Foundation
import NoorData
import NoorModel
import Testing

struct AppearanceSettingsTests {
    @Test func appearanceRoundTrips() async {
        let suiteName = "noor.test.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSettingsStore(suiteName: suiteName, key: "settings")
        await store.update { $0.appearance = .dark }

        let reloaded = await UserDefaultsSettingsStore(suiteName: suiteName, key: "settings").current()
        #expect(reloaded.appearance == .dark)
    }

    /// Settings saved by a build without `appearance` must still load, and follow the system.
    @Test func settingsSavedBeforeAppearanceStillLoad() throws {
        let old = Data(#"{"showArabic":false,"countryCode":"BD","hasCompletedOnboarding":true}"#.utf8)
        let decoded = try JSONDecoder().decode(ReaderSettings.self, from: old)
        #expect(decoded.appearance == nil)
        #expect(decoded.showArabic == false)
        #expect(decoded.hasCompletedOnboarding == true)
    }

    @Test func unknownAppearanceValueFallsBackToSystem() throws {
        let data = Data(#"{"appearance":"sepia"}"#.utf8)
        let decoded = try JSONDecoder().decode(ReaderSettings.self, from: data)
        #expect(decoded.appearance == nil)
    }
}
