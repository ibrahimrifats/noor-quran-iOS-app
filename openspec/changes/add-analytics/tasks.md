Each task ends with `make check` passing. New adapters and pure logic get tests.
Code is written without a local build (as in `redesign-onboarding`): `make check`
on a Mac is the open gate for every ticked box below.

## 0. Catalog and policy (web repo first)

- [x] 0.1 `learn-quran-with-ai/docs/analytics/events.md`: events, parameters, user properties, dimensions, reports
- [x] 0.2 Privacy page (`en.json`): iPhone analytics paragraph, Firebase in "Services we use" (`PRIVACY_POLICY_UPDATED` is already 2026-12-11)
- [x] 0.3 `usageData.*` in en, ar, tr, es, ja, id, zh (non-English: AI draft, needs native review); strings exported to NoorI18n

## 1. Model and port

- [x] 1.1 NoorModel `AnalyticsEvent` (+ parameters), value enums, `AnalyticsUserProperty`; `ReaderSettings.analyticsEnabled` (default on, tolerant decode)
- [x] 1.2 NoorData `AnalyticsTracker`, `NoAnalyticsTracker`, `InMemoryAnalyticsTracker`
- [x] 1.3 Tests: `AnalyticsEventTests` (limits, reserved names, denied keys, web Ramadan names), settings decode, disabled tracker

## 2. Adapter

- [x] 2.1 Target `NoorAnalyticsFirebase`: `FirebaseAnalyticsTracker`, `FirebaseClientKeys`; `firebase-ios-sdk` exact 13.3.0 (`FirebaseCore`, `FirebaseAnalyticsCore`)
- [x] 2.2 Config chain: `FIREBASE_*` in `App.xcconfig`, `Secrets.example.xcconfig`, `Info.plist`, `BuildSecrets`; Info.plist analytics flags
- [ ] 2.3 `-ObjC` in the app target's Other Linker Flags; `Package.resolved` updated (Xcode, on a Mac)

## 3. Call sites

- [x] 3.1 `RootView`: tab and sheet `screen_view`, `surah_open` through `openReader(_:from:)`, `reminder_open`, `ramadan_open`, next/previous
- [x] 3.2 `ReaderViewModel` + `ReaderView`: mode change, tafseer, checks details, memorise peek / reveal all, visit length, settings diff, load failure
- [x] 3.3 `PracticeController`: mic permission (once per screen), model download, take start / end (ended, failed code, cancelled); tests
- [x] 3.4 `VerseFlowView`, `RamadanViewModel` (+ tests), `OnboardingViewModel` (+ tests), `ProfileViewModel` (off switch + test), `DashboardViewModel`, `FeedbackViewModel`
- [x] 3.5 `AppContainer`: tracker choice (release + keys, or `-FIRDebugEnabled`), `startAnalytics()` after the first frame, user properties

## 4. Records

- [x] 4.1 ADR 0007
- [ ] 4.2 `docs/release/` App Privacy answers: Product Interaction, Analytics, not linked, not tracking (with task 028)
- [x] 4.3 `NoorQuran/PrivacyInfo.xcprivacy`: no tracking; Product Interaction (analytics, not linked); name and email (sign-in); UserDefaults CA92.1 and file timestamps C617.1. Task 028 reviews it before submission

## 5. Check (on a Mac)

- [ ] 5.1 `make check`
- [ ] 5.2 Run with `-FIRDebugEnabled` and real keys: in DebugView, open a surah from Home, do an AI take, save a Ramadan plan, tap a reminder; check every parameter
- [ ] 5.3 Profile → off: no further events in DebugView, also after a relaunch
- [ ] 5.4 Debug build without the launch argument: no request to Google (Xcode network report)
- [ ] 5.5 Measure: app size growth (< 3 MB), cold launch on an A12 (< 20 ms regression), airplane mode reading unaffected
