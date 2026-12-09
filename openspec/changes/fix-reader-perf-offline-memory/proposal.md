## Why

A `perf-scale-audit` of `main` at `231f681` (static analysis only; no device or
Instruments were available, so every cost below is an estimate to be measured
in task 1) found two defects that grow with use and one that breaks offline
reading:

1. **Every `ReaderViewModel` leaks.** `startObservingSettingsIfNeeded()`
   (`FeatureReader/ReaderViewModel.swift:107-109`) does `[weak self]` then
   `guard let self` before an endless `for await` over `settingsStore.changes()`,
   so the task holds the model strongly forever. Each surah opened, each
   prev/next, each Verse Flow switch keeps its `SurahText` + word data alive
   (≈0.5–1 MB for Al-Baqarah), and a translation change makes **every** leaked
   model reload (k reads or k network calls for k surahs opened).
   `PracticeController.swift:68-86` has the same pattern.
2. **A stale cache waits on the network, with retries.** After `maxAge` (24 h)
   `CachedQuranDataFiles.get` (`:40-61`) tries each data host before using the
   saved copy. `RetryingHTTPClient` retries 4× with 1+2+4 s back-off and treats
   a missing status (offline) as retryable, so in airplane mode one file costs
   ≈14 s over 2 hosts, and opening a surah (`manifest.json` then translation)
   ≈28 s of spinner. `manifest.json` / `words/manifest.json` are not treated as
   bundled-first, so even the first open goes to the network. This breaks
   "no server call on the reading path".
3. **Downloads are never written.** `storage.downloads` is only read; the
   reader's chosen translation lives only in `Caches/`, which iOS may purge
   (INVARIANT: offline after first download).
4. **The recitation model is never released**, and leaving the reader during a
   take leaves the microphone session running until the silence timer.

Also found (smaller): `RootView` rebuilds view models on every settings change
and reader sliders write settings every tick; per-row word splitting and up to
3 `UIFont(name:)` lookups per call in `QuranTypography.arabic`; the feedback
engine `evaluate` runs on the main actor (dormant today, see below); launch-time
`prefetch()` and synchronous `UserDefaults`/JSON decodes in `AppContainer.init`;
Verse Flow re-renders the whole view on each page and stacks ~11 material blurs;
byte-by-byte body copy in `URLSessionHTTPClient`; a 304 rewrites the whole
cached file; `L10n.text` resolves the bundle on every call.

GitHub issue: _to be created on approval_.

**Goals (measurable, on the oldest supported iPhone, A12 / iOS 17):**

1. Cold launch to first frame **< 1 s** (Instruments: App Launch, median of 5).
2. Open Al-Baqarah **< 300 ms** online, with a stale cache, and in airplane mode
   (signpost from `.task(id:)` to `.ready`).
3. **No hitch > 33 ms** flinging Al-Baqarah top to bottom, word-by-word on and off
   (Instruments: Hitches).
4. **Zero live `ReaderViewModel`** after opening 10 surahs and returning Home
   (Memory Graph); footprint back to baseline within 10 s of leaving the reader.

**Out of scope:** the audio player (task 010), the download-manager UI
(task 012), Quran font bundling and licensing (task 002), changing the
recitation judgement math.

## What changes

| Area | Change |
| --- | --- |
| `ReaderViewModel`, `PracticeController` | Settings observation tied to the view's lifetime (`.task`), so SwiftUI cancels it; no strong capture in the loop |
| `CachedQuranDataFiles.get` | Stale-while-revalidate: return downloads → cache (any age) → bundled at once, refresh in the background (one request in flight per path); bundled manifests are a valid first answer |
| `RetryingHTTPClient` | No retry on `notConnectedToInternet` / offline path |
| Downloads | The chosen translation is copied to `downloads` after its first successful fetch |
| Recitation | `practice.reset()` on reader disappear and mode switch; model released after an idle period inside the engine (no port change); `evaluate` and `removeModels` off the main actor |
| `RootView` | View models created once; observes only the settings fields it uses; sliders commit on release |
| Reader rows | Per-ayah words / transliteration precomputed at load; resolved font name cached per script; layout cache in `RTLWrappingLayout` |
| Startup | `prefetch()` moved to a background-priority task after first frame; store actors load lazily |
| Verse Flow | Scrubber / top bar / page as subviews; fewer materials |
| Small | Chunked HTTP body read (keep the 32 MB cap); 304 updates the timestamp only; cached L10n bundle |

## Options

| | A. Targeted fixes (recommended) | B. A + compress bundled JSON (LZFSE) | C. A + word-by-word data on demand |
| --- | --- | --- | --- |
| Performance | Fixes all measured paths | + 1–3 ms decompress per surah, off main | Same as A |
| App size | Unchanged (4.8 MB JSON) | ≈ −3.5 MB installed | ≈ −2.1 MB |
| Offline | Fixed | Fixed | Word-by-word needs a first download |
| Privacy / cost | No change | No change | More server traffic |

Recommend **A** now; decide B after the App Thinning Size Report in task 11.

## Web parity

The web reads the same files through a service worker with
stale-while-revalidate. Port names stay the same; only the behaviour behind
`QuranDataFiles.get` changes. This changes the caching rule in
`docs/architecture.md` ("Data and offline"), so it needs maintainer approval.

## Needs a decision

- Approve the stale-while-revalidate change to the caching rule (task 3).
- An explicit `unload()` on the `PronunciationEngine` port would be a port
  change (architect review). The plan avoids it with an idle release inside
  the adapter.
- Before task 5 touches the Quran Lab adapter, check
  `https://api.quranlab.ai/v1/sdk/latest` against the pinned `4.1.0` (AGENTS.md).

## Found during the audit, not performance

`ReaderView.swift:182` passes every ayah number of the surah while
`QuranLabPronunciationEngine.swift:200` requires exactly one, so post-take
feedback never runs from the reader and `reportRecited` reports the whole
surah. Tracked separately (incident-response), not fixed here.
