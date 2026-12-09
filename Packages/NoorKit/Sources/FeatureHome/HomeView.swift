import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

public struct HomeView: View {
    @State private var model: HomeViewModel
    @State private var showRamadanPill = true
    private let onOpenRamadan: (() -> Void)?
    private let onOpenFlow: ((Int) -> Void)?
    private let onOpenReader: ((ReaderDestination) -> Void)?

    public init(
        model: HomeViewModel,
        onOpenRamadan: (() -> Void)? = nil,
        onOpenFlow: ((Int) -> Void)? = nil,
        onOpenReader: ((ReaderDestination) -> Void)? = nil
    ) {
        _model = State(initialValue: model)
        self.onOpenRamadan = onOpenRamadan
        self.onOpenFlow = onOpenFlow
        self.onOpenReader = onOpenReader
    }

    public var body: some View {
        List {
            Section {
                if showRamadanPill, let onOpenRamadan {
                    RamadanFloatingPill(
                        title: L10n.text(.ramadanTitle),
                        subtitle: L10n.text(.ramadanPrepare),
                        ctaTitle: L10n.text(.ramadanStart),
                        progress: 0.14,
                        onTapCTA: onOpenRamadan,
                        onDismiss: {
                            withAnimation(.snappy) { showRamadanPill = false }
                        }
                    )
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                }

                Picker(L10n.text(.surahsFilterLabel), selection: $model.filter) {
                    Text(L10n.text(.surahsFiltersAll)).tag(SurahFilter.all)
                    Text(L10n.text(.surahsFiltersMeccan)).tag(SurahFilter.meccan)
                    Text(L10n.text(.surahsFiltersMedinan)).tag(SurahFilter.medinan)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 6, trailing: 0))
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
                        NavigationLink(value: ReaderDestination(surahNumber: surah.number, mode: .read)) {
                            SurahRow(surah: surah)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L10n.text(.brandName))
        .searchable(
            text: $model.searchQuery,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: L10n.text(.surahsTitle)
        )
        .toolbar {
            if let onOpenFlow {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onOpenFlow(1)
                    } label: {
                        Label(L10n.text(.readerViewsFlow), systemImage: "rectangle.stack.fill")
                    }
                }
            }
        }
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
