import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Screen 7: script, translation and the two helps, with a live preview of 1:1.
struct ReadingStyleStepView: View {
    @Bindable var model: OnboardingViewModel
    @State private var showTranslations = false

    var body: some View {
        OnboardingStepScaffold(
            step: .style,
            title: L10n.text(.onboardingStyleTitle),
            subtitle: L10n.text(.onboardingStyleSubtitle),
            onBack: { model.goBack() }
        ) {
            VStack(spacing: 14) {
                Picker(L10n.text(.onboardingStyleTitle), selection: Binding(
                    get: { model.answers.script },
                    set: { model.setScript($0) }
                )) {
                    Text(L10n.text(.onboardingStyleUthmani)).tag(ArabicScript.uthmani)
                    Text(L10n.text(.onboardingStyleIndopak)).tag(ArabicScript.indopak)
                }
                .pickerStyle(.segmented)

                preview

                Button { showTranslations = true } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(L10n.text(.onboardingStyleTranslation))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(OnboardingTheme.secondary)
                            Text(model.translationLabel)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(OnboardingTheme.ink)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.forward")
                            .foregroundStyle(OnboardingTheme.secondary)
                    }
                    .padding(.vertical, 14)
                    .padding(.horizontal, 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(OnboardingTheme.hairline, lineWidth: 1)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(model.translations.isEmpty)

                OnboardingCard {
                    OnboardingToggleRow(
                        title: L10n.text(.onboardingStyleWordByWord),
                        isOn: Binding(get: { model.answers.showWordByWord }, set: { model.setWordByWord($0) }),
                        showsDivider: true
                    )
                    OnboardingToggleRow(
                        title: L10n.text(.onboardingStyleTransliteration),
                        isOn: Binding(get: { model.answers.showTransliteration }, set: { model.setTransliteration($0) })
                    )
                }
            }
        } footer: {
            Button(L10n.text(.onboardingContinue), action: { model.goNext() })
                .buttonStyle(OnboardingPrimaryButtonStyle())
        }
        .sheet(isPresented: $showTranslations) {
            OnboardingTranslationSheet(model: model)
                .presentationDetents([.medium, .large])
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L10n.text(.onboardingStylePreview).uppercased())
                .font(.system(size: 11, weight: .bold))
                .tracking(0.66)
                .foregroundStyle(OnboardingTheme.accent)

            HStack(alignment: .top, spacing: 6) {
                ForEach(model.previewWords) { word in
                    VStack(spacing: 2) {
                        Text(word.arabic)
                            .font(QuranTypography.arabic(model.answers.script, size: 22))
                            .foregroundStyle(OnboardingTheme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .padding(.bottom, 6)
                        if model.answers.showTransliteration, let t = word.transliteration {
                            Text(t)
                                .font(.system(size: 10.5, weight: .medium).italic())
                                .foregroundStyle(OnboardingTheme.accent)
                        }
                        if model.answers.showWordByWord, let gloss = word.gloss {
                            Text(gloss)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(OnboardingTheme.secondary)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                }
            }
            // The Quran reads right to left whatever the UI language.
            .environment(\.layoutDirection, .rightToLeft)
            .frame(minHeight: 60)
            .animation(.easeOut(duration: 0.2), value: model.answers.showWordByWord)
            .animation(.easeOut(duration: 0.2), value: model.answers.showTransliteration)
            .accessibilityElement(children: .combine)

            if !model.previewTranslation.isEmpty {
                Text(model.previewTranslation)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(OnboardingTheme.ink)
                    .padding(.top, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .top) { OnboardingTheme.hairline.frame(height: 1) }
            }
        }
        .padding(16)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(OnboardingTheme.hairline, lineWidth: 1)
        )
    }
}

/// Translations grouped by language, the reader's language first.
private struct OnboardingTranslationSheet: View {
    @Bindable var model: OnboardingViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(groups) { group in
                    Section(group.name) {
                        ForEach(group.items) { info in
                            Button {
                                model.setTranslation(info.id)
                                dismiss()
                            } label: {
                                HStack {
                                    Text(OnboardingFlow.translationName(info.id))
                                        .foregroundStyle(OnboardingTheme.ink)
                                    Spacer()
                                    if info.id == model.answers.translationId {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(OnboardingTheme.accent)
                                    }
                                }
                            }
                            .accessibilityAddTraits(info.id == model.answers.translationId ? .isSelected : [])
                        }
                    }
                }
            }
            .searchable(text: $query)
            .navigationTitle(L10n.text(.onboardingStyleTranslation))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private struct LanguageGroup: Identifiable {
        let code: String
        let name: String
        let items: [TranslationInfo]
        var id: String { code }
    }

    private var groups: [LanguageGroup] {
        let locale = Locale(identifier: model.answers.language)
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let byLanguage = Dictionary(grouping: model.translations, by: \.languageCode)
        return byLanguage.compactMap { code, items in
            let name = locale.localizedString(forLanguageCode: code)?.capitalized(with: locale) ?? code.uppercased()
            let matching = trimmed.isEmpty || name.localizedCaseInsensitiveContains(trimmed)
                ? items
                : items.filter { OnboardingFlow.translationName($0.id).localizedCaseInsensitiveContains(trimmed) }
            return matching.isEmpty ? nil : LanguageGroup(code: code, name: name, items: matching)
        }
        .sorted { lhs, rhs in
            if lhs.code == model.answers.language { return true }
            if rhs.code == model.answers.language { return false }
            return lhs.name.compare(rhs.name, locale: locale) == .orderedAscending
        }
    }
}
