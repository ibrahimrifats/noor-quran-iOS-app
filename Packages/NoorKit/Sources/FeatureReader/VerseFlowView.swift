import Foundation
import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import Observation
import SwiftUI

/// Full-screen, Apple-HIG vertical-paging Verse Flow ("one ayah per page"):
/// swipe vertically between ayat like short-form cards, jump to any surah or a
/// random ayah, like, bookmark, share, and open verified Tafseer from the 3-dot menu.
public struct VerseFlowView: View {
    @State private var surahNumber: Int
    @State private var activeAyah: Int? = 1
    @State private var readerModel: ReaderViewModel
    @State private var allSurahs: [Surah] = []
    @State private var likedAyat: Set<AyahRef> = []
    @State private var bookmarkedAyat: Set<AyahRef> = []
    @State private var showSurahPicker = false
    @State private var showTranslationPicker = false
    @State private var showSettings = false
    @State private var tafseerAyah: Int?
    @State private var surahSearch = ""

    private let catalog: any SurahCatalog
    private let scripture: any ScriptureReader
    private let translations: any TranslationCatalog
    private let settingsStore: any SettingsStore
    private let wordByWord: (any WordByWordReader)?
    private let tafseerReader: (any TafseerReader)?
    private let bookmarks: any BookmarkStore
    private let likes: any LikeStore
    private let languageCode: String
    private let onOpenListReader: ((Int) -> Void)?
    private let analytics: any AnalyticsTracker
    /// True when shown as a tab: there is nothing to dismiss, and the tab bar
    /// owns the bottom edge, so the pager must stay above it.
    private let embeddedInTab: Bool
    @Environment(\.dismiss) private var dismiss

    public init(
        initialSurah: Int = 1,
        catalog: any SurahCatalog,
        scripture: any ScriptureReader,
        translations: any TranslationCatalog,
        settings: any SettingsStore,
        wordByWord: (any WordByWordReader)? = nil,
        tafseer: (any TafseerReader)? = nil,
        bookmarks: any BookmarkStore = InMemoryBookmarkStore(),
        likes: any LikeStore = InMemoryLikeStore(),
        languageCode: String = "en",
        embeddedInTab: Bool = false,
        analytics: any AnalyticsTracker = NoAnalyticsTracker(),
        onOpenListReader: ((Int) -> Void)? = nil
    ) {
        _surahNumber = State(initialValue: initialSurah)
        _readerModel = State(initialValue: ReaderViewModel(
            surah: initialSurah,
            catalog: catalog,
            reader: scripture,
            translations: translations,
            languageCode: languageCode,
            settings: settings,
            wordByWord: wordByWord,
            analytics: analytics
        ))
        self.catalog = catalog
        self.scripture = scripture
        self.translations = translations
        self.settingsStore = settings
        self.wordByWord = wordByWord
        self.tafseerReader = tafseer
        self.bookmarks = bookmarks
        self.likes = likes
        self.languageCode = languageCode
        self.onOpenListReader = onOpenListReader
        self.embeddedInTab = embeddedInTab
        self.analytics = analytics
    }

