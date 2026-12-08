import NoorModel

/// Per-language defaults, the same as the web (apps/web/src/lib/reader/arabic-script.ts
/// and src/config/languages.ts).
public enum LocaleDefaults {
    /// South Asian readers grew up with the IndoPak script.
    private static let indopakLanguages: Set<String> = ["bn", "ur", "hi", "as", "pa"]
    private static let rightToLeftLanguages: Set<String> = ["ar", "ckb", "ps", "fa", "ur", "ug"]

    public static func arabicScript(for languageCode: String) -> ArabicScript {
        indopakLanguages.contains(languageCode) ? .indopak : .uthmani
    }

    public static func isRightToLeft(_ languageCode: String) -> Bool {
        rightToLeftLanguages.contains(languageCode)
    }
}
