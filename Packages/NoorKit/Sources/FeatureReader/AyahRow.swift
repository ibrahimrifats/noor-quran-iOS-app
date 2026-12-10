import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Renders a single ayah following Apple HIG: clean spacing, subtle ayah badge,
/// right-aligned Quran typography, optional word-by-word grid, transliteration,
/// translation, plain-text footnotes, and Memorize mode Peek/Hide.
public struct AyahRow: View {
    public let surahNumber: Int
    public let ayah: AyahText
    public let arabicText: String
    public let arabicWords: [String]
    public let ayahWords: AyahWords?
    public let settings: ReaderSettings
    public let script: ArabicScript
    public let isMasked: Bool
    public let isFocused: Bool
    public let markedWords: Set<Int>
    public let onTogglePeek: (() -> Void)?
    public let onOpenTafseer: (() -> Void)?
    public let onFocus: (() -> Void)?

    public init(
        surahNumber: Int,
        ayah: AyahText,
        arabicText: String,
        arabicWords: [String],
        ayahWords: AyahWords?,
        settings: ReaderSettings,
        script: ArabicScript,
        isMasked: Bool = false,
        isFocused: Bool = false,
        markedWords: Set<Int> = [],
        onTogglePeek: (() -> Void)? = nil,
        onOpenTafseer: (() -> Void)? = nil,
        onFocus: (() -> Void)? = nil
    ) {
        self.surahNumber = surahNumber
        self.ayah = ayah
        self.arabicText = arabicText
        self.arabicWords = arabicWords
        self.ayahWords = ayahWords
        self.settings = settings
        self.script = script
        self.isMasked = isMasked
        self.isFocused = isFocused
        self.markedWords = markedWords
        self.onTogglePeek = onTogglePeek
        self.onOpenTafseer = onOpenTafseer
        self.onFocus = onFocus
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("\(surahNumber):\(ayah.number)")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(NoorTheme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(NoorTheme.subtleTint, in: Capsule())
                Spacer()
                if let onTogglePeek {
                    Button(action: onTogglePeek) {
                        Label(
                            isMasked ? L10n.text(.readerPeek) : L10n.text(.readerHide),
                            systemImage: isMasked ? "eye" : "eye.slash"
                        )
                        .font(.caption.weight(.medium))
                        .foregroundStyle(NoorTheme.accent)
                    }
                    .buttonStyle(.plain)
                }
            }

            if settings.showArabic {
                let useWordGrid = !arabicWords.isEmpty && ((settings.showWordByWord && ayahWords != nil) || !markedWords.isEmpty)
                Group {
                    if useWordGrid {
                        WordGrid(
                            words: buildWordItems(ayahWords: settings.showWordByWord ? ayahWords : nil),
                            script: script,
                            arabicFontSize: CGFloat(settings.effectiveArabicFontSize),
                            showTransliteration: settings.showWordByWord && settings.showTransliteration,
                            showGloss: settings.showWordByWord
                        )
                    } else {
                        Text(arabicText)
                            .font(QuranTypography.arabic(script, size: CGFloat(settings.effectiveArabicFontSize)))
                            .multilineTextAlignment(.trailing)
                            .lineSpacing(12)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                }
                .blur(radius: isMasked ? 12 : 0)
                .opacity(isMasked ? 0.35 : 1)
                .animation(.easeInOut(duration: 0.2), value: isMasked)
                .onTapGesture {
                    if let onTogglePeek {
                        onTogglePeek()
                    } else {
                        onFocus?()
                    }
                }
            }

            if settings.showTransliteration, !settings.showWordByWord,
               let translit = ayahWords?.joinedTransliteration, !translit.isEmpty {
                Text(translit)
                    .font(.subheadline.italic())
                    .foregroundStyle(NoorTheme.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if settings.showTranslation, !ayah.translation.isEmpty {
                Text(ayah.translation)
                    .font(QuranTypography.translation(size: CGFloat(settings.effectiveTranslationFontSize)))
                    .foregroundStyle(.primary.opacity(0.9))
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if settings.showTranslation, let footnotes = ayah.footnotes, !footnotes.isEmpty {
                Text(footnotes)
                    .font(.caption)
                    .foregroundStyle(NoorTheme.muted)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(NoorTheme.groupedBackground, in: RoundedRectangle(cornerRadius: 8))
            }

            if let onOpenTafseer {
                HStack(spacing: 16) {
                    Button(action: onOpenTafseer) {
                        Label(L10n.text(.tafseerTitle), systemImage: "book")
                    }
                    Spacer()
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(NoorTheme.muted)
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, isFocused ? 10 : 0)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(isFocused ? NoorTheme.accent : Color.clear, lineWidth: 1.5)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onFocus?()
        }
    }

    private func buildWordItems(ayahWords: AyahWords?) -> [WordItem] {
        arabicWords.enumerated().map { index, word in
            let translit = ayahWords.flatMap { index < $0.transliterations.count ? $0.transliterations[index] : nil }
            let gloss = ayahWords.flatMap { index < $0.glosses.count ? $0.glosses[index] : nil }
            return WordItem(
                index: index,
                arabic: word,
                transliteration: translit,
                gloss: gloss,
                isMarked: markedWords.contains(index)
            )
        }
    }
}
