# 003 · Reader screen and navigation from Home

| | |
| --- | --- |
| Status | open |
| Depends on | 001, 002 |
| Module | FeatureReader (new target) |
| Who | Any contributor or agent, following this file exactly |

## Goal
Tap a surah on Home → a reader screen lists its ayat (Arabic + translation) with the translation's credit.

## Why
The core reading experience.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/components/reader/reader-screen.tsx`
- `learn-quran-with-ai/apps/web/src/components/reader/ayah-item.tsx`
- `learn-quran-with-ai/apps/web/src/components/reader/surah-title-banner.tsx`
- `learn-quran-with-ai/apps/web/src/components/reader/ayah-list.tsx`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Uses `ScriptureReader` (task 001) only. Credit: `manifest.json` `sourceUrl` (always shown under the translation, like the web).

## Files
- Packages/NoorKit/Package.swift (new target FeatureReader depending on NoorData, NoorDesign, NoorI18n; add to the NoorKit product; test target FeatureReaderTests)
- Packages/NoorKit/Sources/FeatureReader/ReaderViewModel.swift (`@Observable @MainActor`)
- Packages/NoorKit/Sources/FeatureReader/ReaderView.swift
- Packages/NoorKit/Sources/FeatureReader/AyahRow.swift
- Packages/NoorKit/Sources/FeatureHome/HomeView.swift (rows become NavigationLink(value: surah.number))
- NoorQuran/App/RootView.swift (navigationDestination(for: Int.self) → ReaderView)
- Packages/NoorKit/Tests/FeatureReaderTests/ReaderViewModelTests.swift

## Port / signature (keep it exactly)
```swift
public enum ReaderState: Equatable {
    case loading
    case ready(surah: Surah, text: SurahText, credit: String)
    case unavailable   // offline and never downloaded
}
@Observable @MainActor public final class ReaderViewModel {
    public private(set) var state: ReaderState = .loading
    public init(surah: Int, catalog: any SurahCatalog, reader: any ScriptureReader, translations: any TranslationCatalog, languageCode: String)
    public func load() async
}
```

## Acceptance criteria
- [ ] Opening Al-Fatihah shows 7 ayat; Arabic is right-aligned in the Quran font, translation in the reader's language default.
- [ ] Offline with nothing cached shows the `offline.reader` UI string and a retry, not a crash.
- [ ] Every visible string comes from the generated i18n keys (no literals).
- [ ] Scrolling a 286-ayah surah stays smooth (lazy list, stable keys = ayah number).

## Tests to add
- View model: Loading → Ready with fake ports; Unavailable when the reader throws.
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
