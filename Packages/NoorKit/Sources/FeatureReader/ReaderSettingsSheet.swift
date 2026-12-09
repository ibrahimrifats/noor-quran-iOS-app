import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Native Apple-HIG sheet for configuring reading display options in real time.
/// Public so Profile's "Reading text" row opens the same sheet (web: the
/// settings list opens the reader's SettingsSheet).
public struct ReaderSettingsSheet: View {
    let model: ReaderViewModel
    @State private var showTranslationPicker = false
    @Environment(\.dismiss) private var dismiss

    public init(model: ReaderViewModel) {
        self.model = model
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(L10n.text(.settingsContent)) {
                    Toggle(L10n.text(.settingsArabic), isOn: binding(\.showArabic))
                    Toggle(L10n.text(.settingsTranslation), isOn: binding(\.showTranslation))
                    Toggle(L10n.text(.settingsTransliteration), isOn: binding(\.showTransliteration))
                    Toggle(L10n.text(.settingsWordByWord), isOn: binding(\.showWordByWord))
                }

                Section(L10n.text(.settingsTranslations)) {
                    Button {
                        showTranslationPicker = true
                    } label: {
                        HStack {
                            Text(L10n.text(.settingsTranslationChange))
                                .foregroundStyle(.primary)
                            Spacer()
                            if let current = model.currentTranslation {
                                Text(TranslationPickerModel.displayName(for: current))
                                    .foregroundStyle(.secondary)
                            }
                            Image(systemName: "chevron.forward")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    if !model.availableGlossLanguages.isEmpty {
                        Picker(L10n.text(.settingsWordByWordLanguage), selection: glossLanguageBinding) {
                            Text(L10n.text(.settingsWordByWordDefault)).tag(Optional<String>.none)
                            ForEach(model.availableGlossLanguages, id: \.self) { code in
                                Text(Locale.current.localizedString(forLanguageCode: code)?.capitalized ?? code.uppercased())
                                    .tag(Optional(code))
                            }
                        }
                    }
                }

                Section(L10n.text(.settingsFont)) {
                    Picker(L10n.text(.settingsArabicScript), selection: scriptBinding) {
                        Text(L10n.text(.settingsScriptNamesUthmani)).tag(ArabicScript.uthmani)
                        Text(L10n.text(.settingsScriptNamesIndopak)).tag(ArabicScript.indopak)
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L10n.text(.settingsArabicFontSize))
                            Spacer()
                            Text("\(model.settings.effectiveArabicFontSize) pt")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(
                            value: arabicSizeBinding,
                            in: Double(ReaderSettings.arabicSizeRange.lowerBound)...Double(ReaderSettings.arabicSizeRange.upperBound),
                            step: 2
                        )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L10n.text(.settingsTranslationFontSize))
                            Spacer()
                            Text("\(model.settings.effectiveTranslationFontSize) pt")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(
                            value: translationSizeBinding,
                            in: Double(ReaderSettings.translationSizeRange.lowerBound)...Double(ReaderSettings.translationSizeRange.upperBound),
                            step: 1
                        )
                    }
                }

                Section {
                    Button(L10n.text(.settingsReset), role: .destructive) {
                        Task {
                            await model.updateSettings { s in
                                s.showArabic = true
                                s.showTranslation = true
                                s.showTransliteration = false
                                s.showWordByWord = false
                                s.arabicScript = nil
                                s.arabicFontSize = nil
                                s.translationFontSize = nil
                            }
                        }
                    }
                }
            }
            .navigationTitle(L10n.text(.settingsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text(.settingsClose)) { dismiss() }
                }
            }
            .sheet(isPresented: $showTranslationPicker) {
                TranslationPicker(
                    model: TranslationPickerModel(
                        catalog: model.translationCatalog,
                        settings: model.store,
                        languageCode: model.languageCode
                    )
                )
            }
        }
        .tint(NoorTheme.accent)
    }

    private func binding(_ keyPath: WritableKeyPath<ReaderSettings, Bool> & Sendable) -> Binding<Bool> {
        Binding(
            get: { model.settings[keyPath: keyPath] },
            set: { newValue in
                Task { await model.updateSettings { $0[keyPath: keyPath] = newValue } }
            }
        )
    }

    private var scriptBinding: Binding<ArabicScript> {
        Binding(
            get: { model.effectiveScript },
            set: { newScript in
                Task { await model.updateSettings { $0.arabicScript = newScript } }
            }
        )
    }

    private var glossLanguageBinding: Binding<String?> {
        let lang = model.languageCode
        return Binding(
            get: { model.settings.wordByWordLanguage(for: lang) },
            set: { newCode in
                Task {
                    await model.updateSettings { s in
                        if let newCode {
                            s.wordByWordByLanguage[lang] = newCode
                        } else {
                            s.wordByWordByLanguage.removeValue(forKey: lang)
                        }
                    }
                }
            }
        )
    }

    private var arabicSizeBinding: Binding<Double> {
        Binding(
            get: { Double(model.settings.effectiveArabicFontSize) },
            set: { newSize in
                let size = Int(newSize.rounded())
                Task { await model.updateSettings { $0.arabicFontSize = size } }
            }
        )
    }

    private var translationSizeBinding: Binding<Double> {
        Binding(
            get: { Double(model.settings.effectiveTranslationFontSize) },
            set: { newSize in
                let size = Int(newSize.rounded())
                Task { await model.updateSettings { $0.translationFontSize = size } }
            }
        )
    }
}
