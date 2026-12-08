# 018 · App language picker and right-to-left layout

| | |
| --- | --- |
| Status | open |
| Depends on | 017 |
| Module | FeatureSettings |
| Who | Any contributor or agent, following this file exactly |

## Goal
Let the reader pick any of the 56 languages inside the app; RTL languages mirror the layout.

## Why
The web serves 56 languages; the app must too.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/config/languages.ts`
- `learn-quran-with-ai/apps/web/src/components/language-switcher.tsx`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Strings are generated (`make strings`); never edit them by hand. Missing keys fall back to English automatically.

## Files
- Deep link to the system per-app language setting (UIApplication.openSettingsURLString) plus CFBundleLocalizations listing the 56 languages
- Check RTL with `ar` and `ur`

## Port / signature (keep it exactly)
```swift
(none)
```

## Acceptance criteria
- [ ] Switching to Bengali shows Bengali UI and defaults to IndoPak (unless changed).
- [ ] Arabic/Urdu mirror navigation and lists; Quran text stays right-to-left in every language.

## Tests to add
- Locale → default script and direction (already in LocaleDefaults; extend if needed).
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
