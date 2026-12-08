# 024 · Verse cards (share an ayah as an image)

| | |
| --- | --- |
| Status | open |
| Depends on | 003, 002 |
| Module | FeatureCards (new) |
| Who | Any contributor or agent, following this file exactly |

## Goal
Make a shareable image of an ayah with its translation, from the reader.

## Why
Same as the web's verse cards.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/components/verse-cards/`
- `learn-quran-with-ai/design/verse-cards/canvas-exports/verse-cards-spec.md (§7 native export)`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Text exactly as served, with the translation credit on the card. Rendered on the device; nothing uploaded.

## Files
- SwiftUI ImageRenderer
- ShareLink

## Port / signature (keep it exactly)
```swift
(UI only)
```

## Acceptance criteria
- [ ] Card shows Arabic, translation, reference and credit; ratios 1:1, 4:5, 9:16 as on the web.
- [ ] Share sheet opens with a PNG.

## Tests to add
- Layout model (which text, which ratio) unit-tested.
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
