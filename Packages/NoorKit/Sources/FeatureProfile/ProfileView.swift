import Foundation
import NoorAuth
import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import NoorRecitation
import Observation
import SwiftUI

@Observable
@MainActor
public final class ProfileViewModel {
    public private(set) var user: AppUser?
    public private(set) var settings: ReaderSettings = .default
    public private(set) var isSigningIn = false
    public private(set) var authError: String?

    private let auth: any AuthSession
    private let settingsStore: any SettingsStore
    private let analytics: any AnalyticsTracker

    public init(auth: any AuthSession, settings: any SettingsStore, analytics: any AnalyticsTracker = NoAnalyticsTracker()) {
        self.auth = auth
        self.settingsStore = settings
        self.analytics = analytics
    }

    public func load() async {
        user = await auth.user
        settings = await settingsStore.current()
    }

    public func signInWithGoogle() async {
        await signIn(.google) { try await $0.signInWithGoogle() }
    }

    public func signInWithApple() async {
        await signIn(.apple) { try await $0.signInWithApple() }
    }

    private func signIn(_ method: SignInMethod, _ action: (any AuthSession) async throws -> Void) async {
        authError = nil
        isSigningIn = true
        defer { isSigningIn = false }
        do {
            try await action(auth)
            user = await auth.user
            if user != nil { analytics.log(.login(method: method)) }
        } catch AuthError.notConfigured {
            authError = L10n.text(.authNotConfigured)
        } catch {
            authError = L10n.text(.authError)
        }
    }

    public func signOut() async {
        try? await auth.signOut()
        user = await auth.user
    }

    public func setLanguage(_ code: String) async {
        L10n.setLanguage(code)
        await settingsStore.update { $0.appLanguageCode = code }
        settings = await settingsStore.current()
        analytics.log(.languageChange(language: code))
    }

    public func setAppearance(_ appearance: AppAppearance) async {
        await settingsStore.update { $0.appearance = appearance }
        settings = await settingsStore.current()
    }

    public func setShowTajweedChecks(_ enabled: Bool) async {
        await settingsStore.update { $0.showTajweedChecks = enabled }
        settings = await settingsStore.current()
    }

    /// The reader's off switch for usage events. Applied at once, and kept for next launches.
    public func setAnalyticsEnabled(_ enabled: Bool) async {
        await settingsStore.update { $0.analyticsEnabled = enabled }
        analytics.setEnabled(enabled)
        settings = await settingsStore.current()
    }
}

/// Apple-HIG Profile & Settings tab: Google Account; General (language,
/// country, appearance, reading text; the Arabic script is in Reading text); Offline & storage (the AI
/// recitation model); Feedback; and Privacy/About. Mirrors the web's
/// settings list (apps/web/src/components/settings/settings-list.tsx).
public struct ProfileView: View {
    @State private var model: ProfileViewModel
    @State private var modelRow: RecitationModelRowModel?
    @State private var reminders: RemindersSettingsModel?
    @Environment(\.colorScheme) private var colorScheme
    private let onOpenFeedback: () -> Void
    private let onOpenReadingText: (() -> Void)?

    /// - Parameters:
    ///   - modelStorage: nil hides the AI model row (no recitation SDK in this build).
    ///   - reminders: nil hides the Reminders section.
    ///   - onOpenReadingText: nil hides the Reading text row.
    public init(
        model: ProfileViewModel,
        modelStorage: (any RecitationModelStorage)? = nil,
        reminders: RemindersSettingsModel? = nil,
        onOpenFeedback: @escaping () -> Void,
        onOpenReadingText: (() -> Void)? = nil
    ) {
        _model = State(initialValue: model)
        _modelRow = State(initialValue: modelStorage.map { RecitationModelRowModel(storage: $0) })
        _reminders = State(initialValue: reminders)
        self.onOpenFeedback = onOpenFeedback
        self.onOpenReadingText = onOpenReadingText
    }

