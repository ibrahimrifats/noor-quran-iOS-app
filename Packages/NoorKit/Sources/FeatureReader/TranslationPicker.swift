import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Searchable list of all 77 translations grouped by language (Task 005).
public struct TranslationPicker: View {
    @State private var model: TranslationPickerModel
    @Environment(\.dismiss) private var dismiss

    public init(model: TranslationPickerModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack {
            Group {
                if model.isLoading && model.allTranslations.isEmpty {
                    ProgressView()
                } else if model.groups.isEmpty {
                    ContentUnavailableView(
                        L10n.text(.settingsTranslationEmpty),
                        systemImage: "magnifyingglass"
                    )
                } else {
                    List {
                        ForEach(model.groups) { group in
                            Section(group.languageName) {
                                ForEach(group.translations) { info in
                                    Button {
                                        Task {
                                            await model.select(info)
                                            dismiss()
                                        }
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(TranslationPickerModel.displayName(for: info))
                                                    .foregroundStyle(.primary)
                                                Text(info.sourceURL)
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(1)
                                            }
                                            Spacer()
                                            if model.selectedId == info.id {
                                                Image(systemName: "checkmark")
                                                    .font(.body.weight(.semibold))
                                                    .foregroundStyle(NoorTheme.accent)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(L10n.text(.settingsTranslations))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $model.query, prompt: L10n.text(.settingsTranslationSearch))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text(.settingsClose)) { dismiss() }
                }
            }
            .task { await model.load() }
        }
        .tint(NoorTheme.accent)
    }
}
