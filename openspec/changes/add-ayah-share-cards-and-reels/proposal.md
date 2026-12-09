## Why

In the reels-style Verse Flow (`FeatureReader/VerseFlowView.swift`) the share
button sends plain text only. Readers want to post an ayah where people
actually look: an image for a feed or status, and a short reel with the
recitation for Instagram Reels, TikTok, YouTube Shorts and WhatsApp status.
The web already does both (verse cards and animated verse posts,
`learn-quran-with-ai/openspec/changes/add-verse-cards`, spec §9). This change
brings them to iOS natively and optimised for the phone.

GitHub issue: _to be created on approval_.

**Goals (measurable):**

1. **Fast export.** A 1080 × 1350 PNG is ready in ≤ 300 ms. A 10 s 1080 × 1920
   reel at 30 fps is encoded in ≤ 4 s on an iPhone 12-class phone once its
   audio is downloaded (the audio download itself is network-bound and shows
   its own progress).
2. **Light.** Peak extra memory during a reel export ≤ 120 MB. App size grows
   by ≤ 1 MB. Only the 10 bundled looks and their 4 background images ship
   (re-encoded for size); the other 60+ looks and their images come from the
   server.
3. **Exact Quran text.** Arabic and translation are the same strings the
   reader shows (INVARIANT 1). The card carries the translation credit, and
   the reel also carries the reciter's name.
4. **Same looks as the web.** **10 looks ship in the app** (the web's Noor
   cards 01–10, so sharing works offline from the first launch). **The other
   60+ come from the server** as data. A new look on the web appears in the
   app without an app release.
5. **No cost to readers who never share.** Nothing is fetched or rendered
   until the share sheet opens. The Verse Flow's scroll performance is
   unchanged.

## What changes

| Area | Change |
| --- | --- |
| Verse Flow action rail | The share button opens the **Share ayah** sheet instead of sharing text at once |
| Share ayah sheet (new `FeatureCards`) | Live preview; **Image / Reel** switch; size Post 1:1, Feed 4:5, Story 9:16; look picker (served looks); Arabic / Arabic + translation; for a reel, pace and how many ayat (1–10, from the current one); **Share** button; "Share text" kept as a quick action |
| Sharing | The **iOS system share sheet only** (WhatsApp, Instagram, TikTok, Facebook, X, Telegram, Messages, Save to Photos…). No per-app SDKs or URL schemes |
| Image | The same Core Graphics renderer as the reel, final frame at 1080 px wide (2160 px for High) → PNG. Preview, image and reel share one renderer, so what you see is what you share |
| Reel | Frames drawn with Core Graphics / Core Text into pooled pixel buffers, encoded with `AVAssetWriter` (hardware H.264) and muxed with the recitation audio → MP4 |
| Recitation audio | **Required for a reel**, so a reel needs internet the first time. Ayah MP3s come from `app-config.json` `audio.sources` (EveryAyah, then the web's copy) with failover, cached on the device |
| Card looks | **10 bundled** (Noor 01–10, with their backgrounds and the logos) + **60+ from the server** in `cards/looks.json` (published by the web, read through the existing offline-first `QuranDataFiles`, cache + ETag). The picker shows the bundled 10 first, then the server's looks. Server looks download their background image the first time they are used |
| Text reveal | The web's `animated-timing.ts` ported 1:1 (scene length, word-by-word reveal, translation fade, 450 ms scene fade-out). With audio, the reveal follows the recitation |
| Info.plist | `NSPhotoLibraryAddUsageDescription`, so "Save Image/Video" in the share sheet works. iOS asks only when the reader taps Save |

**Out of scope (v1):** per-app share buttons (Instagram Stories API, TikTok
SDK), the web's draggable text positions and font pickers, silent reels,
ayah ranges that cross surahs, the list reader's ayah menu (it can reuse the
same sheet later through the same callback).

## Options

