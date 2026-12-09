## Context

- Onboarding before this change: `FeatureOnboarding` (`OnboardingView` 263
  lines, `OnboardingViewModel` 158 lines), 3 steps, shown by `RootView` while
  `ReaderSettings.hasCompletedOnboarding` is false. `RootView` built a new
  view model on every render.
- Features may not import each other (`make graph`). Onboarding reaches data
  only through ports passed in from `AppContainer`.
- The ports this change reuses:
  - `SettingsStore` / `ReaderSettings`: language, country, script, translation
    per language, word-by-word, transliteration
  - `ActivityStore.setDailyGoal` (5–180 min), which the Dashboard already reads
  - `AuthSession` (Google, PKCE)
  - `TranslationCatalog`, `ScriptureReader` and `WordByWordReader` for the 1:1 preview
- INVARIANT 1 requires Quran text exactly as in the data. The reading-style
  preview reads 1:1 from the data files (bundled, so it works offline). It
  never uses the strings typed into the design.

## Goals / Non-Goals

**Goals:** the 13 screens of the design; the reader's answers applied by the
end; works offline; the app in 7 languages; the budgets in the proposal.

**Non-Goals:** Home layout driven by goals; tying the Khatm goal to the Ramadan
planner; account deletion; push notifications; the other 49 languages.

## Decisions

### 1. One step shell, one small view per step
`OnboardingView` shows one `OnboardingStep` (13 cases) at a time, with a slide
that follows the direction of travel (a fade with Reduce Motion). A shared
`OnboardingStepScaffold` draws:
- the back button
- the progress bar (steps 2–12 → "Step n of 11")
- the title, subtitle and scrolling content
- the pinned bottom bar, which fades the content out under it

Steps live in `FeatureOnboarding/Steps/`, grouped two or three to a file so
each stays within the 200–600 line rule.
*Why not a `TabView` pager:* swiping would skip permission and choice screens.

### 2. One view model, answers kept as a value
`OnboardingAnswers` is a struct: language, country, name, greeting, goals,
level, script, translation id, word-by-word, transliteration, daily minutes,
`ReminderPlan`. `OnboardingViewModel` owns it, the current step and a history
stack for Back. `RootView` keeps the model in `@State`, so it is made once.

Nothing is written to a store until **Start with Al-Fatihah** or **Go to Home**.
Then, in this order:
1. settings (language, country, script, translation, word-by-word, transliteration)
2. daily goal
3. profile
4. `hasCompletedOnboarding = true`
5. `RootView` reschedules the reminders and routes (reader at 1:1, or Home)

The flag goes last: an interrupted finish shows onboarding again rather than a
half-set-up app. Two exceptions write straight away:
- the language, which re-renders the flow (and RTL) in that language
- a sign-in, which the reader expects to have happened

### 3. Steps that are skipped (`OnboardingFlow.next`, pure, tested)
- Notifications, when step 8 turned both the reminder and the Verse of the Day
  off, or when iOS already has an answer for the permission.
- Sync, when the reader is already signed in.
- The progress bar keeps fixed positions, so a skipped step leaves its segment
  filled.

### 4. Arabic level presets
The level sets the defaults of step 7. Once the reader flips a switch on step 7,
a later level change no longer overrides it.

| Level | Word-by-word | Transliteration |
| --- | --- | --- |
| Just starting | on | on |
| Read slowly | on | on |
| Read fluently | off | off |
| Memorized a lot | off | off |

### 5. Sign in with Apple
`SupabaseAuthSession.signInWithApple()`:
1. A fresh 32-byte nonce from `SystemRandomNumberGenerator` (the kernel
   CSPRNG; it cannot fail, unlike `SecRandomCopyBytes`, whose status the PKCE
   code used to ignore; PKCE now uses the same helper).
2. Its SHA-256 (hex) goes to `ASAuthorizationAppleIDRequest(scopes: [.fullName, .email])`.
3. POST `{provider: "apple", id_token, nonce}` to `auth/v1/token?grant_type=id_token`,
   through the same token helper Google's PKCE exchange now uses.
4. The session goes to the Keychain, exactly as for Google.

A cancelled sheet returns quietly. Apple sends the name only on the first
sign-in; it is the display name when Supabase has none. The `AuthSession` port
gains `signInWithApple()` (Mock too); Profile gets the Apple button as well.

### 6. Reminders, on the device only
- **Port** `ReminderScheduler` (NoorData/Ports):
  - `authorization() async -> ReminderAuthorization`
  - `requestAuthorization() async -> ReminderAuthorization`
  - `replaceAll(with: [ReminderRequest]) async`
