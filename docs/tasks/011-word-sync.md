# 011 · Word highlight synced with audio

| | |
| --- | --- |
| Status | open |
| Depends on | 007, 010 |
| Module | NoorData + NoorAudio + FeatureReader |
| Who | Any contributor or agent, following this file exactly |

## Goal
While an ayah plays, highlight the word being recited.

## Why
The web does it; it helps learners follow.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/reader/word-at-time.ts` (binary search, marker tokens)
- `learn-quran-with-ai/apps/web/src/data/ports/recitation-ports.ts` (RecitationTimingReader)
- `learn-quran-with-ai/apps/web/src/data/adapters/static-recitation-timings.ts`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`timings/{n}.json`: `[startMs, endMs]` per word, relative to the ayah's own MP3.

## Files
- Packages/NoorKit/Sources/NoorData/Ports/RecitationTimingReader.swift + Adapters/StaticRecitationTimings.swift
- Packages/NoorKit/Sources/NoorAudio/WordAtTime.swift
- FeatureReader: highlight
- tests

## Port / signature (keep it exactly)
```swift
public protocol RecitationTimingReader: Sendable { func surahTimings(_ surah: Int) async throws -> [Int: [WordTiming]]? }
```

## Acceptance criteria
- [ ] Highlight follows the voice within ~100 ms.
- [ ] Zero-length marker slots (۞, ۩) never get the highlight (same rule as the web).
- [ ] No timings file → no highlight, playback unaffected.

## Tests to add
- Port the web's word-at-time.test.ts cases one to one.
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
