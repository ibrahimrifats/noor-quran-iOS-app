Each task ends with `make check` passing. New logic gets tests.

## 1. Baseline

- [ ] 1.1 Add `os_signpost` intervals: `AppContainer.init`, reader `.task(id:)` → `.ready`, `CachedQuranDataFiles.get`, `ReaderViewModel.reloadContent`
- [ ] 1.2 Record "before" numbers on an A12 iPhone for the four goals in `proposal.md` (App Launch, signposts online / stale cache / airplane mode, Hitches on Al-Baqarah, Memory Graph after 10 surahs), plus an App Thinning Size Report

## 2. Leaks (critical)

- [x] 2.1 `ReaderViewModel`: keep `self` weak across the settings loop (the stream unregisters at the next change once the model is gone); `load()` API unchanged for Verse Flow and Profile
- [x] 2.2 `PracticeController`: same fix; `ReaderView` calls `practice.reset()` on disappear and on switching away from AI / Memorize mode

## 3. Offline reading path (critical, needs approval of the caching rule)

- [x] 3.1 `CachedQuranDataFiles.get`: stale-while-revalidate (downloads → cache any age → bundled → network); background refresh, one in flight per path; bundled `manifest.json` / `words/manifest.json` answer first
- [x] 3.2 `HTTPResponse.refused`: policy refusals, non-HTTP answers and no-connection `URLError`s are never retried; timeouts and lost connections still are
- [x] 3.3 Tests with `FakeHTTPClient` + `InMemoryFileStore`: stale cache returns without any HTTP call awaited; offline does zero retries; bundled manifest never blocks on the network
- [x] 3.4 Update `docs/architecture.md` "Data and offline"

## 4. Downloads (critical)

- [ ] 4.1 After the first successful fetch of the reader's chosen translation, also write it to `downloads`; test it survives clearing the cache store

## 5. Recitation memory and main thread

- [x] 5.1 Check the Quran Lab SDK version (AGENTS.md) and tell the maintainer
- [ ] 5.2 Engine releases the loaded model after an idle period (no port change); test with a fake clock
- [x] 5.3 Run `RecitationFeedbackEngine.evaluate` off the main actor; engine vectors still pass
- [ ] 5.4 Move `removeModels()` off the main actor (Settings → remove model)

## 6. RootView

- [ ] 6.1 Create `OnboardingViewModel`, Verse Flow, Profile and reader view models once; RootView observes only appearance, language and onboarding fields and ignores duplicates
- [ ] 6.2 Reader settings sliders commit in `onEditingChanged`

## 7. Reader rows

- [x] 7.1 Split per-ayah words once per surah, off main, and only when word-by-word is on
- [x] 7.2 Cache the resolved font name per script in `QuranTypography`; build the `Font` once per row
- [x] 7.3 `RTLWrappingLayout` layout cache

## 8. Startup

- [ ] 8.1 Start `prefetch()` from RootView `.task` after load, background priority
- [ ] 8.2 Store actors decode `UserDefaults` lazily on first call

## 9. Verse Flow

- [ ] 9.1 Split scrubber, top bar and page into subviews; build share text on tap; fewer `.ultraThinMaterial` layers

## 10. Small items

- [ ] 10.1 `URLSessionHTTPClient`: chunked body read, keep the 32 MB cap and its test
- [x] 10.2 304 updates `.modificationDate` instead of rewriting the file
- [x] 10.3 `L10n`: cache the resolved bundle with its language code
- [x] 10.4 Download progress: one main-actor hop per 1 % step (`ProgressSteps`)
- [x] 10.5 Feedback engine: calibration fusion weights typed once, not cast per alternative

## 11. Size

- [ ] 11.1 Release build settings: explicit `DEAD_CODE_STRIPPING`, strip, evaluate `-Osize`; remove the unused `NoorLogo` image
- [ ] 11.2 Decide option B (compressed JSON) from the size report

## 12. After

- [ ] 12.1 Record "after" numbers for the same measurements as 1.2 and put both in the PR
