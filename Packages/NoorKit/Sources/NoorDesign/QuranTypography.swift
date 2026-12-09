import CoreText
import Foundation
import NoorModel
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Quran reading typography and clamped font-size ranges, matching the web
/// reader (`apps/web/src/lib/reader/reader-settings.ts`).
///
/// Registers any bundled `.ttf` / `.otf` Quran fonts with CoreText on first use
/// and falls back cleanly to iOS's built-in Arabic serif (`GeezaPro`) when a
/// custom font file is not installed in the bundle.
public enum QuranTypography {
    public static let arabicSizes: ClosedRange<CGFloat> = 20...56
    public static let translationSizes: ClosedRange<CGFloat> = 13...26

    private static let registerOnce: Void = {
        guard let fontsDir = Bundle.module.resourceURL?.appendingPathComponent("Fonts", isDirectory: true),
              let files = try? FileManager.default.contentsOfDirectory(
                at: fontsDir,
                includingPropertiesForKeys: nil
              ) else {
            return
        }
        for url in files where ["ttf", "otf"].contains(url.pathExtension.lowercased()) {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()

    public static func clampedArabicSize(_ size: CGFloat) -> CGFloat {
        min(max(size, arabicSizes.lowerBound), arabicSizes.upperBound)
    }

    public static func clampedTranslationSize(_ size: CGFloat) -> CGFloat {
        min(max(size, translationSizes.lowerBound), translationSizes.upperBound)
    }

    public static func arabic(_ script: ArabicScript, size: CGFloat) -> Font {
        _ = registerOnce
        let clamped = clampedArabicSize(size)
        let preferredNames: [String] = switch script {
        case .uthmani:
            ["AmiriQuran-Regular", "Amiri-Regular", "GeezaPro"]
        case .indopak:
            ["IndoPakNastaleeq", "AlNile", "GeezaPro"]
        }
        #if canImport(UIKit)
        for name in preferredNames where UIFont(name: name, size: clamped) != nil {
            return .custom(name, size: clamped)
        }
        #endif
        return .system(size: clamped, weight: .regular, design: .serif)
    }

    public static func translation(size: CGFloat) -> Font {
        .system(size: clampedTranslationSize(size), weight: .regular, design: .default)
    }
}
