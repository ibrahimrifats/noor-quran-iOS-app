# 006 · IndoPak script option

| | |
| --- | --- |
| Status | open |
| Depends on | 002, 003, 004 |
| Module | NoorData + FeatureReader |
| Who | Any contributor or agent, following this file exactly |

## Goal
Show the Arabic in IndoPak script when the setting says so (default for bn, ur, hi, as, pa).

## Why
South Asian readers learned with IndoPak; the web offers it.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/reader/arabic-script.ts`
- `learn-quran-with-ai/apps/web/src/data/ports/quran-ports.ts` (getIndopakWords)
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`arabic-indopak/{n}.json`: words index for index with the Uthmani words. Recitation and search always use Uthmani.

## Files
- Packages/NoorKit/Sources/NoorData/Ports/ScriptureReader.swift (add `indopakWords(surah:)`)
- Packages/NoorKit/Sources/NoorData/Adapters/StaticScriptureReader.swift
- FeatureReader (use the setting)
- tests

## Port / signature (keep it exactly)
```swift
func indopakWords(surah: Int) async throws -> [[String]]?   // nil when not available
```

## Acceptance criteria
- [ ] With IndoPak chosen, ayat show the IndoPak words joined by spaces in the Nastaleeq font.
- [ ] If the IndoPak file can't load, Uthmani is shown (never a blank ayah).
- [ ] Changing the setting updates the open reader.

## Tests to add
- Fixture `arabic-indopak/112.json` decodes and lines up with `arabic/112.json` word counts.
- Fallback to Uthmani on failure.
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
