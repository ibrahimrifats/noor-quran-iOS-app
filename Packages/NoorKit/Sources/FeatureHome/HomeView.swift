import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

public struct HomeView: View {
    @State private var model: HomeViewModel

    public init(model: HomeViewModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        List {
            Section {
                header
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))

                Picker(L10n.text(.surahsFilterLabel), selection: $model.filter) {
                    Text(L10n.text(.surahsFiltersAll)).tag(SurahFilter.all)
                    Text(L10n.text(.surahsFiltersMeccan)).tag(SurahFilter.meccan)
                    Text(L10n.text(.surahsFiltersMedinan)).tag(SurahFilter.medinan)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
            }

            Section {
                if model.filteredSurahs.isEmpty && !model.surahs.isEmpty {
                    ContentUnavailableView(
                        L10n.text(.surahsEmptyTitle),
                        systemImage: "magnifyingglass",
                        description: Text(L10n.text(.surahsEmptyBody))
                    )
                } else {
                    ForEach(model.filteredSurahs) { surah in
                        NavigationLink(value: surah.number) {
                            SurahRow(surah: surah)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L10n.text(.brandName))
        .searchable(text: $model.searchQuery, prompt: L10n.text(.surahsTitle))
        .task { await model.load() }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text(L10n.text(.brandTagline))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

private struct SurahRow: View {
    let surah: Surah

    var body: some View {
        HStack(spacing: 14) {
            Text(surah.number, format: .number)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(NoorTheme.accent)
                .frame(width: 34, height: 34)
                .background(NoorTheme.subtleTint, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(surah.nameTransliterated)
                    .font(.headline)
                HStack(spacing: 6) {
                    Text(surah.nameTranslated)
                    Text("·")
                    Text("\(surah.ayahCount.formatted()) \(L10n.text(.surahsAyatUnit))")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            Spacer()

            Text(surah.nameArabic)
                .font(QuranTypography.arabic(.uthmani, size: 22))
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 4)
    }
}
