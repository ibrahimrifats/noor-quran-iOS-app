## Context

- `VerseFlowView` (FeatureReader) shares text with `ShareLink`. Features may
  not import each other (`make graph`), so the new sheet lives in a new
  `FeatureCards` target, and `RootView` connects the two.
- Data reaches screens only through ports wired in `AppContainer`.
  `QuranDataFiles.get(_:)` already gives offline-first, ETag-revalidated
  access to any file under the data base URLs, which is what `looks.json` and
  its images need.
- `AyahAudioURLs` (NoorAudio) builds the EveryAyah-style URLs from
  `app-config.json` `audio.sources`. No adapter downloads audio to a file yet
  (tasks 010 and 012 are open).
- Web reference: `components/verse-cards/animated/{animated-canvas,animated-themes,export-video}.ts`,
  `lib/verse-cards/{animated-timing,card-types,fit}.ts`.

## Goals / Non-Goals

**Goals:** one native renderer for the preview, the PNG and every reel frame
(what you see is what you share); reels with recitation; looks served by the
web; the budgets in the proposal.

**Non-Goals:** the web's 70 HTML image layouts, draggable text, font pickers,
per-app share integrations, silent reels.

## Decisions

### 1. One Core Graphics renderer for preview, image and reel
`CardFrameRenderer.draw(in: CGContext, scene:, time:, look:, options:)`
draws one frame. The PNG is the frame at the end of the reveal (everything
visible). The preview uses the same renderer through `TimelineView` at preview
size. The reel calls it per frame into pixel buffers.
*Why not SwiftUI `ImageRenderer`:* it would mean a second drawing path for
video (it is too slow to call 300 times), and two paths drift apart.
*Why not WKWebView (spec §7):* it can't make video, and costs 40–80 MB and
about 1 s per snapshot.

### 2. Lay out once, draw cheaply per frame
For each scene, once:
- break the Arabic into words (`split(separator: " ")`, so no word is
  dropped or reordered) and make one `CTLine` per word;
- wrap them right to left into lines that fit 1080 px minus margins; the
  font size is fitted with the web's `fit.ts` rules (scaled down to a floor);
- set the translation as a `CTFrame`.

For each look and size, once: draw the background (colour, gradient, mesh
stops, or a cover-fit image with its overlay gradient) into a `CGImage`.

Per frame: blit the background, then draw each word whose alpha is above 0
with `setAlpha` + `CTLineDraw`, then the translation, the reference pill,
the credits and a progress bar. That is about 30 short text draws per frame,
far from the encoder's limit.
*Complexity:* layout O(words) per scene; each frame O(visible words); memory
O(1) per frame (no per-frame allocation, see 3).

Shaping: Arabic letters join only inside a word, and words are separated by
spaces, so per-word `CTLine`s shape exactly as a full line would. The fonts
are the reader's (`QuranTypography`, already bundled).

### 3. Reel encoding: one AVAssetWriter pass, hardware H.264 + AAC
- **Video:** `AVAssetWriterInputPixelBufferAdaptor` with a BGRA,
  IOSurface-backed `CVPixelBufferPool`. Each frame reuses a buffer from the
  pool, so memory is flat. H.264 High, 1080 × {1080, 1350, 1920}, 30 fps,
  about 6 Mbps, keyframe every 2 s, BT.709. H.264 rather than HEVC, because
  WhatsApp and some Android viewers still mishandle HEVC.
- **Audio:**
  - Each ayah MP3 is inserted into an `AVMutableComposition` at its scene's
    start time.
  - One `AVAssetReaderAudioMixOutput` reads that composition as continuous
    PCM, so the gaps become silence.
  - The PCM is appended to an AAC input (48 kHz, stereo, 128 kbps), the same
    settings as the web.
  - The result is one interleaved MP4 in a single pass. Video is never
    encoded twice, and there is no `AVAssetExportSession`.
- **Timeline:** the audio durations are loaded first (`AVURLAsset.load(.duration)`),
  then `buildTimeline(followRecitation: true)`, exactly as on the web. Word
  timings (`timings/{n}.json`) are used when a timings reader exists (task
  011). Until then, the web's even reveal across 72 % of the audio applies.
- **Threading:** `ReelExporter` is an `actor`. It checks `Task.isCancelled`
  every frame, calls `cancelWriting()` and deletes the partial file. It
  reports progress as `AsyncStream<Double>`. Nothing runs on the main actor
  except the sheet.
- **Files:** output goes to `FileManager.temporaryDirectory/noor-share/`.
  The folder is emptied when the sheet closes and on launch. These are
  temporary export files, not app data, so they don't go through
  `FileStore`, and nothing is kept.

### 4. Looks as server data: `cards/looks.json`
The web generates the file at build time from `ANIMATED_LOOK_ITEMS`
(`animated-themes.ts`), so there is one source. It is served under the data
base URLs, next to `cards/*.webp`.

```json
{
  "version": 1,
  "defaultLook": "noor-05-…",
  "looks": [{
    "id": "noor-01-mushaf-gold", "name": "Mushaf Gold", "group": "noor",
    "swatch": ["#F6EFE2", "#1D1B18", "#B8893B"],
    "bg": "#F6EFE2", "bgGradient": ["#…", "#…"],
    "bgImage": "cards/paper-cream.webp",
    "overlayGradient": ["rgba(246,239,226,0.18)", "rgba(246,239,226,0.34)"],
    "meshStops": [{ "x": 0, "y": 0, "r": 0.72, "color": "rgba(…)" }],
    "arabicColor": "#1D1B18", "translationColor": "rgba(29,27,24,0.80)",
    "accentColor": "#0A5767", "mutedColor": "…", "pillBg": "…", "pillBorder": "…",
    "progressTrack": "…", "logo": "cards/noor-logo-color.png"
  }]
}
```

