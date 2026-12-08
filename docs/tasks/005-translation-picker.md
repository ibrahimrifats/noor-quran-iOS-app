# 005 · Translation picker (77 translations)

| | |
| --- | --- |
| Status | open |
| Depends on | 003, 004 |
| Module | FeatureReader |
| Who | Any contributor or agent, following this file exactly |

## Goal
Let the reader choose any of the 77 translations, grouped by language, searchable; the reader screen follows the choice.

## Why
Readers choose their translation per interface language, like the web.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/reader/translation-options.ts`
- `learn-quran-with-ai/apps/web/src/components/searchable-options.tsx`
- `learn-quran-with-ai/apps/web/src/components/reader/settings/`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`manifest.json` via `TranslationCatalog` (task 001). Choice saved per interface language in `translationByLanguage` (task 004).

## Files
- Packages/NoorKit/Sources/FeatureReader/TranslationPicker.swift
- Packages/NoorKit/Sources/FeatureReader/TranslationPickerModel.swift
- tests next to them

## Port / signature (keep it exactly)
```swift
(uses ports from tasks 001 and 004; no new port)
```

## Acceptance criteria
- [ ] Lists 77 translations grouped by language; language names in the interface language (system locale display names).
- [ ] Search filters by language or translator name.
- [ ] The chosen translation is used immediately and after restart.
- [ ] Credit link for the chosen translation is visible.

## Tests to add
- Grouping and search filter (pure function).
- Choosing saves to `translationByLanguage[languageCode]`.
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
