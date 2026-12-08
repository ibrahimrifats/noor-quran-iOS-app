# 010 · Ayah audio player with source failover

| | |
| --- | --- |
| Status | open |
| Depends on | 003 |
| Module | NoorAudio |
| Who | Any contributor or agent, following this file exactly |

## Goal
Play an ayah (and continue to the next) from EveryAyah, failing over to our server, in the background with lock-screen controls.

## Why
Listening is core; failover keeps it working when EveryAyah is down.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/config/recitation.ts`
- `learn-quran-with-ai/apps/web/src/components/reader/audio/source-failover.ts`
- `learn-quran-with-ai/apps/web/src/components/reader/audio/`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`audio.sources` + `startTimeoutMs` from app-config (mobile-contract.md §4). The failover logic already exists and is tested (`SourceFailover` and the ayah URL builder in the same module). Do not rewrite it; drive it.

## Files
- Packages/NoorKit/Sources/NoorAudio/AVRecitationAudio.swift (implements RecitationAudio with AVPlayer; item status failed → onSourceError, timeControlStatus .playing → onPlaybackStarted)
- AVAudioSession category .playback; MPNowPlayingInfoCenter + MPRemoteCommandCenter
- project: Background Modes → Audio (Info.plist UIBackgroundModes audio)
- FeatureReader: play button per ayah + mini player
- tests for state mapping with a fake player

## Port / signature (keep it exactly)
```swift
RecitationAudio (exists in NoorAudio).
```

## Acceptance criteria
- [ ] Plays 1:1 then continues to 1:2… until the surah ends or the reader stops.
- [ ] With EveryAyah blocked (point source 0 to an invalid host in a debug config), playback comes from our server within ~8 s.
- [ ] Keeps playing with the screen off; lock-screen play/pause works.
- [ ] An interruption (call) pauses and does not fail over.

## Tests to add
- State mapping: error → next source; playing → Playing state; last source error → Failed.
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