- **Paths:** relative to the data base URL, so `QuranDataFiles` failover and
  caching apply.
- **Colours:** only `#RRGGBB` and `rgba(r,g,b,a)` are accepted. A look with
  anything else is dropped.
- **Unknown fields** are ignored, so the web can add fields without breaking
  old apps.
- **Version:** `version` > 1 means the file can't be trusted, so the app uses
  the bundled looks.
- **Images:** WebP and PNG, decoded with ImageIO (supported on iOS 14 and
  later), downsampled to the export size when loaded.
- **Bundled looks: 10 in the app.** `Resources/cards/looks-bundled.json`
  holds the web's Noor cards 01–10, the app's own look. Their images ship in
  `Resources/cards/`: `paper-cream`, `paper-cool`, `paper-navy`,
  `night-portrait`, and the two logos.
  - **Size:** the web's WebP files total about 1.16 MB. Re-encoded at
    1080 px wide and quality 0.8 they come to about 0.6 MB, which keeps the
    app-size goal. Task 1.2 measures the real number.
  - **Merge rule:** the bundled 10 always come first and always work offline.
    The server list adds every look whose `id` is not bundled, in the
    server's order. A server entry with a bundled `id` may update its colours,
    but its image paths still resolve to the bundled files, so a bundled look
    never needs the network.
  - **Bundled list generation:** the bundled file is produced by the same web
    build script with `--only noor-01…noor-10`, so the two never drift.

### 5. Ports (NoorData), one line each in AppContainer
```swift
public protocol CardLookCatalog: Sendable {
    /// The 10 bundled looks first, then the server's other looks; only the
    /// bundled 10 when the server file is missing or broken. Never throws.
    func looks() async -> CardLookList
    /// Image bytes for a look's path: bundled file first, else cached or
    /// downloaded through QuranDataFiles; nil when unavailable.
    func image(at path: String) async -> Data?
}

public protocol AyahAudioFiles: Sendable {
    /// Local MP3 for the ayah, from cache or the first working audio source.
    /// Throws DataUnavailable when none works.
    func file(for ayah: AyahRef) async throws -> URL
}

public protocol CardPreferencesStore: Sendable {   // web: card-preferences.ts
    func load() async -> CardPreferences
    func save(_ preferences: CardPreferences) async
}
```

Adapters:
- `RemoteCardLookCatalog`: over `QuranDataFiles`.
- `CachedAyahAudioFiles` (an actor): `HTTPClient` + `FileStore` cache area,
  with sources from `AppConfigSource` and `AyahAudioURLs`. It deduplicates
  requests in flight for the same ayah, so two calls make one download.
- `UserDefaultsCardPreferencesStore`.

`NoorData` gains a dependency on `NoorAudio` (core to core, which is allowed)
to reuse `AyahAudioURLs` instead of copying it.

### 6. Wiring across features
- `VerseFlowView` gains `onShareAyah: ((AyahShareRequest) -> Void)?`.
  `AyahShareRequest` (in NoorModel) holds the surah, the ayah, the Arabic,
  the translation, the translation language, the credit, the surah names, and
  up to 9 following ayat for a reel.
- When the callback is nil, the old `ShareLink` text share stays, so tests
  and previews keep working.
- `RootView` presents `ShareAyahSheet` from FeatureCards with the ports from
  `AppContainer`.

### 7. Main-thread budget in the sheet
- Looks load in `.task` when the sheet opens.
- Background images load on demand for the chosen look, and the thumbnails
  are the swatch gradients, so the picker never decodes 70 images.
- The preview renders at its display size (about 300 pt).

## Risks / Trade-offs

| Risk | Mitigation |
| --- | --- |
| iOS cards don't match the web's 70 HTML image layouts | Accepted: they match the web's animated looks (same data). Noted in the proposal |
| Arabic font fit differs slightly from the browser | Port `fit.ts` rules; a snapshot test per ratio with a long ayah (2:282) and a short one (108:1) |
| Audio download on a slow network | Per-ayah progress, cached for next time, retry; image mode is unaffected |
| `looks.json` changes shape | Lenient decoding, a `version` gate, the 10 bundled looks always work |
| Hardware encoder busy (another app recording) | `AVAssetWriter` error → message with retry; no silent failure |
| Save to Photos crash without the plist key | Add `NSPhotoLibraryAddUsageDescription` (localized through `InfoPlist.xcstrings`) |

## Migration Plan

1. Web PR: generate and publish `cards/looks.json` and the images under the
   data base URL, and document it in the contract.
2. iOS: ports and adapters, then renderer and timing, then exporter, then
   sheet, then wiring. Each step ships behind
   `app-config.json` `features.verseCards`, which already exists and is
   `true`. Setting it to false remotely hides the sheet, and the text share
   remains.

Rollback: set `features.verseCards` to false in the remote config.

## Open Questions

- Where the web documents its mobile data contract, since
  `docs/api/mobile-contract.md` is missing. Maintainer to decide.
- Should a reel's ayat cross into the next surah? Not in v1.
