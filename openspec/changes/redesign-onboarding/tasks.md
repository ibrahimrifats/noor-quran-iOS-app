Each task ends with `make check` passing. New adapters and pure logic get tests.
Code is written without a local build (maintainer's decision): `make check` on
a Mac is the open gate for every ticked box below.

## 0. Web (learn-quran-with-ai, first)

- [x] 0.1 Add `onboarding.*` keys (114) to `en.json`, then `ar`, `tr`, `es`, `ja`, `id`, `zh` (AI draft, needs native review)
- [ ] 0.2 Update the privacy page: on-device first name, greeting, goals, Arabic level, reminder time; Sign in with Apple (name, email)
- [x] 0.3 Strings regenerated (exporter) and `L10nKeys` updated; `ramadan.start` kept as "Prepare"

## 1. Model and ports

- [x] 1.1 NoorModel: `ReaderProfile`, `ReminderPlan`, `ReaderGreeting`, `ReadingGoal`, `ArabicLevel`; tolerant decoding; tests
- [x] 1.2 `ReaderProfileStore` port + UserDefaults adapter + in-memory fake; tests
- [x] 1.3 `VerseOfTheDay` (splitmix64 over all 6236 ayat); tests: day index, same day → same ayah, every pick valid, neighbouring days differ
- [x] 1.4 `ReminderScheduler` port + fake, `ReminderPlanner` (tests: ids, 30-day window, start today/tomorrow, under 64); target `NoorReminders` with `UserNotificationReminderScheduler` (delegate, tap stream)
- [x] 1.5 `make graph` rules unchanged and met (NoorReminders depends on NoorModel, NoorData)

## 2. Sign in with Apple (needs Supabase + App ID set up)

- [x] 2.1 `AuthSession.signInWithApple()`; nonce from the CSPRNG; id_token exchange via a shared token helper; Keychain storage; Mock updated; Profile button
- [ ] 2.2 Tests with a fake HTTP exchange (needs a `URLProtocol` stub; not written yet)
- [x] 2.3 Entitlement `com.apple.developer.applesignin` in `NoorQuran.entitlements`

## 3. Design tokens

- [x] 3.1 `OnboardingTheme` colours, gradients and button styles, light and dark

## 4. Onboarding flow

- [x] 4.1 `OnboardingAnswers`, `OnboardingStep` (13), `OnboardingFlow` (skips, presets), `OnboardingViewModel` (finish order); tests
- [x] 4.2 `OnboardingStepScaffold` (back, progress, title, bottom bar; RTL)
- [x] 4.3 Welcome, Language (7 languages, native names, live switch), Country (lazy, per-language names)
- [x] 4.4 About you, Goals, Arabic level
- [x] 4.5 Reading style with a live 1:1 preview from the data ports, translation sheet
- [x] 4.6 Daily goal and reminder time; Notifications (permission only after Allow, only when a reminder is on)
- [x] 4.7 Microphone: explainer only
- [x] 4.8 AI model: explainer only (download moved to the first take)
- [x] 4.9 Apple / Google / without account
- [x] 4.10 Summary, Start with Al-Fatihah / Go to Home

## 5. App wiring

- [x] 5.1 `AppContainer`: profile store, reminder scheduler (delegate at init), `refreshReminders()`, onboarding dependencies; launch prefetch removed
- [x] 5.2 `RootView`: model made once, finish routing (reader 1:1 or Home), notification taps open the surah, reminders refreshed at launch and on a language change
- [x] 5.3 First-take download: real progress from `prefetch(onProgress:)`, `preparing(progress: nil)` while opening, water-fill dock with the web's setup curve and tips; tests
- [x] 5.4 `L10n` limited to the 7 languages (system fallback, old saved codes ignored); Profile picker follows; tests

## 6. Check (on a Mac)

- [ ] 6.1 `make check`
- [ ] 6.2 Run all 13 steps in English and Arabic (RTL), largest Dynamic Type, dark mode
- [ ] 6.3 Airplane-mode run through all 13 steps
- [ ] 6.4 First practice on a fresh install: water fill, then listening
- [ ] 6.5 Measure the first frame and step transitions on an A12 iPhone
