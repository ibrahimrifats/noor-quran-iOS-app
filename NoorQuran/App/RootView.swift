import FeatureHome
import SwiftUI

/// Navigation lives here, so features never import each other: a feature
/// reports "open surah 2", and the root decides which screen that is.
struct RootView: View {
    let container: AppContainer

    var body: some View {
        NavigationStack {
            HomeView(model: HomeViewModel(catalog: container.surahs))
        }
    }
}
