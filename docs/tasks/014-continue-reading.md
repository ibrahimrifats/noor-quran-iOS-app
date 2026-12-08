# 014 · Last read and Continue reading

| | |
| --- | --- |
| Status | open |
| Depends on | 003, 004 |
| Module | NoorStorage + FeatureHome + FeatureReader |
| Who | Any contributor or agent, following this file exactly |

## Goal
Remember the last ayah read and offer 'Continue reading' on Home.

## Why
Same as the web's Continue card.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/reader/last-read.ts`
- `learn-quran-with-ai/apps/web/src/lib/reader/visible-ayah.ts`
- `learn-quran-with-ai/apps/web/src/components/home/`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Device only.

## Files
- Packages/NoorKit/Sources/NoorStorage/LastReadStore.swift (protocol + UserDefaults adapter)
- FeatureReader: report the top visible ayah (debounced 1 s)
- FeatureHome: Continue card
- tests

## Port / signature (keep it exactly)
```swift
public protocol LastReadStore: Sendable { func lastRead() async -> LastRead?; func save(_ ayah: AyahRef) async }
```

## Acceptance criteria
- [ ] After reading 2:100 and restarting, Home shows 'Continue reading · Al-Baqarah · Ayah 100' and opens there.
- [ ] Writes are debounced (not one per scroll frame).

## Tests to add
- Debounce logic.
- Round trip.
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
