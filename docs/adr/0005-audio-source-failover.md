# 0005: Ayah audio from EveryAyah, failing over to our own copy

- Status: accepted
- Date: 2026-12-08

## Context
The web plays per-ayah MP3s from EveryAyah and fails over to a copy on our
server (`learnquranwithai.org/recitation/…`). That rule exists because
EveryAyah sometimes errors or hangs. The app must behave the same way.

## Decision
- **Sources:** `app-config.json` `audio.sources`, tried in order.
- **Failover rules:** `SourceFailover` ports the web's `source-failover.ts`
  rule for rule:
  - move on after an error
  - move on after `startTimeoutMs` with no sound, armed only while a next
    source exists
  - never move on because the OS refused playback
- **Downloaded audio** plays from disk first.

## Consequences
- Readers hear the same reciter, with the same resilience, on web and
  phone.
- The logic is plain Swift (`@MainActor`), unit-tested with a fake player.
- The AVPlayer adapter only reports "error" and "playing".
- Our backup server's bandwidth is used only when EveryAyah fails.

## Alternatives considered
- **Only EveryAyah:** playback fails whenever it is down.
- **Only our server:** bandwidth costs grow with every reader.
