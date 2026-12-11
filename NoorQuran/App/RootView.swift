import FeatureDashboard
import FeatureFeedback
import FeatureHome
import FeatureOnboarding
import FeatureProfile
import FeatureRamadan
import FeatureReader
import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

private enum AppTab: Hashable {
    case home
    case flow
    case dashboard
    case profile

    var screen: AnalyticsScreen {
        switch self {
        case .home: .home
        case .flow: .verseFlow
        case .dashboard: .dashboard
        case .profile: .profile
        }
    }
}

/// Navigation lives here, so features never import each other: a feature
/// reports "open surah 2 in AI mode" or "open Ramadan plan", and the root
/// decides which screen or sheet that is.
struct RootView: View {
    let container: AppContainer
    @State private var selectedTab: AppTab = .home
    @State private var homePath: [ReaderDestination] = []
    @State private var settings: ReaderSettings = .default
    @State private var isLoaded = false
    @State private var showRamadan = false
    @State private var flowSurah: Int?
    @State private var feedbackPagePath: String?
    /// Made when Profile opens "Reading text"; surah 1 only supplies the
    /// translation list and word-by-word languages the sheet offers.
    @State private var readingTextModel: ReaderViewModel?
    @State private var onboarding: OnboardingViewModel?

    var body: some View {
        Group {
            if !isLoaded {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !settings.hasCompletedOnboarding {
                if let onboarding {
                    OnboardingView(model: onboarding)
                        .onAppear { container.analytics.log(.screenView(.onboarding)) }
                } else {
                    // Made once and kept: the language step writes settings at
                    // once, and a model rebuilt on that change would restart the flow.
                    Color.clear.onAppear { onboarding = makeOnboarding() }
                }
            } else {
                mainTabs
            }
        }
        .tint(NoorTheme.accent)
        .preferredColorScheme(settings.appearance.map { $0 == .dark ? .dark : .light })
        .environment(
            \.layoutDirection,
            LocaleDefaults.isRightToLeft(settings.effectiveLanguageCode) ? .rightToLeft : .leftToRight
        )
        .fullScreenCover(isPresented: Binding(
            get: { flowSurah != nil },
            set: { if !$0 { flowSurah = nil } }
        )) {
            if let initial = flowSurah {
                VerseFlowView(
                    initialSurah: initial,
                    catalog: container.surahs,
                    scripture: container.scripture,
                    translations: container.translations,
                    settings: container.settings,
                    wordByWord: container.wordByWord,
                    tafseer: container.tafseer,
                    bookmarks: container.bookmarks,
                    likes: container.likes,
                    languageCode: settings.effectiveLanguageCode,
                    analytics: container.analytics,
                    onOpenListReader: { surah in
                        openReader(ReaderDestination(surahNumber: surah, mode: .read), from: .verseFlow)
                    }
                )
            }
        }
        .sheet(isPresented: $showRamadan) {
            RamadanPlannerView(
                model: RamadanViewModel(store: container.ramadan, analytics: container.analytics),
                onOpenReader: { destination in
                    openReader(destination, from: .ramadan)
                }
            )
            .onAppear {
                container.analytics.log(.ramadanOpen)
                container.analytics.log(.screenView(.ramadan))
            }
        }
        .sheet(isPresented: Binding(
            get: { readingTextModel != nil },
            set: { if !$0 { readingTextModel = nil } }
        )) {
            if let readingTextModel {
                ReaderSettingsSheet(model: readingTextModel)
                    .presentationDetents([.medium, .large])
                    .task { await readingTextModel.load() }
            }
        }
        .sheet(isPresented: Binding(
            get: { feedbackPagePath != nil },
            set: { if !$0 { feedbackPagePath = nil } }
        )) {
            if let page = feedbackPagePath {
                FeedbackSheet(model: FeedbackViewModel(sender: container.feedback, pagePath: page, analytics: container.analytics))
                    .onAppear { container.analytics.log(.screenView(.feedback)) }
            }
        }
        .task {
            let current = await container.settings.current()
            if let code = current.appLanguageCode {
                L10n.setLanguage(code)
            }
            settings = current
            isLoaded = true
            if current.hasCompletedOnboarding {
                await container.refreshReminders()
            }

            for await updated in container.settings.changes() {
                if let code = updated.appLanguageCode {
                    L10n.setLanguage(code)
                }
                let languageChanged = updated.appLanguageCode != settings.appLanguageCode
                settings = updated
                // Scheduled text is frozen at scheduling time: rewrite it in the new language.
                if languageChanged, updated.hasCompletedOnboarding {
                    Task { await container.refreshReminders() }
                }
            }
        }
        // A tapped Verse of the Day opens its surah in the reader. No check of
        // onboarding here: a tap that launched the app arrives before settings
        // load, and reminders only exist once onboarding is done.
        .task {
            for await tap in container.reminderScheduler.taps {
                if let kind = tap.kind {
                    container.analytics.log(.reminderOpen(kind: kind))
                }
                openReader(ReaderDestination(surahNumber: tap.ayah.surah, mode: .read), from: .notification)
            }
        }
    }

    /// Every way into the reader goes through here, so `surah_open` always
    /// says where the reader came from (the top-surahs report).
    private func openReader(_ destination: ReaderDestination, from source: SurahOpenSource) {
        container.analytics.log(.surahOpen(surah: destination.surahNumber, mode: destination.mode, source: source))
        selectedTab = .home
        if source == .home {
            homePath.append(destination)
        } else {
            homePath = [destination]
        }
    }

    private func makeOnboarding() -> OnboardingViewModel {
        OnboardingViewModel(dependencies: container.onboardingDependencies()) { exit in
            Task {
                settings = await container.settings.current()
                await container.refreshReminders()
                if exit == .readFatihah {
                    openReader(ReaderDestination(surahNumber: 1, mode: .read), from: .onboarding)
                }
                onboarding = nil
            }
        }
    }

    private var mainTabs: some View {
        TabView(selection: $selectedTab) {
            NavigationStack(path: $homePath) {
                HomeView(
                    model: HomeViewModel(catalog: container.surahs),
                    onOpenRamadan: { showRamadan = true },
                    onOpenFlow: { flowSurah = $0 },
                    onOpenReader: { openReader($0, from: .home) }
                )
                .navigationDestination(for: ReaderDestination.self) { destination in
                    readerView(for: destination, path: $homePath)
                }
            }
            .tabItem {
                Label(L10n.text(.tabsHome), systemImage: "house.fill")
            }
            .tag(AppTab.home)

            // Same name and icon as the Verse Flow button at the top right of
            // Home and the reader, so readers recognise it as the same screen.
            VerseFlowView(
                initialSurah: 1,
                catalog: container.surahs,
                scripture: container.scripture,
                translations: container.translations,
                settings: container.settings,
                wordByWord: container.wordByWord,
                tafseer: container.tafseer,
                bookmarks: container.bookmarks,
                likes: container.likes,
                languageCode: settings.effectiveLanguageCode,
                embeddedInTab: true,
                analytics: container.analytics,
                onOpenListReader: { surah in
                    openReader(ReaderDestination(surahNumber: surah, mode: .read), from: .verseFlow)
                }
            )
            .tabItem {
                Label(L10n.text(.readerViewsFlow), systemImage: "rectangle.stack.fill")
            }
            .tag(AppTab.flow)

            NavigationStack {
                DashboardView(
                    model: DashboardViewModel(activity: container.activity, ramadan: container.ramadan, analytics: container.analytics),
                    onOpenRamadan: { showRamadan = true },
                    onOpenFeedback: { feedbackPagePath = "dashboard" },
                    onStartReading: {
                        openReader(ReaderDestination(surahNumber: 1, mode: .read), from: .dashboard)
                    }
                )
            }
            .tabItem {
                Label(L10n.text(.tabsDashboard), systemImage: "chart.bar.fill")
            }
            .tag(AppTab.dashboard)

            NavigationStack {
                ProfileView(
                    model: ProfileViewModel(auth: container.auth, settings: container.settings, analytics: container.analytics),
                    modelStorage: container.recitationModel,
                    reminders: container.remindersSettings(),
                    onOpenFeedback: { feedbackPagePath = "profile" },
                    onOpenReadingText: {
                        readingTextModel = ReaderViewModel(
                            surah: 1,
                            catalog: container.surahs,
                            reader: container.scripture,
                            translations: container.translations,
                            languageCode: settings.effectiveLanguageCode,
                            settings: container.settings,
                            wordByWord: container.wordByWord,
                            analytics: container.analytics
                        )
                    }
                )
            }
            .tabItem {
                Label(L10n.text(.tabsProfile), systemImage: "person.crop.circle.fill")
            }
            .tag(AppTab.profile)
        }
        .onChange(of: selectedTab, initial: true) { _, tab in
            container.analytics.log(.screenView(tab.screen))
        }
    }

    private func readerView(for destination: ReaderDestination, path: Binding<[ReaderDestination]>) -> some View {
        ReaderView(
            model: ReaderViewModel(
                surah: destination.surahNumber,
                catalog: container.surahs,
                reader: container.scripture,
                translations: container.translations,
                languageCode: settings.effectiveLanguageCode,
                settings: container.settings,
                wordByWord: container.wordByWord,
                analytics: container.analytics
            ),
            initialMode: destination.mode,
            pronunciation: container.pronunciation,
            activity: container.activity,
            tafseer: container.tafseer,
            onNavigateSurah: { next in
                let nextDestination = ReaderDestination(surahNumber: next, mode: destination.mode)
                container.analytics.log(.surahOpen(surah: next, mode: destination.mode, source: .nextPrevious))
                if !path.wrappedValue.isEmpty {
                    path.wrappedValue[path.wrappedValue.count - 1] = nextDestination
                } else {
                    path.wrappedValue.append(nextDestination)
                }
            },
            onOpenFlow: { surah in
                flowSurah = surah
            }
        )
    }
}
