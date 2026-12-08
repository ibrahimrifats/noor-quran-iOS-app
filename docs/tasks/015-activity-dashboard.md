# 015 · Reading activity and progress dashboard

| | |
| --- | --- |
| Status | open |
| Depends on | 014 |
| Module | FeatureDashboard (new) + NoorStorage |
| Who | Any contributor or agent, following this file exactly |

## Goal
Track minutes read per day, ayat read, streaks and a daily goal, and show them on a Dashboard tab.

## Why
Same as the web's My dashboard (device only).

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/activity/activity-log.ts`
- `learn-quran-with-ai/apps/web/src/lib/activity/activity-stats.ts`
- `learn-quran-with-ai/apps/web/src/lib/reader/reading-dwell.ts`
- `learn-quran-with-ai/apps/web/src/components/dashboard/`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Device only. Days are local calendar days.

## Files
- port the pure functions to Swift (NoorData/Activity/)
- storage in SwiftData
- FeatureDashboard
- tests: port the web tests

## Port / signature (keep it exactly)
```swift
public protocol ActivityStore: Sendable { func log() async -> ActivityLog; func record(_ event: ActivityEvent) async }
```

## Acceptance criteria
- [ ] Numbers match the web's rules for the same inputs (ported tests pass).
- [ ] Streak follows local midnight.

## Tests to add
- All cases from the two web test files.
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
