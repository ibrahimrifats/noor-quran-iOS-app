import CoreText
import Foundation
import NoorModel
import os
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
        let clamped = clampedArabicSize(size)
        if let name = resolvedFontName(for: script) {
            return .custom(name, size: clamped)
        }
        return .system(size: clamped, weight: .regular, design: .serif)
    }

    /// The first installed font for a script, or nil for the system serif.
    /// Resolved once per script: `UIFont(name:size:)` is a font-descriptor
    /// match, and a miss costs as much as a hit, so asking it again for every
    /// word on every redraw added up (a long ayah has 100+ words).
    private static let resolvedNames = OSAllocatedUnfairLock<[ArabicScript: String?]>(initialState: [:])

    private static func resolvedFontName(for script: ArabicScript) -> String? {
        if let known = resolvedNames.withLock({ $0[script] }) { return known }
        _ = registerOnce
        let preferredNames: [String] = switch script {
        case .uthmani:
            ["AmiriQuran-Regular", "Amiri-Regular", "GeezaPro"]
        case .indopak:
            ["IndoPakNastaleeq", "AlNile", "GeezaPro"]
        }
        var found: String?
        #if canImport(UIKit)
        found = preferredNames.first { UIFont(name: $0, size: 17) != nil }
        #endif
        resolvedNames.withLock { $0[script] = .some(found) }
        return found
    }

    public static func translation(size: CGFloat) -> Font {
        .system(size: clampedTranslationSize(size), weight: .regular, design: .default)
    }
}
