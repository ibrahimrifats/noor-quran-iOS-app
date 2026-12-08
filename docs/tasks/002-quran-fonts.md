# 002 · Quran fonts and reading typography

| | |
| --- | --- |
| Status | open |
| Depends on | nothing |
| Module | NoorDesign |
| Who | Any contributor or agent, following this file exactly |

## Goal
Ship the Arabic fonts the web uses and expose reading text styles from the design module.

## Why
Arabic must render with a Quran font (correct marks and ligatures) on every phone, not the system font.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/reader/arabic-script.ts` (INDOPAK_FONT_URL)
- `learn-quran-with-ai/apps/web/public/fonts/ (the font files and their licence files)`
- `learn-quran-with-ai/apps/web/src/lib/reader/reader-settings.ts` (font size ranges: Arabic 20–56, translation 13–26)
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
No network. Fonts are bundled. Copy only fonts whose licence (OFL or similar) is in the web repo; add the licence text next to them.

## Files
- Packages/NoorKit/Sources/NoorDesign/Resources/Fonts/ (font files + licences)
- Packages/NoorKit/Sources/NoorDesign/QuranTypography.swift (new: registers the fonts with CTFontManagerRegisterFontsForURL at first use)
- Packages/NoorKit/Package.swift (add `resources: [.process("Resources")]` to NoorDesign)

## Port / signature (keep it exactly)
```swift
public enum QuranTypography {
    public static func arabic(_ script: ArabicScript, size: CGFloat) -> Font   // Amiri Quran or IndoPak Nastaleeq
    public static func translation(size: CGFloat) -> Font
    public static let arabicSizes: ClosedRange<CGFloat> = 20...56
    public static let translationSizes: ClosedRange<CGFloat> = 13...26
}
```

## Acceptance criteria
- [ ] Arabic text in a preview renders in Amiri Quran (Uthmani) or IndoPak Nastaleeq (IndoPak).
- [ ] Sizes outside the ranges are clamped.
- [ ] Each font's licence ships with it; no font without a licence file in the web repo.

## Tests to add
- Clamping of sizes (unit test).
- The font resources exist and load (unit test that loads each by name).
- Use the existing fakes: `FakeHTTPClient`, `FixedConfig` (NoorDataTests) and `InMemoryFileStore` (NoorStorage).

## Done when
- [ ] `make check` passes.
- [ ] New ports are wired in `NoorQuran/App/AppContainer.swift` only.
- [ ] UI text comes from `NoorI18n` (generated: `L10n.text(.homeTitle)`, keys in `L10nKeys.swift`).
- [ ] This file's Status is set to `done` and the index row is ticked.

## Do not
- Change a port signature given in this task, the data contract or `INVARIANTS.md`. If one seems wrong, stop and ask.
- Edit Quran text or translations, or show AI-generated religious content (INVARIANTS #1, #2).
- Write a user-visible string in code. Add it to the web's `en.json`, then run `make strings`.
- Call the network or the disk from a screen. Screens use ports only.
- Add a dependency that isn't listed here without asking. Pin every version you add.
- Upload anything the privacy page doesn't list (bookmarks, activity, settings, audio stay on the device).
- Add AI attribution anywhere (commits, files, PRs).
