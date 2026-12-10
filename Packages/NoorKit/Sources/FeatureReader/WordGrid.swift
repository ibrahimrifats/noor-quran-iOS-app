import NoorDesign
import NoorModel
import SwiftUI

/// Right-to-left wrapping flow layout for Arabic words with optional
/// transliteration and word-by-word meaning stacked underneath each word.
public struct WordGrid: View {
    public let words: [WordItem]
    public let script: ArabicScript
    public let arabicFontSize: CGFloat
    public let showTransliteration: Bool
    public let showGloss: Bool

    public init(
        words: [WordItem],
        script: ArabicScript,
        arabicFontSize: CGFloat,
        showTransliteration: Bool,
        showGloss: Bool
    ) {
        self.words = words
        self.script = script
        self.arabicFontSize = arabicFontSize
        self.showTransliteration = showTransliteration
        self.showGloss = showGloss
    }

    public var body: some View {
        let arabicFont = QuranTypography.arabic(script, size: arabicFontSize)  // once per row, not per word
        return RTLWrappingLayout(horizontalSpacing: 10, verticalSpacing: 12) {
            ForEach(words) { item in
                VStack(spacing: 4) {
                    Text(item.arabic)
                        .font(arabicFont)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .fixedSize()

                    if item.isMarked {
                        Capsule()
                            .fill(NoorTheme.warn)
                            .frame(height: 2.5)
                    }

                    if showTransliteration, let translit = item.transliteration, !translit.isEmpty {
                        Text(translit)
                            .font(.caption2)
                            .foregroundStyle(NoorTheme.accent)
                            .lineLimit(1)
                    }

                    if showGloss, let gloss = item.gloss, !gloss.isEmpty {
                        Text(gloss)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: 110)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(
                    (item.isMarked ? NoorTheme.warn.opacity(0.12) : NoorTheme.subtleTint.opacity(0.45)),
                    in: RoundedRectangle(cornerRadius: 8)
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

/// A custom SwiftUI `Layout` that flows subviews right-to-left and wraps onto
/// new lines, matching Arabic reading order regardless of the app's UI locale.
struct RTLWrappingLayout: Layout {
    var horizontalSpacing: CGFloat = 8
    var verticalSpacing: CGFloat = 10

    /// Each word's ideal size, measured once and shared by sizing and placing.
    /// Sizes use `.unspecified`, so they don't depend on the proposal and stay
    /// valid until the subviews change (`updateCache`).
    struct Cache {
        var sizes: [CGSize]
    }

    func makeCache(subviews: Subviews) -> Cache {
        Cache(sizes: subviews.map { $0.sizeThatFits(.unspecified) })
    }

    func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = makeCache(subviews: subviews)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var lineWidth: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var maxLineWidth: CGFloat = 0

        for size in cache.sizes {
            if lineWidth > 0 && lineWidth + horizontalSpacing + size.width > maxWidth {
                totalHeight += lineHeight + verticalSpacing
                maxLineWidth = max(maxLineWidth, lineWidth)
                lineWidth = size.width
                lineHeight = size.height
            } else {
                lineWidth += (lineWidth > 0 ? horizontalSpacing : 0) + size.width
                lineHeight = max(lineHeight, size.height)
            }
        }
        totalHeight += lineHeight
        maxLineWidth = max(maxLineWidth, lineWidth)
        return CGSize(width: proposal.width ?? maxLineWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        var cursorX = bounds.maxX
        var cursorY = bounds.minY
        var lineHeight: CGFloat = 0

        for (subview, size) in zip(subviews, cache.sizes) {
            if cursorX < bounds.maxX && cursorX - horizontalSpacing - size.width < bounds.minX {
                cursorY += lineHeight + verticalSpacing
                cursorX = bounds.maxX
                lineHeight = 0
            }
            let x = (cursorX < bounds.maxX ? cursorX - horizontalSpacing : cursorX) - size.width
            subview.place(at: CGPoint(x: x, y: cursorY), proposal: ProposedViewSize(size))
            cursorX = x
            lineHeight = max(lineHeight, size.height)
        }
    }
}
