# 025 · Recitation practice screen (with the mock engine)

| | |
| --- | --- |
| Status | open |
| Depends on | 003, 010 |
| Module | FeaturePractice (new) |
| Who | Any contributor or agent, following this file exactly |

## Goal
The practice flow UI: pick ayat, microphone permission, listening state, end of take, driven by `PronunciationEngine` (mock for now).

## Why
Lets the UI be finished and tested before the SDK adapter.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/components/reader/mic-dock.tsx`
- `learn-quran-with-ai/apps/web/src/components/reader/mic-permission-panel.tsx`
- `learn-quran-with-ai/apps/web/src/components/reader/session-report/`
- `learn-quran-with-ai/apps/web/src/types/pronunciation.ts`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
No audio leaves the device. No verdict is shown by this task: only states (listening, heard text, ended).

## Files
- NSMicrophoneUsageDescription (localized)
- FeaturePractice
- tests with MockPronunciationEngine

## Port / signature (keep it exactly)
```swift
(uses PronunciationEngine)
```

## Acceptance criteria
- [ ] Permission denied shows the web's denied steps.
- [ ] Respects `features.recitationPractice`.
- [ ] No wording that sounds like a religious ruling (INVARIANTS).

## Tests to add
- View model state machine with the mock.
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