| | A. Hidden WKWebView of the web's HTML cards (spec §7) | **B. Native: one Core Graphics renderer → PNG and AVAssetWriter (recommended)** | C. Core Animation layers + `AVVideoCompositionCoreAnimationTool` |
| --- | --- | --- | --- |
| Image speed | 0.5–1.5 s per card, plus a 40–80 MB web process | < 300 ms, in-process | < 300 ms |
| Reel | Not workable: snapshotting ~300 frames takes minutes, with no hardware encoder path | Hardware encoder; the drawing per frame is cheap (cached word images) | GPU compositing, fastest encode |
| App size | Several MB (templates, fonts, images) unless all are remote | ≤ 1 MB (fonts are already bundled; looks are remote data) | ≤ 1 MB |
| Offline | Image needs the HTML offline | Image offline (10 bundled looks); reel needs audio online | Same as B |
| Arabic shaping / RTL | WebKit: correct | Core Text: correct, same fonts as the reader | Per-word `CATextLayer`s placed by hand; known Simulator and export bugs |
| Testability | Snapshot only | Timing and layout are pure Swift, unit-tested against the web's numbers | Hard to test without a device |
| Parity with web | Pixel-exact for the 70 HTML cards | Looks match the web's **animated** looks (same `LookTheme` data). Static images use the animated look's final frame, not the web's 70 HTML layouts | Same as B |

**Recommendation: B.** It is the only option that makes reels practical and
fast, keeps the binary small, and stays in step with the web through data
(`looks.json`) instead of copied code. The trade-off is that iOS image cards
use the web's *animated* look styling (the same `LookTheme` data that drives
the web's reels) rather than its 70 HTML image layouts. The maintainer chose
server-served looks over bundled templates.

## How the web does it, and shared names

- Web image: `components/verse-cards/export-card.ts` (`html-to-image`, Web
  Share). Web reel: `components/verse-cards/animated/export-video.ts`
  (WebCodecs + its own MP4 muxer, `OfflineAudioContext` audio mix).
- Shared by name: `LookTheme`, `AnimatedTimeline`, `buildTimeline`,
  `sceneAtTime`, `wordRevealAlphas`, `translationRevealAlpha`, `CardRatio`
  (`1:1`, `4:5`, `9:16`), `NOOR_WIDTH` = 1080, `NOOR_HEIGHTS`. File name
  `noor-<surah>-<ayah>-<look>.png` / `.mp4` (spec §7).
- UI text already exists in the web's `en.json` (`verseCards.*`,
  `verseCards.animated.*`). Missing keys (e.g. "Share text", "Downloading
  recitation…", "A reel needs internet for the recitation") are added there
  first, then `make strings`.

## Cross-repo dependency (web)

The web must publish `cards/looks.json` and its background images under the
data base URL (generated at build from `animated-themes.ts`, so there is one
source of truth). This is a **data contract addition** and needs a web PR
first. The contract document AGENTS.md points to
(`learn-quran-with-ai/docs/api/mobile-contract.md`) does not exist in the web
repo today; the new file is documented in the web's contract location the
maintainer chooses.

## Impact

- New target `FeatureCards` (+ `FeatureCardsTests`), added to the `NoorKit` product.
- `NoorData`: new ports `CardLookCatalog` and `AyahAudioFiles`, with adapters.
- `FeatureReader`: `VerseFlowView` gets an `onShareAyah` callback. Features
  never import each other; `RootView` presents the sheet.
- `NoorQuran/App/AppContainer.swift`, `RootView.swift`, `Config/Info.plist`.
- Privacy: everything is rendered on the device and nothing is uploaded. Audio
  is downloaded from the same public sources the player uses, so the privacy
  policy is unchanged.

## Risks

- **Long ayat at 1:1.** Text that does not fit is scaled down to a floor, then
  the sheet suggests 9:16, as on the web.
- **Audio download fails or is slow.** A reel can't be made without audio:
  the sheet shows a retry, and image sharing still works.
- **Share sheet "Save" without the plist key crashes.** Covered by the
  Info.plist task and a launch test.
- **Remote looks file broken.** It is decoded leniently (unknown fields
  ignored, bad looks dropped) and falls back to the bundled looks. It can
  never block sharing.
