import FeatureProfile
import Foundation
import NoorAuth
import NoorData
import NoorModel
import Testing

@MainActor
struct ProfileViewModelTests {
    @Test func setShowTajweedChecksPersistsThroughSettingsStore() async {
        let suite = "noor.test.profile.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        let store = UserDefaultsSettingsStore(suiteName: suite)
        let viewModel = ProfileViewModel(auth: MockAuthSession(), settings: store)
        await viewModel.load()
        #expect(viewModel.settings.showTajweedChecks == false)

        await viewModel.setShowTajweedChecks(true)
        #expect(viewModel.settings.showTajweedChecks == true)

        // Simulate relaunch with a fresh store backed by the same UserDefaults suite.
        let reloadedStore = UserDefaultsSettingsStore(suiteName: suite)
        #expect(await reloadedStore.current().showTajweedChecks == true)
    }
}
