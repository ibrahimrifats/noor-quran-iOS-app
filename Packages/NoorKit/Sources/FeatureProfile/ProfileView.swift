import Foundation
import NoorAuth
import NoorData
import NoorDesign
import NoorI18n
import NoorModel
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

    public init(auth: any AuthSession, settings: any SettingsStore) {
        self.auth = auth
        self.settingsStore = settings
    }

    public func load() async {
        user = await auth.user
        settings = await settingsStore.current()
    }

    public func signInWithGoogle() async {
        authError = nil
        isSigningIn = true
        defer { isSigningIn = false }
        do {
            try await auth.signInWithGoogle()
            user = await auth.user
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
    }

    public func setScript(_ script: ArabicScript) async {
        await settingsStore.update { $0.arabicScript = script }
        settings = await settingsStore.current()
    }
}

/// Apple-HIG Profile & Settings tab: Google Account, Language/Country,
/// Reading Script, Feedback Card, and Privacy/About.
public struct ProfileView: View {
    @State private var model: ProfileViewModel
    private let onOpenFeedback: () -> Void

    public init(model: ProfileViewModel, onOpenFeedback: @escaping () -> Void) {
        _model = State(initialValue: model)
        self.onOpenFeedback = onOpenFeedback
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

                Picker(L10n.text(.settingsArabicScript), selection: scriptBinding) {
                    Text(L10n.text(.settingsScriptNamesUthmani)).tag(ArabicScript.uthmani)
                    Text(L10n.text(.settingsScriptNamesIndopak)).tag(ArabicScript.indopak)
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

    private var countryDisplayName: String {
        guard let code = model.settings.countryCode,
              let name = Locale.current.localizedString(forRegionCode: code) else {
            return L10n.text(.profileCountryUnset)
        }
        return name
    }

    private var languageBinding: Binding<String> {
        Binding(
            get: { model.settings.effectiveLanguageCode },
            set: { code in Task { await model.setLanguage(code) } }
        )
    }

    private var scriptBinding: Binding<ArabicScript> {
        Binding(
            get: { model.settings.arabicScript ?? LocaleDefaults.arabicScript(for: model.settings.effectiveLanguageCode) },
            set: { script in Task { await model.setScript(script) } }
        )
    }
}
