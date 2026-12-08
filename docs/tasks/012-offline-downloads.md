# 012 · Offline downloads (translations, tafseer, audio)

| | |
| --- | --- |
| Status | open |
| Depends on | 001, 008, 010 |
| Module | FeatureOffline (new) + NoorData |
| Who | Any contributor or agent, following this file exactly |

## Goal
Let the reader download a surah's or the whole Quran's text, tafseer and audio for offline use, resumable, in the background.

## Why
Reading must work offline (web INVARIANTS #8); audio is 1.6 GB so it is opt-in.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/offline/run-pack.ts`
- `learn-quran-with-ai/apps/web/src/lib/offline/pack-urls.ts`
- `learn-quran-with-ai/apps/web/src/lib/offline/format-bytes.ts`
- `learn-quran-with-ai/apps/web/src/components/settings/offline/`
- `learn-quran-with-ai/apps/web/src/app/api/offline/[locale]/route.ts`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`GET /api/offline/{locale}` for sizes; `audio-sizes.json`; files go to the **downloads** store (never auto-deleted). Idempotent: a file already present is skipped; a failure doesn't stop the rest; an interrupted job resumes.

## Files
- Packages/NoorKit/Sources/NoorData/Ports/OfflineStore.swift + Adapters/
- URLSessionConfiguration.background downloads (identifier com.noor.quran.downloads) handled in the app delegate
- Packages/NoorKit/Sources/FeatureOffline/: Settings section with sizes and progress
- tests

## Port / signature (keep it exactly)
```swift
public protocol OfflineStore: Sendable { func status() -> AsyncStream<OfflineStatus>; func download(_ pack: OfflinePack) async throws; func remove(_ pack: OfflinePack) async throws }
```

## Acceptance criteria
- [ ] Sizes are shown before downloading.
- [ ] Killing the app mid-download and reopening continues where it stopped.
- [ ] Downloaded surahs read and play with airplane mode on.
- [ ] Removing a pack frees its space; app updates never remove packs.

## Tests to add
- Planner: which files a pack needs; skips files already present.
- One failed file doesn't stop the others.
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
