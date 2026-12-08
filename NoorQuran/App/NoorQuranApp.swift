import NoorDesign
import SwiftUI

@main
struct NoorQuranApp: App {
    /// Created once; every screen gets its ports from here.
    @State private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootView(container: container)
                .tint(NoorTheme.accent)
                // Fresh server settings for the next screens; failures keep the cached copy.
                .task { await container.appConfig.refresh() }
        }
    }
}
