import NoorDesign
import NoorModel
import SwiftUI

/// Renders a single ayah following Apple HIG: clean spacing, subtle ayah badge,
/// right-aligned Quran typography, optional word-by-word grid, transliteration,
/// translation, and plain-text footnotes (INVARIANTS: never HTML).
public struct AyahRow: View {
    public let surahNumber: Int
    public let ayah: AyahText
    public let arabicText: String
    public let arabicWords: [String]
    public let ayahWords: AyahWords?
    public let settings: ReaderSettings
    public let script: ArabicScript

    public init(
        surahNumber: Int,
        ayah: AyahText,
        arabicText: String,
        arabicWords: [String],
        ayahWords: AyahWords?,
        settings: ReaderSettings,
        script: ArabicScript
    ) {
        self.surahNumber = surahNumber
        self.ayah = ayah
        self.arabicText = arabicText
        self.arabicWords = arabicWords
        self.ayahWords = ayahWords
        self.settings = settings
        self.script = script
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
            }

            if settings.showArabic {
                if settings.showWordByWord, let ayahWords, !arabicWords.isEmpty {
                    WordGrid(
                        words: buildWordItems(ayahWords: ayahWords),
                        script: script,
                        arabicFontSize: CGFloat(settings.effectiveArabicFontSize),
                        showTransliteration: settings.showTransliteration,
                        showGloss: true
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
                    .foregroundStyle(.secondary)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(NoorTheme.groupedBackground, in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(.vertical, 12)
    }

    private func buildWordItems(ayahWords: AyahWords) -> [WordItem] {
        arabicWords.enumerated().map { index, word in
            let translit = index < ayahWords.transliterations.count ? ayahWords.transliterations[index] : nil
            let gloss = index < ayahWords.glosses.count ? ayahWords.glosses[index] : nil
            return WordItem(index: index, arabic: word, transliteration: translit, gloss: gloss)
        }
    }
}
