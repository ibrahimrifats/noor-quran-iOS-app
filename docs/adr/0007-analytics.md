# 0007: Usage analytics through Google Analytics for Firebase, without an ad ID

- Status: accepted
- Date: 2026-12-11

## Context
The web app reports to GA4 and Clarity, but the iPhone app reports nothing.
We cannot see which features are used (Read, Read with AI, Memorise), which
surahs people open, whether AI takes finish, how far onboarding gets, or
whether the Ramadan plan and the coming courses interest anyone. The same
plan must work for the Android app, and reports should sit beside the web's.

ADR 0004 turned down Firebase *Remote Config* as "a third-party SDK and
tracking in a privacy-first app". This ADR accepts the analytics SDK, on the
conditions below, which keep it to counting feature use.

## Decision
- **SDK:** `firebase-ios-sdk`, pinned exactly (13.3.0), products `FirebaseCore` and
  **`FirebaseAnalyticsCore`**, which has no advertising identifier and no
  AdSupport. So the app needs no App Tracking Transparency prompt and does not
  "track" in Apple's sense.
- **Port and adapter:** `AnalyticsTracker` (NoorData port), with
  `FirebaseAnalyticsTracker` in its own target, `NoorAnalyticsFirebase`, like
  `NoorReminders`. Features only see the port; tests use
  `InMemoryAnalyticsTracker`.
- **Typed catalog:** `AnalyticsEvent` (NoorModel) has one case per row of
  `learn-quran-with-ai/docs/analytics/events.md`, the list shared with Android
  and the web. No case can carry a name, email, free text, audio, per-word
  result or location. `AnalyticsEventTests` checks GA4's limits, Firebase's
  reserved names, and a list of denied keys.
- **Reader's choice:** on by default, with an off switch in Profile ("Share
  anonymous usage data", `ReaderSettings.analyticsEnabled`). Info.plist sets
  `FIREBASE_ANALYTICS_COLLECTION_ENABLED` to NO, so nothing is collected until
  the app applies the saved choice. Turning it off drops anything buffered.
- **When it sends:** release builds with all four Firebase keys set, or a debug
  run launched with `-FIRDebugEnabled` (GA4 DebugView). Otherwise
  `NoAnalyticsTracker`.
- **No launch cost:** Firebase is configured from the app's first `.task`,
  after the first frame. Events logged before that wait in a 50-event buffer.
- **No swizzling, no automatic screens:** `FirebaseAppDelegateProxyEnabled` is
  NO (the app is its own notification delegate), and screens are logged by
  `RootView`.
- **Keys:** the four public client values (`FIREBASE_*`) come from the
  git-ignored `Config/Secrets.xcconfig` through Info.plist into `BuildSecrets`.
  No `GoogleService-Info.plist` is committed.

## Consequences
- One GA4 property holds the web, iOS and Android, so one report answers "which
  features are used" across all of them.
- The privacy policy (shared with the web) and the App Store privacy answers
  must list "Product Interaction / Analytics, not linked to the user, not
  used for tracking". A new event means updating the catalog, the policy and
  the tests in the same change.
- App size grows by the Firebase Analytics binary (measure it; target < 3 MB).
- Firebase needs `-ObjC` in the app target's Other Linker Flags (Firebase's
  SPM setup).
- Clarity (heatmaps and dead taps) is still web-only. Adding Microsoft's
  Clarity iOS SDK needs its own decision, because it records sessions and every
  personal field must be masked.

## Alternatives considered
- **GA4 Measurement Protocol over plain HTTPS (no SDK):** tiny, but it needs
  an API secret in the binary (public by INVARIANTS #5), and Google does not
  support it for client-side use. It also loses sessions, engagement time and
  app-version reports.
- **Our own events table in Supabase:** best for privacy, but it means a server
  write per event at millions of readers, and dashboards we would have to build.
  No side-by-side view with the web's GA4.
- **No analytics:** keeps the app SDK-free, but product decisions (courses,
  Ramadan, the AI) stay guesses.
