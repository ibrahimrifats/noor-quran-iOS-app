## Why

Onboarding today is three screens: language, country, then an optional Google
sign-in (`FeatureOnboarding/OnboardingView.swift`). It learns almost nothing
about the reader, so every reader gets the same reading view, no daily goal and
no reminder, and it offers Google as the only sign-in, which App Review rejects
(Guideline 4.8).

The new design (`Noor store screenshots.html`, 13 screens at 390 × 844) sets
the app up around the reader in about a minute and doubles as the App Store
screenshot set.

GitHub issue: _to be created on approval_.

**Goals (measurable):**

1. **Fast.** First onboarding frame < 300 ms after launch on an A12 iPhone
   (Instruments: App Launch); no hitch > 33 ms moving between steps.
2. **Works offline.** Every step can be finished in airplane mode. Only
   sign-in needs the network, and it can be skipped. Nothing downloads.
3. **Light.** App size grows < 300 KB. No new fonts: SF for UI text,
   the existing Quran typography for Arabic.
4. **In the reader's language.** The whole app, onboarding included, in 7
   languages: English, Arabic (right to left), Turkish, Spanish, Japanese,
   Indonesian, Chinese (Simplified).
5. **Done means set up.** At "You're all set", the reading view, daily goal,
   reminder and Verse of the Day reflect the answers given.

## What changes

| # | Screen | What it does |
| --- | --- | --- |
| 1 | Welcome | Icon, "Read. Understand. Practice with AI.", three feature rows, **Get started**, Terms and Privacy links (`learnquranwithai.org/terms`, `/privacy`) |
| 2 | Language | **Only the 7 onboarding languages**, each in its own script and name (English, العربية, Türkçe, Español, 日本語, Bahasa Indonesia, 简体中文). The device language is preselected when it is one of them, otherwise English. The screen switches language as soon as one is tapped |
| 3 | Country | Search; the device region preselected under "Detected from your device" |
| 4 | About you | Optional first name; "I am a" Brother / Sister / Prefer not to say (used only for gendered greetings, such as in Arabic). **Skip** |
| 5 | Goals | Multi-select: read daily, understand the meaning, improve recitation, memorize, complete a Khatm |
| 6 | Arabic level | 4 levels. The first two turn on word-by-word meanings and transliteration |
| 7 | Reading style | Uthmani / IndoPak, translation picker, word-by-word and transliteration toggles, with a live preview of 1:1 drawn from the real data files |
| 8 | Daily goal | 5 / 10 / 15 / 30 min (default 10), daily reminder on/off with a time (default 6:30 AM), Verse of the Day on/off |
| 9 | Notifications | Explains the two notifications. **Allow notifications** / **Not now**. Shown only when step 8 turned a notification on |
| 10 | Microphone | Explains on-device recitation feedback. **Continue** only: iOS asks for the microphone at the first take |
| 11 | AI model | Explains the 55 MB one-time model. **Continue** only: it downloads the first time the reader practises, with the web's blue water-fill bar in the mic dock |
| 12 | Sync (optional) | **Continue with Apple**, **Continue with Google**, **Continue without an account** |
| 13 | All set | Summary (language, translation, script, daily goal and time, focus). **Start with Al-Fatihah** opens the reader at 1:1; **Go to Home** |

Under the screens:

- **Sign in with Apple** in `NoorAuth`: `ASAuthorizationAppleIDProvider` with a
  SHA-256 nonce, exchanged at Supabase `auth/v1/token?grant_type=id_token`.
  The session is stored in the Keychain like the Google session.
- **Local reminders**, with no server and no push: a daily reminder at the
  chosen time, and the Verse of the Day each morning. Both are scheduled with
  `UNUserNotificationCenter` and rescheduled at each app start.
- **On-device profile:** name, greeting, goals and Arabic level are stored only
  on the iPhone, through a new `ReaderProfileStore` port. The privacy policy is
  updated in the same change (INVARIANT 4).
- **Onboarding text** in 7 languages (below).

## Options

