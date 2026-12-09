import NoorDesign
import NoorI18n
import SwiftUI

/// Screen 2: the seven UI languages, each named in itself.
struct LanguageStepView: View {
    @Bindable var model: OnboardingViewModel

    var body: some View {
        OnboardingStepScaffold(
            step: .language,
            title: L10n.text(.onboardingLanguageTitle),
            subtitle: L10n.text(.onboardingLanguageSubtitle),
            onBack: { model.goBack() }
        ) {
            LazyVStack(spacing: 0) {
                let options = model.languages
                ForEach(options) { option in
                    OnboardingListRow(
                        title: option.nativeName,
                        detail: option.nativeName == option.localizedName ? nil : option.localizedName,
                        isSelected: option.code == model.answers.language,
                        showsDivider: option.id != options.last?.id,
                        action: { Task { await model.selectLanguage(option.code) } }
                    ) {
                        EmptyView()
                    }
                    // Each name reads in its own language and direction.
                    .environment(\.locale, Locale(identifier: option.code))
                }
            }
        } footer: {
            Button(L10n.text(.onboardingContinue), action: { model.goNext() })
                .buttonStyle(OnboardingPrimaryButtonStyle())
        }
    }
}

/// Screen 3: country, with the device's region first and a search field.
struct CountryStepView: View {
    @Bindable var model: OnboardingViewModel

    var body: some View {
        OnboardingStepScaffold(
            step: .country,
            title: L10n.text(.onboardingCountryTitle),
            subtitle: L10n.text(.onboardingCountrySubtitle),
            onBack: { model.goBack() }
        ) {
            VStack(spacing: 0) {
                searchField
                if let detected = model.detectedCountry, model.countryQuery.isEmpty {
                    OnboardingSectionLabel(text: L10n.text(.onboardingCountryDetected))
                    row(code: detected, name: model.countryName(detected), divider: false)
                }
                OnboardingSectionLabel(text: L10n.text(.onboardingCountryAll))
                // Lazy: about 250 rows, built only as they scroll in.
                LazyVStack(spacing: 0) {
                    ForEach(model.countries) { country in
                        row(code: country.code, name: country.name, divider: true)
                    }
                }
            }
        } footer: {
            Button(L10n.text(.onboardingContinue), action: { model.goNext() })
                .buttonStyle(OnboardingPrimaryButtonStyle())
                .disabled(model.answers.country.isEmpty)
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(OnboardingTheme.secondary)
            TextField(L10n.text(.onboardingCountrySearch), text: $model.countryQuery)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(OnboardingTheme.ink)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .background(OnboardingTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func row(code: String, name: String, divider: Bool) -> some View {
        let selected = model.answers.country == code
        return OnboardingListRow(
            title: name,
            isSelected: selected,
            showsDivider: divider,
            action: { model.answers.country = code }
        ) {
            Text(OnboardingFlow.flag(code))
                .font(.system(size: 22))
                .frame(width: 42, height: 42)
                .background(selected ? OnboardingTheme.background : OnboardingTheme.surface,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
        }
    }
}