    public var body: some View {
        ZStack {
            ambientBackground

            switch readerModel.state {
            case .loading:
                ProgressView()
                    .scaleEffect(1.1)
            case let .ready(surah, text, credit):
                ZStack {
                    verticalPager(surah: surah, text: text, credit: credit)
                    leadingScrubber(total: text.ayat.count)
                    topFloatingBar(surah: surah)
                }
            case .unavailable:
                ContentUnavailableView {
                    Label(L10n.text(.offlineTitle), systemImage: "wifi.slash")
                } description: {
                    Text(L10n.text(.offlineReader))
                } actions: {
                    Button(L10n.text(.tafseerRetry)) {
                        Task { await readerModel.load() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(NoorTheme.accent)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showSurahPicker) {
            surahPickerSheet
        }
        .sheet(isPresented: $showTranslationPicker) {
            TranslationPicker(
                model: TranslationPickerModel(
                    catalog: translations,
                    settings: settingsStore,
                    languageCode: languageCode
                )
            )
        }
        .sheet(isPresented: $showSettings) {
            ReaderSettingsSheet(model: readerModel)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: Binding(
            get: { tafseerAyah != nil },
            set: { if !$0 { tafseerAyah = nil } }
        )) {
            if let ayahNum = tafseerAyah,
               let tafseerReader,
               case let .ready(surah, _, _) = readerModel.state {
                TafseerSheet(
                    surah: surah,
                    ayahNumber: ayahNum,
                    languageCode: languageCode,
                    reader: tafseerReader
                )
                .presentationDetents([.medium, .large])
            }
        }
        .task {
            allSurahs = await catalog.list()
            likedAyat = await likes.all()
            await readerModel.load()
        }
        .task {
            for await list in bookmarks.all() {
                bookmarkedAyat = Set(list.map(\.ayah))
            }
        }
    }

    private var ambientBackground: some View {
        ZStack {
            NoorTheme.groupedBackground
                .ignoresSafeArea()
            RadialGradient(
                colors: [NoorTheme.heroTint.opacity(0.85), NoorTheme.pastelA.opacity(0.14), .clear],
                center: .top,
                startRadius: 20,
                endRadius: 460
            )
            .ignoresSafeArea()
        }
    }

    private func verticalPager(surah: Surah, text: SurahText, credit: String) -> some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                ForEach(text.ayat) { ayah in
                    versePage(surah: surah, ayah: ayah, credit: credit)
                        .containerRelativeFrame(.vertical)
                        .id(ayah.number)
                }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $activeAyah)
        .ignoresSafeArea(edges: embeddedInTab ? [] : .bottom)
    }

    private func versePage(surah: Surah, ayah: AyahText, credit: String) -> some View {
        let ref = AyahRef(surah: surah.number, ayah: ayah.number)
        let isLiked = ref.map { likedAyat.contains($0) } ?? false
        let isSaved = ref.map { bookmarkedAyat.contains($0) } ?? false
        let shareBody = shareText(surah: surah, ayah: ayah, credit: credit)

        return ZStack {
            // Centered sacred typography canvas
            VStack(spacing: 22) {
                Spacer(minLength: 90)

                // Subtle Noor geometric emblem pill
                Text("\(surah.number):\(ayah.number)")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(NoorTheme.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(NoorTheme.subtleTint, in: Capsule())

                if readerModel.settings.showArabic {
                    Text(readerModel.arabicDisplayText(for: ayah))
                        .font(QuranTypography.arabic(
                            readerModel.effectiveScript,
                            size: CGFloat(max(26, readerModel.settings.effectiveArabicFontSize))
                        ))
                        .multilineTextAlignment(.center)
                        .lineSpacing(14)
                        .foregroundStyle(.primary)
                        .environment(\.layoutDirection, .rightToLeft)
                        .padding(.horizontal, 28)
                }

                if readerModel.settings.showTransliteration,
                   let translit = readerModel.wordsByAyah[ayah.number]?.joinedTransliteration,
                   !translit.isEmpty {
                    Text(translit)
                        .font(.subheadline.italic())
                        .foregroundStyle(NoorTheme.accent)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                }

                if readerModel.settings.showTranslation, !ayah.translation.isEmpty {
                    Text(ayah.translation)
                        .font(.system(size: CGFloat(max(16, readerModel.settings.effectiveTranslationFontSize)), weight: .regular, design: .serif))
                        .foregroundStyle(.primary.opacity(0.86))
                        .multilineTextAlignment(.center)
                        .lineSpacing(6)
                        .padding(.horizontal, 36)
                }

                Text("\(surah.nameTransliterated) · \(surah.nameArabic)")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                Spacer(minLength: 90)
            }
            .padding(.trailing, 42)
            .padding(.leading, 22)

            // Trailing floating Apple-HIG action rail
            VStack {
                Spacer()
                VStack(spacing: 18) {
                    // Like
                    Button {
                        guard let ref else { return }
                        Task {
                            let nowLiked = await likes.toggle(ref)
                            if nowLiked { likedAyat.insert(ref) } else { likedAyat.remove(ref) }
                            if nowLiked { analytics.log(.verseLike(surah: ref.surah)) }
                        }
                    } label: {
                        actionGlyph(
                            systemName: isLiked ? "heart.fill" : "heart",
                            tint: isLiked ? NoorTheme.bad : NoorTheme.text
                        )
                    }
                    .sensoryFeedback(.impact(weight: .light), trigger: isLiked)

                    // Save / Bookmark
                    Button {
                        guard let ref else { return }
                        if !isSaved { analytics.log(.verseBookmark(surah: ref.surah)) }
                        Task { try? await bookmarks.toggle(ref) }
                    } label: {
                        actionGlyph(
                            systemName: isSaved ? "bookmark.fill" : "bookmark",
                            tint: isSaved ? NoorTheme.accent : .primary
                        )
                    }
                    .sensoryFeedback(.impact(weight: .light), trigger: isSaved)

                    // Share
                    ShareLink(item: shareBody) {
                        actionGlyph(systemName: "paperplane", tint: .primary)
                    }
                    // ShareLink has no action hook; a simultaneous tap counts the open of the share sheet.
                    .simultaneousGesture(TapGesture().onEnded {
                        if let ref { analytics.log(.verseShare(surah: ref.surah)) }
                    })

                    // 3-dot Menu (Tafseer, Reader Settings, List View)
                    Menu {
                        if tafseerReader != nil {
                            Button {
                                tafseerAyah = ayah.number
                                readerModel.tafseerOpened()
                            } label: {
                                Label(L10n.text(.tafseerOpen), systemImage: "book.closed")
                            }
                        }
                        Button {
                            showSettings = true
                        } label: {
                            Label(L10n.text(.readerSettings), systemImage: "gearshape")
                        }
                        if let onOpenListReader {
                            Button {
                                dismiss()
                                onOpenListReader(surah.number)
                            } label: {
                                Label(L10n.text(.readerViewsList), systemImage: "list.bullet")
                            }
                        }
                    } label: {
                        actionGlyph(systemName: "ellipsis", tint: .primary)
                    }
                }
                .padding(.trailing, 14)
                .padding(.bottom, 44)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private func actionGlyph(systemName: String, tint: Color) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 19, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: 44, height: 44)
            .background(.ultraThinMaterial, in: Circle())
            .overlay(Circle().strokeBorder(.primary.opacity(0.08), lineWidth: 0.5))
    }

    private func topFloatingBar(surah: Surah) -> some View {
        VStack {
            HStack(spacing: 8) {
                if !embeddedInTab {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.backward")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 36, height: 36)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }

                Button {
                    jumpToRandomAyah()
                } label: {
                    Image(systemName: "die.face.5")
                        .font(.subheadline.weight(.medium))
                        .frame(width: 36, height: 36)
                        .background(.ultraThinMaterial, in: Circle())
                }

                Button {
                    showTranslationPicker = true
                } label: {
                    Text((readerModel.currentTranslation?.languageCode ?? languageCode).uppercased())
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(.ultraThinMaterial, in: Capsule())
                }

                Spacer()

                Button {
                    showSurahPicker = true
                } label: {
                    HStack(spacing: 4) {
                        Text("\(surah.nameTransliterated) \(activeAyah ?? 1)")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.caption2.weight(.semibold))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 36)
                    .background(.ultraThinMaterial, in: Capsule())
                }
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Spacer()
        }
    }

    private func leadingScrubber(total: Int) -> some View {
        let current = activeAyah ?? 1
        let maxTicks = min(total, 28)
        let activeTick = maxTicks > 1 && total > 1
            ? Int(round(Double(current - 1) / Double(total - 1) * Double(maxTicks - 1)))
            : 0

        return HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("1")
                    .font(.system(size: 9, weight: .medium).monospacedDigit())
                    .foregroundStyle(.tertiary)
                ForEach(0..<maxTicks, id: \.self) { index in
                    HStack(spacing: 4) {
                        Capsule()
                            .fill(index == activeTick ? NoorTheme.accent : Color.secondary.opacity(0.28))
                            .frame(width: index == activeTick ? 4 : 2, height: index == activeTick ? 16 : 6)
                        if index == activeTick {
                            Text("\(current)")
                                .font(.system(size: 10, weight: .bold).monospacedDigit())
                                .foregroundStyle(NoorTheme.accent)
                        }
                    }
                }
                Text("\(total)")
                    .font(.system(size: 9, weight: .medium).monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
            .padding(.leading, 8)
            Spacer()
        }
        .allowsHitTesting(false)
    }

    private var surahPickerSheet: some View {
        NavigationStack {
            let filtered = allSurahs.filter { s in
                let q = surahSearch.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !q.isEmpty else { return true }
                if let n = Int(q), s.number == n { return true }
                return s.nameTransliterated.localizedCaseInsensitiveContains(q)
                    || s.nameTranslated.localizedCaseInsensitiveContains(q)
                    || s.nameArabic.contains(q)
            }
            List(filtered) { surah in
                Button {
                    showSurahPicker = false
                    switchSurah(to: surah.number, ayah: 1)
                } label: {
                    HStack {
                        Text("\(surah.number).")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(surah.nameTransliterated)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(surah.nameArabic)
                            .font(QuranTypography.arabic(.uthmani, size: 18))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(L10n.text(.surahsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $surahSearch, prompt: L10n.text(.surahsTitle))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text(.settingsClose)) { showSurahPicker = false }
                }
            }
        }
        .tint(NoorTheme.accent)
    }

    private func switchSurah(to number: Int, ayah: Int) {
        surahNumber = number
        activeAyah = ayah
        readerModel = ReaderViewModel(
            surah: number,
            catalog: catalog,
            reader: scripture,
            translations: translations,
            languageCode: languageCode,
            settings: settingsStore,
            wordByWord: wordByWord,
            analytics: analytics
        )
        Task { await readerModel.load() }
    }

    private func jumpToRandomAyah() {
        guard let picked = allSurahs.randomElement() else { return }
        analytics.log(.verseRandom)
        let randomAyah = Int.random(in: 1...max(1, picked.ayahCount))
        switchSurah(to: picked.number, ayah: randomAyah)
    }

    private func shareText(surah: Surah, ayah: AyahText, credit: String) -> String {
        """
        \(ayah.arabic)

        \(ayah.translation)

        — \(surah.nameTransliterated) (\(surah.number):\(ayah.number))
        \(credit)
        """
    }
}