| | A. Native SwiftUI flow, shared step shell (recommended) | B. Restyle the current 3 screens, add the rest as sheets later | C. Web onboarding in a WKWebView |
| --- | --- | --- | --- |
| Performance | One lightweight view per step; nothing heavy on the first frame | Same | WebKit start ≈ 40–80 MB and 0.5–1 s |
| App size | < 300 KB | Smallest | + web bundle |
| Offline | Full | Full | Needs a bundled copy |
| Accessibility / RTL | Dynamic Type, VoiceOver, RTL built in | Same | Separate work |
| Privacy | Everything stays on the device | Same | Same |
| Matches the design | Fully | Partly, for a while | Fully |

Recommend **A**.

## UI text in 7 languages

The repo rule is that iOS text comes from the web's `en.json` through
`make strings`. Plan:

- Add a new `onboarding.*` section (114 keys) to the web's `en`, `ar`,
  `tr`, `es`, `ja`, `id` and `zh` message files.
- Regenerate the strings with `make strings`.
- The app offers only these 7 languages, in onboarding and in Profile.

The 6 non-English versions will be drafted by AI and need review by a native
speaker before release (add-ui-language skill). The pull request will say so.

## How the web does it

The web has no onboarding flow, no Verse of the Day and no reminders.

- Port names are new and iOS-first: `ReaderProfileStore`, `ReminderScheduler`,
  `VerseOfTheDay`.
- Daily goal reuses `ActivityStore.setDailyGoal` (5–180 min), which the
  Dashboard already reads.
- Translation, script and word-by-word choices reuse `ReaderSettings`, which
  the reader already uses.

## Decisions (maintainer, before apply)

1. **Microphone:** screen 10 only explains; the prompt stays at the first take
   (INVARIANT 4 unchanged). The AI model downloads only when the reader first
   practises: no download in onboarding and no launch prefetch. The download
   uses the web's water-fill bar and setup-progress curve.
2. **Languages:** the whole app is limited to the 7 languages.
3. **Verse of the Day:** a fixed rule over all 6236 ayat (see design.md §7).
4. **Sign-in:** Apple and Google both.
5. **Reminders:** full local reminders (daily reminder and Verse of the Day).
6. **Process:** implement without a local build; the maintainer builds and
   runs `make check` on a Mac.

**Setup that is the maintainer's** (Sign in with Apple does nothing until done):
- enable the Apple provider in Supabase
- add the "Sign in with Apple" capability to the App ID
- give Supabase the bundle ID as client ID

## Out of scope

- Reordering Home around the chosen goals (goals are stored now; Home uses
  them in a later change).
- Connecting the "Complete a Khatm" goal to the Ramadan planner.
- A "Download on Wi-Fi only" setting (no download happens in onboarding now).
- In-app account deletion. It is still an App Store blocker. With Sign in with
  Apple it must also revoke the Apple token.
- Translating the other 49 languages.

## Impact

- `FeatureOnboarding` (rewritten).
- `FeatureReader` mic dock (water-fill download bar), `NoorRecitationQuranLab`
  (no launch prefetch; real download progress), `NoorI18n` (7 languages),
  `FeatureProfile` (Apple button).
- `NoorAuth` (Apple).
- `NoorData` ports and adapters (`ReaderProfileStore`, `ReminderScheduler`,
  `VerseOfTheDay`).
- New target `NoorReminders` (UserNotifications adapter).
- `NoorDesign` (onboarding colour tokens).
- `AppContainer` / `RootView` wiring.
- `NoorQuran.entitlements` (`com.apple.developer.applesignin`).
- Web repo: 7 message files and the privacy page.
- The `PrivacyInfo.xcprivacy` declarations, still to be added (App Store audit),
  must list name and email from Apple/Google sign-in.

## Risks

- AI-drafted translations of devotional text can read wrongly. Mitigation:
  native-speaker review before release.
- A 13-step flow can lose readers. Mitigation: Skip on "About you", and
  "Not now" / "Later" / "Continue without an account" on every optional step.
- iOS allows at most 64 pending notifications. Verse of the Day schedules
  30 days ahead and is refilled at each app start.
