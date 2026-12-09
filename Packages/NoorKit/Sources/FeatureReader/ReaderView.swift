import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import NoorRecitation
import SwiftUI

/// The core Quran reading screen with Read, Read with AI, and Memorize modes.
public struct ReaderView: View {
    @State private var model: ReaderViewModel
    @State private var mode: ReaderMode
    @State private var practice: PracticeController
    @State private var revealedAyat: Set<Int> = []
    @State private var showSettings = false
    @State private var tafseerAyah: Int?
    private let tafseerReader: (any TafseerReader)?
    private let onNavigateSurah: ((Int) -> Void)?
    private let onOpenFlow: ((Int) -> Void)?

    public init(
        model: ReaderViewModel,
        initialMode: ReaderMode = .read,
        pronunciation: any PronunciationEngine = MockPronunciationEngine(),
        activity: (any ActivityStore)? = nil,
        tafseer: (any TafseerReader)? = nil,
        onNavigateSurah: ((Int) -> Void)? = nil,
        onOpenFlow: ((Int) -> Void)? = nil
    ) {
        _model = State(initialValue: model)
        _mode = State(initialValue: initialMode)
        _practice = State(initialValue: PracticeController(engine: pronunciation, activity: activity))
        self.tafseerReader = tafseer
        self.onNavigateSurah = onNavigateSurah
        self.onOpenFlow = onOpenFlow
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
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let onOpenFlow {
                    Button {
                        onOpenFlow(model.surahNumber)
                    } label: {
                        Image(systemName: "rectangle.stack.fill")
                    }
                    .accessibilityLabel(L10n.text(.readerViewsFlow))
                }
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel(L10n.text(.readerSettings))
            }
        }
        .sheet(isPresented: $showSettings) {
            ReaderSettingsSheet(model: model)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: Binding(
            get: { tafseerAyah != nil },
            set: { if !$0 { tafseerAyah = nil } }
        )) {
            if let ayahNum = tafseerAyah,
               let tafseerReader,
               case let .ready(surah, _, _) = model.state {
                TafseerSheet(
                    surah: surah,
                    ayahNumber: ayahNum,
                    languageCode: model.languageCode,
                    reader: tafseerReader
                )
                .presentationDetents([.medium, .large])
            }
        }
        .task(id: model.surahNumber) {
            await model.load()
        }
        // Leaving the reader mid-take must stop the microphone at once, not at
        // the end-of-silence timer.
        .onDisappear {
            practice.reset()
        }
        .onChange(of: mode) { _, newMode in
            // Each mode starts its own take; never carry one across modes.
            practice.reset()
            if newMode == .memorize {
                revealedAyat.removeAll()
            }
        }
    }

    private func surahContent(surah: Surah, text: SurahText, credit: String) -> some View {
        let allNumbers = text.ayat.map(\.number)
        let allRevealed = !allNumbers.isEmpty && revealedAyat.count >= allNumbers.count

        return List {
            Section {
                Picker(L10n.text(.readerModeLabel), selection: $mode) {
                    Text(L10n.text(.readerModesRead)).tag(ReaderMode.read)
                    Text(L10n.text(.readerModesAi)).tag(ReaderMode.ai)
                    Text(L10n.text(.readerModesMemorize)).tag(ReaderMode.memorize)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))

                Picker(L10n.text(.settingsContent), selection: Binding(
                    get: { model.settings.showTranslation },
                    set: { show in Task { await model.updateSettings { $0.showTranslation = show } } }
                )) {
                    Text("\(L10n.text(.settingsArabic)) + \(L10n.text(.settingsTranslation))").tag(true)
                    Text(L10n.text(.settingsArabic)).tag(false)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 8, trailing: 0))

                surahBanner(surah: surah)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 8, trailing: 0))
            }

            Section {
                ForEach(text.ayat) { ayah in
                    let isMasked = mode == .memorize && !revealedAyat.contains(ayah.number)
                    AyahRow(
                        surahNumber: surah.number,
                        ayah: ayah,
                        arabicText: model.arabicDisplayText(for: ayah),
                        arabicWords: model.settings.showWordByWord ? model.arabicWords(for: ayah) : [],
                        ayahWords: model.wordsByAyah[ayah.number],
                        settings: model.settings,
                        script: model.effectiveScript,
                        isMasked: isMasked,
                        onTogglePeek: mode == .memorize ? {
                            if revealedAyat.contains(ayah.number) {
                                revealedAyat.remove(ayah.number)
                            } else {
                                revealedAyat.insert(ayah.number)
                            }
                        } : nil,
                        onOpenTafseer: tafseerReader != nil ? {
                            tafseerAyah = ayah.number
                        } : nil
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
        .safeAreaInset(edge: .bottom) {
            if mode == .ai || mode == .memorize {
                MicDockView(
                    mode: mode,
                    controller: practice,
                    surahNumber: surah.number,
                    ayahNumbers: allNumbers,
                    allRevealed: allRevealed,
                    onToggleRevealAll: {
                        if allRevealed {
                            revealedAyat.removeAll()
                        } else {
                            revealedAyat = Set(allNumbers)
                        }
                    }
                )
            }
        }
    }

    private func surahBanner(surah: Surah) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(NoorTheme.subtleTint)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(NoorTheme.gold, lineWidth: 1.4)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(NoorTheme.gold.opacity(0.45), lineWidth: 0.7)
                        .padding(4)
                )

            Text("سورة \(surah.nameArabic)")
                .font(QuranTypography.arabic(model.effectiveScript, size: 26))
                .foregroundStyle(NoorTheme.gold)
                .padding(.horizontal, 28)
                .padding(.vertical, 8)
                .background(NoorTheme.cardBackground, in: Capsule())
                .overlay(Capsule().strokeBorder(NoorTheme.gold, lineWidth: 1))
                .padding(.vertical, 10)
        }
        .frame(maxWidth: .infinity)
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
