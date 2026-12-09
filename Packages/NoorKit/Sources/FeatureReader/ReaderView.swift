import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// The core Quran reading screen (Tasks 003, 005, 006, 007).
public struct ReaderView: View {
    @State private var model: ReaderViewModel
    @State private var showSettings = false
    private let onNavigateSurah: ((Int) -> Void)?

    public init(model: ReaderViewModel, onNavigateSurah: ((Int) -> Void)? = nil) {
        _model = State(initialValue: model)
        self.onNavigateSurah = onNavigateSurah
    }

    public var body: some View {
        Group {
            switch model.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .ready(surah, text, credit):
                surahContent(surah: surah, text: text, credit: credit)
            case .unavailable:
                ContentUnavailableView {
                    Label(L10n.text(.offlineTitle), systemImage: "wifi.slash")
                } description: {
                    Text(L10n.text(.offlineReader))
                } actions: {
                    Button(L10n.text(.tafseerRetry)) {
                        Task { await model.load() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(NoorTheme.accent)
                }
            }
        }
        .background(NoorTheme.groupedBackground)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "textformat.size")
                }
                .accessibilityLabel(L10n.text(.readerSettings))
            }
        }
        .sheet(isPresented: $showSettings) {
            ReaderSettingsSheet(model: model)
                .presentationDetents([.medium, .large])
        }
        .task(id: model.surahNumber) {
            await model.load()
        }
    }

    private func surahContent(surah: Surah, text: SurahText, credit: String) -> some View {
        List {
            Section {
                surahBanner(surah: surah)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
            }

            Section {
                ForEach(text.ayat) { ayah in
                    AyahRow(
                        surahNumber: surah.number,
                        ayah: ayah,
                        arabicText: model.arabicDisplayText(for: ayah),
                        arabicWords: model.arabicWords(for: ayah),
                        ayahWords: model.wordsByAyah[ayah.number],
                        settings: model.settings,
                        script: model.effectiveScript
                    )
                }
            }

            Section {
                creditFooter(credit: credit)
                surahNavigationFooter(surah: surah)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(surah.nameTransliterated)
    }

    private func surahBanner(surah: Surah) -> some View {
        VStack(spacing: 8) {
            Text(surah.nameArabic)
                .font(QuranTypography.arabic(model.effectiveScript, size: 34))
                .foregroundStyle(.primary)

            Text(surah.nameTransliterated)
                .font(.title3.bold())

            Text(surah.nameTranslated)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                Label("\(surah.ayahCount.formatted()) \(L10n.text(.surahsAyatUnit))", systemImage: "text.alignright")
                Label("\(L10n.text(.surahsJuzPrefix)) \(surah.juz)", systemImage: "bookmark")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .background(NoorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(NoorTheme.accent.opacity(0.18), lineWidth: 1)
        )
    }

    private func creditFooter(credit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L10n.text(.readerTranslationCredit))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            if let url = URL(string: credit) {
                Link(credit, destination: url)
                    .font(.caption)
                    .foregroundStyle(NoorTheme.accent)
            } else {
                Text(credit)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func surahNavigationFooter(surah: Surah) -> some View {
        if let onNavigateSurah {
            HStack {
                if surah.number > 1 {
                    Button {
                        onNavigateSurah(surah.number - 1)
                    } label: {
                        Label(L10n.text(.readerPreviousSurah), systemImage: "chevron.backward")
                    }
                }
                Spacer()
                if surah.number < 114 {
                    Button {
                        onNavigateSurah(surah.number + 1)
                    } label: {
                        HStack(spacing: 4) {
                            Text(L10n.text(.readerNextSurah))
                            Image(systemName: "chevron.forward")
                        }
                    }
                }
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(NoorTheme.accent)
        }
    }
}
