# 027 · Diagnostics screen (debug builds only)

| | |
| --- | --- |
| Status | open |
| Depends on | 010, 012 |
| Module | FeatureDiagnostics (new, #if DEBUG) |
| Who | Any contributor or agent, following this file exactly |

## Goal
A hidden debug screen showing the live app-config, data hosts, cache and download sizes, recent network failures and the audio source in use.

## Why
Makes field bugs fast to diagnose.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/monitoring/`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Debug builds only; shows no personal data.

## Files
- Packages/NoorKit/Sources/FeatureDiagnostics
- a ring buffer log sink in NoorCommon

## Port / signature (keep it exactly)
```swift
(reads AppConfigSource, StorageAreas, NoorLog buffer)
```

## Acceptance criteria
- [ ] Not present in release builds (verify the release binary).

## Tests to add
- Ring buffer keeps the last N lines.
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