    public var body: some View {
        List {
            Section(L10n.text(.settingsPageAccount)) {
                accountSection
            }

            Section(L10n.text(.settingsPageGeneral)) {
                Picker(L10n.text(.settingsPageLanguage), selection: languageBinding) {
                    ForEach(L10n.supportedLanguageCodes, id: \.self) { code in
                        Text(Locale(identifier: code).localizedString(forLanguageCode: code)?.capitalized ?? code)
                            .tag(code)
                    }
                }

                HStack {
                    Text(L10n.text(.profileCountry))
                    Spacer()
                    Text(countryDisplayName)
                        .foregroundStyle(.secondary)
                }

                appearanceRow

                if let onOpenReadingText {
                    readingTextRow(action: onOpenReadingText)
                }
            }

            if let reminders {
                RemindersSection(model: reminders)
            }

            if let modelRow {
                Section(L10n.text(.downloadsTitle)) {
                    RecitationModelRow(model: modelRow)
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle(L10n.text(.tajweedChecksSettingTitle), isOn: showTajweedChecksBinding)
                            .tint(NoorTheme.accent)
                        Text(L10n.text(.tajweedChecksSettingBody))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }

            Section(L10n.text(.feedbackTitle)) {
                Button(action: onOpenFeedback) {
                    HStack(spacing: 12) {
                        Image(systemName: "star.bubble.fill")
                            .foregroundStyle(NoorTheme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.text(.feedbackOpen))
                                .foregroundStyle(.primary)
                            Text(L10n.text(.feedbackSettingsHint))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Section(L10n.text(.settingsPageApp)) {
                VStack(alignment: .leading, spacing: 4) {
                    Toggle(L10n.text(.usageDataTitle), isOn: analyticsBinding)
                        .tint(NoorTheme.accent)
                    Text(L10n.text(.usageDataBody))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
                Text(L10n.text(.settingsPageStorageNote))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(L10n.text(.practicePrivacyNote))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L10n.text(.tabsProfile))
        .task { await model.load() }
    }

    @ViewBuilder
    private var accountSection: some View {
        if let user = model.user {
            HStack(spacing: 14) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(NoorTheme.brandGradient)
                VStack(alignment: .leading, spacing: 2) {
                    Text(user.displayName ?? L10n.text(.brandName))
                        .font(.headline)
                    if let email = user.email {
                        Text(email)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)

            Button(L10n.text(.authSignOut), role: .destructive) {
                Task { await model.signOut() }
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.text(.authTitle))
                    .font(.headline)
                Text(L10n.text(.settingsPageSignInHint))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let error = model.authError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                Button {
                    Task { await model.signInWithApple() }
                } label: {
                    Label(L10n.text(.onboardingSyncApple), systemImage: "apple.logo")
                }
                .buttonStyle(AppleSignInButtonStyle())
                .disabled(model.isSigningIn)
                Button {
                    Task { await model.signInWithGoogle() }
                } label: {
                    HStack {
                        if model.isSigningIn {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "g.circle.fill")
                        }
                        Text(model.isSigningIn ? L10n.text(.authRedirecting) : L10n.text(.authGoogle))
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(NoorTheme.accent)
                .disabled(model.isSigningIn)
            }
            .padding(.vertical, 4)
        }
    }

    private var appearanceRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "moon.fill")
                .foregroundStyle(NoorTheme.accent)
                .frame(width: 28)
            Text(L10n.text(.settingsPageAppearance))
            Spacer(minLength: 8)
            Picker(L10n.text(.settingsPageAppearance), selection: appearanceBinding) {
                Text(L10n.text(.settingsPageLight)).tag(AppAppearance.light)
                Text(L10n.text(.settingsPageDark)).tag(AppAppearance.dark)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
    }

    private func readingTextRow(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "textformat.size")
                    .foregroundStyle(NoorTheme.accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text(.settingsPageReadingText))
                        .foregroundStyle(.primary)
                    Text(L10n.text(.settingsPageReadingTextBody))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    /// Shows the saved choice, or what the system is showing when there is none.
    private var appearanceBinding: Binding<AppAppearance> {
        Binding(
            get: { model.settings.appearance ?? (colorScheme == .dark ? .dark : .light) },
            set: { appearance in Task { await model.setAppearance(appearance) } }
        )
    }

    private var countryDisplayName: String {
        guard let code = model.settings.countryCode,
              let name = Locale.current.localizedString(forRegionCode: code) else {
            return L10n.text(.profileCountryUnset)
        }
        return name
    }

    private var showTajweedChecksBinding: Binding<Bool> {
        Binding(
            get: { model.settings.showTajweedChecks },
            set: { enabled in Task { await model.setShowTajweedChecks(enabled) } }
        )
    }

    private var analyticsBinding: Binding<Bool> {
        Binding(
            get: { model.settings.analyticsEnabled },
            set: { enabled in Task { await model.setAnalyticsEnabled(enabled) } }
        )
    }

    private var languageBinding: Binding<String> {
        Binding(
            // The language the UI really uses, so the picker never shows a blank
            // row for a language saved by an older version.
            get: { L10n.activeLanguageCode() },
            set: { code in Task { await model.setLanguage(code) } }
        )
    }
}

#Preview {
    NavigationStack {
        ProfileView(
            model: ProfileViewModel(auth: MockAuthSession(), settings: InMemorySettingsStore()),
            modelStorage: PreviewRecitationModelStorage(),
            onOpenFeedback: {}
        )
    }
}

@MainActor
private final class PreviewRecitationModelStorage: RecitationModelStorage {
    func installedBytes() async -> Int64 { 55_000_000 }
    func download(progress: @escaping @MainActor (Double) -> Void) async throws { progress(1) }
    func remove() async throws {}
}
