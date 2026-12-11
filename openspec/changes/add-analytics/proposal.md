## Why

The iPhone app reports no usage at all, so product questions stay guesses:
which features are used (Read, Read with AI, Memorise), the top surahs,
whether AI takes finish or fail, where onboarding loses readers, and whether
the Ramadan plan and the coming Arabic and Tajweed courses are wanted. The web
already reports to GA4 (Ramadan events only). The Android app needs the same
plan.

GitHub issue: _to be created on approval_.

**Goals (measurable):**

1. **No launch cost.** Firebase is configured after the first frame; cold
   launch regresses < 20 ms on an A12 iPhone (Instruments: App Launch).
2. **Small.** App size grows < 3 MB.
3. **Reading never waits.** Logging is fire-and-forget and never blocks the
   main thread or the reading path; offline, Firebase queues events.
4. **Private by construction.** No ad ID, no ATT prompt, no case in the event
   type that can carry personal data; an off switch in Profile that stops
   everything at once.
5. **Answers the questions.** Every event in the shared catalog
   (`learn-quran-with-ai/docs/analytics/events.md`) is sent from the screen it
   describes, and shows in GA4 DebugView.

## What changes

- **Shared catalog** (web repo, `docs/analytics/events.md`): events,
  parameters, user properties, GA4 dimensions and reports. It is the source
  of truth for iOS, Android and the web.
- **NoorModel:** `AnalyticsEvent` (typed catalog), `AnalyticsUserProperty`,
  value enums; `ReaderSettings.analyticsEnabled` (default on).
- **NoorData:** `AnalyticsTracker` port, `NoAnalyticsTracker`, `InMemoryAnalyticsTracker`.
- **New target `NoorAnalyticsFirebase`:** `FirebaseAnalyticsTracker`
  (`FirebaseAnalyticsCore`, pinned 13.3.0), a buffer until start, and the off
  switch applied under a lock.
- **Call sites:** `RootView` (screens, `surah_open` with source, reminder taps,
  Ramadan opened), `ReaderViewModel` (mode, tafseer, settings diff, visit
  length, load failures), `PracticeController` (take start and end, mic
  permission, model download), `VerseFlowView`, `RamadanViewModel` (the web's
  event names), `OnboardingViewModel` (funnel, permission, sign-in, finish),
  `ProfileViewModel` (sign-in, language, off switch), `DashboardViewModel`
  (goal), `FeedbackViewModel`.
- **Config:** four `FIREBASE_*` public client values in `Secrets.xcconfig` →
  Info.plist → `BuildSecrets`, plus Info.plist flags (collection off until
  applied, no ad signals, no swizzling, no automatic screens).
- **Privacy:** the web privacy page (iPhone section and services), ADR 0007.
- **UI text:** `usageData.title` / `usageData.body` in 7 languages.

## Options

| | A. Firebase Analytics, no ad ID (recommended) | B. GA4 Measurement Protocol over HTTPS | C. Own events table in Supabase |
| --- | --- | --- | --- |
| Performance | SDK batches and queues; configured after the first frame | One request per batch, our code | One server write per batch, at millions of readers |
| App size | ≈ 2–3 MB | ≈ 0 | ≈ 0 |
| Offline | Queued by the SDK | We build the queue | We build the queue |
| Privacy | No IDFA, collection gated by the reader's switch | Needs an API secret in the binary | Best: our servers only |
| Same reports as the web | Yes (one GA4 property) | Yes, but no sessions or engagement | No |
| Cost | Free | Free, unsupported for clients | Database growth, dashboards to build |

Recommend **A** (ADR 0007).

## The web app

- Same GA4 property and the same Ramadan event names and parameters
  (`ramadan-app.tsx`).
- The web has no typed catalog yet; the shared `events.md` gives it one to adopt.
- Consent: the web's decision (no banner, disclosed in the policy) is kept,
  with an in-app off switch in addition.

## Decisions (maintainer, 2026-12-11)

1. GA4 now; Clarity in a later change.
2. On by default, off switch in Profile; no ATT.
3. One catalog for iOS, Android and web.

**Maintainer setup** (analytics stays a no-op until done):
- Create a Firebase project linked to GA4 property `G-NZ73908S9T`, add the iOS
  app (`com.noor.quran`) and the Android app.
- Turn Google signals off; register the custom dimensions and key events in the catalog.
- Put the four values in `Config/Secrets.xcconfig` (and the CI secret).
- Add `-ObjC` to the app target's Other Linker Flags (Firebase SPM setup);
  commit the updated `Package.resolved` files after Xcode resolves.

## Out of scope

- Microsoft Clarity for the apps.
- `course_open` from the app: the Learn screen is not reachable from `RootView`
  today (Verse Flow replaced its tab). The event is ready for when it returns.
- Audio events (the player task), `daily_goal_reached`, web custom events.
- The App Store privacy answers file (task 028), noted in `tasks.md`.

## Impact

NoorModel, NoorData, new NoorAnalyticsFirebase, FeatureReader,
FeatureOnboarding, FeatureProfile, FeatureRamadan, FeatureDashboard,
FeatureFeedback, NoorI18n (regenerated), the app shell (`AppContainer`,
`RootView`, `BuildSecrets`, `NoorQuranApp`), `Config/*`, `Package.swift`.
Web repo: `docs/analytics/events.md`, `en.json` privacy and `usageData`
strings in 7 message files.

## Risks

- **A new event leaks something.** The typed enum plus `AnalyticsEventTests`
  (denied keys, value lengths) make that a failing test, not a review catch.
- **Firebase starts collecting before the reader's choice.** Info.plist
  starts collection off; `start()` applies the saved choice under the lock first.
- **The SDK grows the app.** Measured in the check step; `FirebaseAnalyticsCore` is the smallest variant.