- **Planner** `ReminderPlanner.requests(plan:dailyMinutes:from:calendar:surahs:texts:)`
  in NoorData, pure and tested. The localized text comes in as `ReminderTexts`
  closures from the app, because NoorData cannot import NoorI18n.
- **Adapter** `UserNotificationReminderScheduler` in the new target
  `NoorReminders`, so `UserNotifications` stays out of NoorData. It is also the
  notification-center delegate: banners show while the app is open, and a tap
  on a Verse of the Day reaches `RootView` as an `AsyncStream<AyahRef>`, which
  opens that surah in the reader.
- **Daily reminder:** one repeating calendar trigger at the chosen time.
  "Keep your streak" / "10 minutes with the Quran today." No streak count:
  it would be wrong by the time it fires.
- **Verse of the Day:** 30 one-off notifications at the reminder time,
  starting today if that time is still ahead. "Today's ayah is ready. Take a
  minute with At-Talaq 65:3." It carries a surah name and reference, not ayah
  text, so no Quran text is ever typed into a notification.
- `replaceAll` removes everything the app scheduled (`noor.reminder.*`), then
  schedules again, and does nothing more without permission. `AppContainer.refreshReminders()`
  runs at each launch (keeps the 30-day window rolling, 31 of the 64 allowed),
  after onboarding and after a change of UI language.

### 7. Verse of the Day selection
`VerseOfTheDay.ayah(for:calendar:surahs:)`:
- Day number = days since 2026-01-01 in the reader's time zone.
- `index = splitmix64(day) mod 6236`, mapped to surah:ayah through the ayah
  counts of the bundled surah list.

Every ayah is equally likely, the same ayah shows for everyone on a given
day, and no person picks it. O(114) per day, no stored list, works offline.

### 8. The AI model downloads at the first take, with the web's water fill
- No download in onboarding, and no launch prefetch: the 55 MB download starts
  the first time the reader practises. Screens 10 and 11 only explain.
- `QuranLabPronunciationEngine.prepare` reports the real download fraction
  (`prefetch(onProgress:)`, at most once per 1 %) and nothing while a model
  already on disk opens. `PracticePhase.preparing(progress: Double?)`: nil means
  "opening". The controller never lets the value go back.
- The mic dock ports the web's mic dock:
  - `SetupProgress.displayedPercent` = the web's `displayedSetupPercent`
    (20 % intro over 3 s, real × 0.8, creep ≤ 5 points at 0.6/s, ceiling 99)
  - `WaterFill` (NoorDesign) = the web's `water-fill`: sky-blue gradient, a
    240-pt shine flowing every 2.4 s, a swaying edge every 1.8 s, width easing
    over 600 ms, at least 10 %; reversed in RTL; still with Reduce Motion
  - tips rotate every 4 s over "One-time setup, then it works offline · n %"
  - opening from disk keeps the usual text, "Getting AI ready…" after 1.2 s
- No change to the engine math. The SDK version was checked (apple 4.1.0, latest).

### 9. Look
- Tokens in `NoorDesign/OnboardingTheme`: ink `#0B1F2A`, secondary `#52646C`,
  primary button `#04293A`, surface `#F4F7F8`, hairline `#E3E8EB`, ring
  `#C4CED3`, track `#E6ECEE`, accent `#087F78`, selected `#0FA89D` / `#EEFAF8`,
  brand gradient `#25FA9B → #12E8D0 → #24B3FE`; each with a dark value.
- Shared button styles: primary, Apple (black on light, white on dark), outline, text.
- SF for UI text (no Inter: no added size). Arabic uses `QuranTypography`.
- Leading/trailing throughout, so Arabic mirrors.

### 10. Strings and languages
- 114 keys under `onboarding.*` in the web's 7 message files, then the
  exporter regenerates `Noor.strings` and `L10nKeys`.
- `L10n.supportedLanguageCodes` is the 7 languages. With no saved choice the
  UI follows the first of the device's preferred languages that is one of
  them, else English. A saved code outside the 7 (from an older version) is
  ignored. The Profile picker follows the same list.
- Language names on step 2 are shown in their own language.

## Risks / Trade-offs

- **AuthSession port change:** every fake must add `signInWithApple`.
- **The design shows "Asia/Dhaka" under the country.** We show the flag and
  the name only. The time zone is not a property of a country.
- **Language tables:** the other 49 `.lproj` tables are still generated and
  bundled (about 1 MB); dropping them belongs in the exporter.

## Migration Plan

- Readers who already finished onboarding keep `hasCompletedOnboarding = true`
  and never see the new flow; their profile is empty and reminders off.
- A reader whose saved UI language is outside the 7 sees the device's offered
  language (or English) from this version on.
