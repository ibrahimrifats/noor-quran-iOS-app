import NoorDesign
import NoorI18n
import SwiftUI

/// Native Apple-HIG onboarding flow:
/// 1. Language (Arabic Quran always included + user's app/translation language)
/// 2. Country (stored locally only)
/// 3. Optional Google Sign-In with a quiet Skip option
public struct OnboardingView: View {
    @State private var model: OnboardingViewModel

    public init(model: OnboardingViewModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                stepIndicator
                    .padding(.top, 12)
                    .padding(.bottom, 8)

                Group {
                    switch model.step {
                    case .language:
                        languageStep
                    case .country:
                        countryStep
                    case .account:
                        accountStep
                    }
                }
                .animation(.snappy(duration: 0.25), value: model.step)
            }
            .background(NoorTheme.groupedBackground)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if model.step != .language {
                        Button {
                            model.goBack()
                        } label: {
                            Image(systemName: "chevron.backward")
                        }
                    }
                }
            }
        }
        .tint(NoorTheme.accent)
    }

    private var stepIndicator: some View {
        HStack(spacing: 8) {
            ForEach(OnboardingStep.allCases, id: \.rawValue) { step in
                Capsule()
                    .fill(step.rawValue <= model.step.rawValue ? NoorTheme.accent : Color.secondary.opacity(0.25))
                    .frame(width: step == model.step ? 28 : 10, height: 6)
            }
        }
        .accessibilityHidden(true)
    }

    private var languageStep: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                Image(systemName: "book.pages.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(NoorTheme.brandGradient)
                Text(L10n.text(.brandName))
                    .font(.largeTitle.bold())
                Text(L10n.text(.settingsPageLanguage))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 12)

            List {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(NoorTheme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.text(.settingsArabic))
                                .font(.headline)
                            Text("العربية")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    ForEach(model.filteredLanguages) { lang in
                        Button {
                            model.selectLanguage(lang.code)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lang.nativeName)
                                        .font(.body)
                                        .foregroundStyle(.primary)
                                    if lang.localizedName != lang.nativeName {
                                        Text(lang.localizedName)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if model.selectedLanguage == lang.code {
                                    Image(systemName: "checkmark")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(NoorTheme.accent)
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $model.languageQuery, prompt: L10n.text(.languageSearch))

            primaryContinueBar {
                model.advance()
            }
        }
    }

    private var countryStep: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                Image(systemName: "globe.asia.australia.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(NoorTheme.brandGradient)
                Text(L10n.text(.profileCountry))
                    .font(.title2.bold())
                Text(L10n.text(.settingsPageStorageNote))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            .padding(.vertical, 12)

            List(model.filteredCountries) { country in
                Button {
                    model.selectedCountry = country.code
                } label: {
                    HStack(spacing: 12) {
                        Text(country.flag)
                            .font(.title3)
                        Text(country.name)
                            .foregroundStyle(.primary)
                        Spacer()
                        if model.selectedCountry == country.code {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(NoorTheme.accent)
                        }
                    }
                }
            }
            .searchable(text: $model.countryQuery, prompt: L10n.text(.profileCountry))

            primaryContinueBar {
                model.advance()
            }
        }
    }

    private var accountStep: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "person.crop.circle.badge.checkmark")
                    .font(.system(size: 56))
                    .foregroundStyle(NoorTheme.brandGradient)

                Text(L10n.text(.authTitle))
                    .font(.title.bold())
                    .multilineTextAlignment(.center)

                Text(L10n.text(.authSubtitle))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            if let error = model.authErrorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Spacer()

            VStack(spacing: 12) {
                Button {
                    Task { await model.signInWithGoogle() }
                } label: {
                    HStack(spacing: 10) {
                        if model.isSigningIn {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "g.circle.fill")
                                .font(.title3)
                        }
                        Text(model.isSigningIn ? L10n.text(.authRedirecting) : L10n.text(.authGoogle))
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(NoorTheme.accent)
                .disabled(model.isSigningIn)

                Button {
                    Task { await model.finish() }
                } label: {
                    Text(L10n.text(.ramadanSkip))
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .disabled(model.isSigningIn)

                Text(L10n.text(.authPrivacy))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    private func primaryContinueBar(action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            Divider()
            Button(action: action) {
                Text(L10n.text(.ramadanContinue))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(NoorTheme.accent)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(.regularMaterial)
    }
}
