import CoreGraphics
import NoorDesign
import NoorModel
import Testing

struct QuranTypographyTests {
    @Test func clampsArabicFontSizes() {
        #expect(QuranTypography.clampedArabicSize(10) == 20)
        #expect(QuranTypography.clampedArabicSize(24) == 24)
        #expect(QuranTypography.clampedArabicSize(90) == 56)
    }

    @Test func clampsTranslationFontSizes() {
        #expect(QuranTypography.clampedTranslationSize(8) == 13)
        #expect(QuranTypography.clampedTranslationSize(16) == 16)
        #expect(QuranTypography.clampedTranslationSize(40) == 26)
    }

    @Test func buildsFontsForBothScripts() {
        _ = QuranTypography.arabic(.uthmani, size: 28)
        _ = QuranTypography.arabic(.indopak, size: 28)
        _ = QuranTypography.translation(size: 15)
    }
}
