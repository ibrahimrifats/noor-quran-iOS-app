import FeatureHome
import FeatureOnboarding
import FeatureReader
import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Navigation lives here, so features never import each other: a feature
/// reports "open surah 2", and the root decides which screen that is.
struct RootView: View {
    let container: AppContainer
    @State private var path: [Int] = []
    @State private var settings: ReaderSettings = .default
    @State private var isLoaded = false

    var body: some View {
        Group {
            if !isLoaded {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !settings.hasCompletedOnboarding {
                OnboardingView(
                    model: OnboardingViewModel(
                        settings: container.settings,
                        auth: container.auth,
                        onComplete: {
                            Task {
                                settings = await container.settings.current()
                            }
                        }
                    )
                )
            } else {
                NavigationStack(path: $path) {
                    HomeView(model: HomeViewModel(catalog: container.surahs))
                        .navigationDestination(for: Int.self) { surahNumber in
                            ReaderView(
                                model: ReaderViewModel(
                                    surah: surahNumber,
                                    catalog: container.surahs,
                                    reader: container.scripture,
                                    translations: container.translations,
                                    languageCode: settings.effectiveLanguageCode,
                                    settings: container.settings,
                                    wordByWord: container.wordByWord
                                ),
                                onNavigateSurah: { next in
                                    if !path.isEmpty {
                                        path[path.count - 1] = next
                                    } else {
                                        path.append(next)
                                    }
                                }
                            )
                        }
                }
            }
        }
        .tint(NoorTheme.accent)
        .environment(
            \.layoutDirection,
            LocaleDefaults.isRightToLeft(settings.effectiveLanguageCode) ? .rightToLeft : .leftToRight
        )
        .task {
            let current = await container.settings.current()
            if let code = current.appLanguageCode {
                L10n.setLanguage(code)
            }
            settings = current
            isLoaded = true

            for await updated in container.settings.changes() {
                if let code = updated.appLanguageCode {
                    L10n.setLanguage(code)
                }
                settings = updated
            }
        }
    }
}
