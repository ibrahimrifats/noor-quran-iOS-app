## 0. Web (learn-quran-with-ai, separate PR, first)

- [ ] 0.1 Build script that writes `public/quran/cards/looks.json` from `ANIMATED_LOOK_ITEMS` (relative image paths, `version: 1`, `defaultLook`), plus a test that every look's colours parse; `--only noor-01…noor-10` mode writes the app's bundled file
- [ ] 0.2 Serve `cards/*.webp` and the logos under the data base URL (and Supabase Storage sync); document the file in the web's mobile contract
- [ ] 0.3 Add the missing `verseCards.*` keys to `en.json` (Share text, Reel, Downloading recitation…, Needs internet for the recitation, Making the reel… {percent}%, Cancel)

## 1. Data ports and adapters (NoorData)

- [ ] 1.1 `CardLook`, `CardLookList`, `CardRatio`, `CardPreferences`, `AyahShareRequest` in NoorModel; colour parser (`#RRGGBB`, `rgba()`) with tests
- [ ] 1.2 `CardLookCatalog` port + `RemoteCardLookCatalog` over `QuranDataFiles`; bundled `looks-bundled.json` (10 looks) + re-encoded background images and logos in `Resources/cards/` (record the size); merge rule (bundled first, server adds new ids); tests: 70-look file → 10 + 60 with no duplicates, broken file → 10, version > 1 → 10, one bad look dropped, bundled image path never hits the network (`FakeHTTPClient`, `InMemoryFileStore`)
- [ ] 1.3 `AyahAudioFiles` port + `CachedAyahAudioFiles` actor (failover via `AyahAudioURLs`, cache area, in-flight dedupe); `NoorData` depends on `NoorAudio`; tests: failover, cached hit, all fail → `DataUnavailable`
- [ ] 1.4 `CardPreferencesStore` port + UserDefaults adapter; test round-trip
- [ ] 1.5 `make check` passes (including `make graph`)

## 2. Timing and layout (FeatureCards, pure Swift)

- [ ] 2.1 New `FeatureCards` target (NoorModel, NoorData, NoorDesign, NoorI18n) and `FeatureCardsTests`; add to the `NoorKit` product
- [ ] 2.2 Port `animated-timing.ts` (`buildTimeline`, `sceneAtTime`, `wordRevealAlphas`, `translationRevealAlpha`, pace multipliers); tests reuse the web's `verse-cards.test.ts` inputs and expected values
- [ ] 2.3 Port `fit.ts` (`countArabicLetters`, `fitSize`, `roomFactor`, Arabic digits) with the web's test values
- [ ] 2.4 `CardLayout`: per-word `CTLine`s, right-to-left line wrap, translation frame, per ratio; tests: word count and order preserved, long ayah (2:282) fits at 9:16, short ayah (108:1)
- [ ] 2.5 `make check` passes

## 3. Renderer

- [ ] 3.1 `CardBackground`: colour / gradient / mesh / cover-fit image + overlay into one `CGImage` per look and size
- [ ] 3.2 `CardFrameRenderer.draw(in:scene:time:look:options:)`: background, words with alpha, translation, reference pill, credits (translation, reciter on reels), logo, progress bar
- [ ] 3.3 `CardImageExporter`: final frame → PNG (1080 or 2160 wide), file name `noor-<surah>-<ayah>-<look>.png`; test: size per ratio, ≤ 300 ms in a release-mode measure test
- [ ] 3.4 `make check` passes

## 4. Reel exporter

- [ ] 4.1 `ReelExporter` actor: audio durations → timeline; `AVAssetWriter` with pixel buffer pool (H.264 High, 30 fps); frame loop with cancellation and progress `AsyncStream`
- [ ] 4.2 Audio: `AVMutableComposition` at scene offsets → `AVAssetReaderAudioMixOutput` → AAC input; interleaved single pass
- [ ] 4.3 Temp folder `tmp/noor-share/` cleaned on sheet close and launch; partial file deleted on cancel/error
- [ ] 4.4 Tests: 2-scene reel with bundled short test audio → MP4 has one video and one audio track, duration = timeline total ± 1 frame, size matches ratio; cancel deletes the file
- [ ] 4.5 Measure on device: 10 s 9:16 reel ≤ 4 s, peak extra memory ≤ 120 MB (Instruments); record numbers in the PR
- [ ] 4.6 `make check` passes

## 5. Share ayah sheet (FeatureCards UI)

- [ ] 5.1 `ShareAyahModel` (`@Observable @MainActor`): mode, ratio, look, text mode, pace, ayah count (1–10, within the surah), export state; loads looks and preferences; test with fake ports
- [ ] 5.2 `ShareAyahSheet`: live preview (`TimelineView` + renderer at preview size), look picker (swatch thumbnails), controls, Share button, Share text; RTL and Dynamic Type checked
- [ ] 5.3 Reel flow: download audio with progress → needs-internet message + retry on failure → encode progress + Cancel → system share sheet (`UIActivityViewController` with the file URL)
- [ ] 5.4 All text from `L10n` (`make strings` after task 0.3)
- [ ] 5.5 `make check` passes

## 6. Wiring

- [ ] 6.1 `VerseFlowView`: `onShareAyah` callback; text `ShareLink` kept when nil
- [ ] 6.2 `AppContainer`: wire `CardLookCatalog`, `AyahAudioFiles`, `CardPreferencesStore` (one line each); `RootView` presents `ShareAyahSheet`, gated by `features.verseCards`
- [ ] 6.3 `Config/Info.plist`: `NSPhotoLibraryAddUsageDescription` (localized)
- [ ] 6.4 `make check` passes; manual test on a device: share an image and a reel to WhatsApp and Instagram, Save Video to Photos, offline image share, offline reel shows the message

## 7. Review

- [ ] 7.1 Check the goals: export times, memory, app size delta (≤ 1 MB, from the archive size report)
- [ ] 7.2 ADR `docs/adr/`: native Core Graphics renderer for cards and reels, looks served as data (supersedes spec §7's WebView approach for iOS)
- [ ] 7.3 Update `docs/tasks/024-verse-cards.md` to point to this change; archive with `openspec-archive-change`
