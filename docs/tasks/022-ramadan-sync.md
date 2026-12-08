# 022 · Ramadan plan sync across devices

| | |
| --- | --- |
| Status | open |
| Depends on | 019, 021 |
| Module | FeatureRamadan + NoorAuth |
| Who | **Architect review**: write the plan, then stop and ask the maintainer before coding |

## Goal
Signed-in readers get the same Ramadan plan on web, iOS and Android.

## Why
The table was designed for it (ramadan_plans migration comment).

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/ramadan/ramadan-sync.ts`
- `learn-quran-with-ai/apps/web/src/lib/ramadan/ramadan-sync.test.ts`
- `learn-quran-with-ai/apps/web/supabase/migrations/20261208000000_ramadan_plans.sql`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`ramadan_plans`: one row per user. Push at most once a day and only when the hash changed; on first sign-in on a device, one SELECT; `completed_ranges` merge by union.

## Files
- RamadanSync.swift (port of ramadan-sync.ts) + tests ported 1:1
- BGAppRefreshTask daily

## Port / signature (keep it exactly)
```swift
public final class RamadanSync
```

## Acceptance criteria
- [ ] Same plan on two devices after sign-in.
- [ ] No more than one write per day per device.
- [ ] Union merge never loses a completed range.

## Tests to add
- All ramadan-sync.test.ts cases.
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
