# 001 · Scripture reader data (Arabic + translation)

| | |
| --- | --- |
| Status | open |
| Depends on | nothing |
| Module | NoorData |
| Who | Any contributor or agent, following this file exactly |

## Goal
Load one surah's Arabic (Uthmani) text with one translation, offline first.

## Why
Every reading screen needs it. It is the web's `ScriptureReader` + `TranslationSource` ports.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/data/ports/quran-ports.ts` (ScriptureReader, TranslationSource)
- `learn-quran-with-ai/apps/web/src/data/adapters/quran-scripture-reader.ts`
- `learn-quran-with-ai/apps/web/src/types/translation.ts`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`arabic/{n}.json`, `translations/{id}/{n}.json`, `manifest.json` (mobile-contract.md §2). Fixtures: `arabic/112.json`, `translations/english_saheeh/112.json`, `manifest.json`.

## Files
- Packages/NoorKit/Sources/NoorModel/SurahText.swift (new: `SurahText`, `AyahText`)
- Packages/NoorKit/Sources/NoorData/Ports/ScriptureReader.swift (new)
- Packages/NoorKit/Sources/NoorData/Ports/TranslationCatalog.swift (new)
- Packages/NoorKit/Sources/NoorData/Adapters/StaticScriptureReader.swift (new, uses QuranDataFiles + the Contract DTOs that already exist)
- Packages/NoorKit/Sources/NoorData/Adapters/StaticTranslationCatalog.swift (new)
- NoorQuran/App/AppContainer.swift (2 lines: wire both)
- Packages/NoorKit/Tests/NoorDataTests/StaticScriptureReaderTests.swift (new)

## Port / signature (keep it exactly)
```swift
public protocol ScriptureReader: Sendable {
    /// nil when `surah` is outside 1...114. Falls back to "english_saheeh" when `translationId` has no file.
    func read(surah: Int, translationId: String) async throws -> SurahText?
}

public protocol TranslationCatalog: Sendable {
    /// All translations from manifest.json, in file order.
    func list() async throws -> [TranslationInfo]
    /// The first translation for `languageCode`, else "english_saheeh" (same rule as the web).
    func defaultFor(languageCode: String) async throws -> TranslationInfo
}
```

## Acceptance criteria
- [ ] Surah 112 with `english_saheeh` returns 4 ayat whose Arabic and translation equal the fixture text **byte for byte** (INVARIANTS #1: never edit Quran text).
- [ ] An unknown translation id falls back to `english_saheeh`, and `SurahText.translationId` says which one was used.
- [ ] Footnotes are kept as given (nil/null when absent).
- [ ] Arabic and translation are fetched in parallel.

## Tests to add
- Fake `QuranDataFiles` serving the fixtures: surah 112 is decoded correctly.
- Unknown translation → English fallback.
- Surah 0 and 115 → null/nil without a network call.
- `defaultFor("bn")` returns a Bengali translation; `defaultFor("xx")` returns english_saheeh.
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
