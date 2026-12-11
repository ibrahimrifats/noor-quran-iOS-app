# Architecture

How the iOS app is built, and how to add a feature without breaking what
already works. The Android app (`noor-quran-android-app`) has the same layers
and the same names, and the web app (`learn-quran-with-ai`) is the reference,
so a feature moves between platforms by name.

## The idea in one picture

```
 Feature* targets (SwiftUI views + @Observable models)   what the reader sees
      │ depend on protocols (ports) only
      ▼
 NoorData ports  ── SurahCatalog, QuranDataFiles, AppConfigSource …
 NoorAudio port  ── RecitationAudio          NoorRecitation ── PronunciationEngine
      ▲ implemented by adapters
      │
 NoorData adapters ──► NoorNetwork (HTTPClient)   NoorStorage (FileStore)
      │                       │                         │
      ▼                       ▼                         ▼
 bundled JSON          web CDN / Supabase Storage   files on the device

 NoorQuran app target (AppContainer)  composition root: the only place that sees every adapter
```

A view model asks a port ("give me the surahs") and never knows whether the
answer came from the bundled copy, the cache or the network. Tests and
previews pass fakes to the same initializer.

## Modules

All code except the app shell lives in one local Swift package,
`Packages/NoorKit`. Its targets are the modules, and `Package.swift` is the
dependency map. The compiler lets a target import only what it declares.

| Target | Holds | May depend on |
| --- | --- | --- |
| `NoorQuran` (app target) | `AppContainer` (wires adapters to ports), `RootView` (navigation), `BuildSecrets` | everything |
| `NoorCommon` | `NoorLog` (one logging facade over `os.Logger`) | nothing |
| `NoorModel` | Plain values: `Surah`, `AyahRef`, `AppConfig`, `TranslationInfo`, `WordTiming` | nothing |
| `NoorNetwork` | `HTTPClient` port, `URLSessionHTTPClient`, `URLPolicy` (HTTPS only), `RetryingHTTPClient` | NoorCommon |
| `NoorStorage` | `FileStore` port, `DiskFileStore` (atomic writes, path guard), cache vs downloads | nothing |
| `NoorData` | Contract DTOs and mappers, the data **ports**, and their adapters | NoorModel, NoorCommon, NoorNetwork, NoorStorage |
| `NoorAudio` | `RecitationAudio` port, `SourceFailover`, `AyahAudioURLs` | NoorModel, NoorCommon |
| `NoorReminders` | `UserNotificationReminderScheduler`: local reminders behind NoorData's `ReminderScheduler` port (the rule for each day's verse, `VerseOfTheDay`, lives in NoorData) | NoorModel, NoorData |
| `NoorAnalyticsFirebase` | `FirebaseAnalyticsTracker`: anonymous usage events behind NoorData's `AnalyticsTracker` port, typed by NoorModel's `AnalyticsEvent` (ADR 0007; catalog in `learn-quran-with-ai/docs/analytics/events.md`) | NoorModel, NoorData, Firebase (`FirebaseAnalyticsCore`, no ad ID) |
| `NoorRecitation` | `PronunciationEngine` port + mock (the Quran Lab SDK adapter comes in a task) | NoorModel |
| `NoorI18n` | UI text **generated** from the web's `en.json` (56 languages), `L10n`, `LocaleDefaults` | NoorModel |
| `NoorDesign` | `NoorTheme`, fonts and shared SwiftUI components | nothing |
| `Feature<Name>` | One screen or flow: views + `@Observable @MainActor` model | NoorModel, NoorData, NoorDesign, NoorI18n, NoorAudio, NoorRecitation |

`make graph` (`scripts/check-module-graph.sh`) checks the declarations:
- A feature never depends on `NoorNetwork`, `NoorStorage` or another feature.
- Core never depends on a feature.
- Navigation between features lives in the app's `RootView`.

**The Xcode project.**
- It uses synchronized folders: a file added under `NoorQuran/` joins the
  app target by itself, so the project file rarely changes.
- New modules are new targets in `Package.swift`, not in the project.
- Add each one to the `NoorKit` product list too, so the app can import it.

**Concurrency.**
- Swift 6 language mode, with strict checking.
- Stateful adapters are `actor`s.
- Stateless ones are `Sendable` structs.
- UI-facing types (`RecitationAudio`, `PronunciationEngine`, view models) are
  `@MainActor`.

## Add a feature: the recipe

1. Read the web version: its port in
   `learn-quran-with-ai/apps/web/src/data/ports/`, and its screen. Reuse the
   names.
2. Add the **port** (a `protocol`, `Sendable`, `async`) in the target it
   belongs to. Give it a doc comment that states the contract, e.g. "nil when
   not found".
3. Add the **adapter** next to it. Test it with the fakes (`FakeHTTPClient`,
   `FixedConfig`, `InMemoryFileStore`).
4. Wire it with one line in `NoorQuran/App/AppContainer.swift`.
5. Add the `Feature<Name>` target to `Package.swift` and to the `NoorKit`
   product. Its model takes ports in `init`; test it with a fake port.
6. UI text: add it to the web's `en.json` first, then run `make strings`. Use
   `L10n.text(.someKey)`, and never write a user-visible literal in Swift.
7. Run `make check`.

## Data and offline

- **Same source as the web** (ADR 0002, web ADR 0008). The contract is
  `learn-quran-with-ai/docs/api/mobile-contract.md`.
- **Offline first, stale-while-revalidate.** `CachedQuranDataFiles.get(_:)`
  never waits on the network while the device has a copy. It tries, in order:
  1. the reader's downloads
  2. the cache, however old. An entry over 1 day old is returned at once and
     refreshed in the background (ETag; a 304 only restarts its date), so the
     next read sees the update
  3. the bundled copy. A mutable bundled file (`manifest.json`,
     `words/manifest.json`) also starts a background refresh
  4. only with no copy at all: each data host from `app-config.json`

  It fails only when no copy exists anywhere. At most one background refresh
  runs per path. A device with no connection is not retried (`.refused`);
  timeouts, lost connections, 429 and 5xx are, up to 3 times.
- **Two storage areas** (`StorageAreas`):
  - `cache` (`Caches/noor-data`): can be rebuilt, and iOS may purge it.
  - `downloads` (`Application Support/noor-downloads`): what the reader chose
    to keep. Updates never delete it.
- **Writes are atomic** (`.atomic`).
- **Remote config** (`RemoteAppConfigSource`, an actor):
  - The bundled copy is used at the first launch.
  - After that, the last good download is used, refreshed at every start.
  - A broken file is ignored. The server can never stop reading.
- **Contract tests.** `make contract` copies the web's real files into
  `Packages/NoorKit/Tests/NoorDataTests/Fixtures/`, and
  `ContractFixturesTests` decodes them all.

## Audio

- **URLs:** `{source}/{SSS}{AAA}.mp3`, from `app-config.json`
  `audio.sources`. EveryAyah comes first, then our backup copy.
- **Failover:** `SourceFailover` ports the web's `source-failover.ts`
  exactly.
  - It moves to the next source on an error, or after `startTimeout` with no
    sound.
  - That deadline is armed only while a next source exists.
- **The player** (`AVPlayer`, `.playback` audio session, Now Playing and
  remote commands) is added by task 010. It implements `RecitationAudio` and
  drives `SourceFailover` through `FailoverPlayer`.
- **Word highlight:** comes from `timings/{n}.json`.

## Recitation practice (on-device AI)

`PronunciationEngine` matches the web's contract. Until the SDK task lands,
`MockPronunciationEngine` stands in. It judges nothing.

The real adapter wraps Quran Lab's `TajweedFormer` Swift package, and its
rules are in `.agents/skills/quranlab-sdk/SKILL.md`:
- App Attest is enabled.
- The model downloads from Quran Lab and is never bundled.
- Audio never leaves the phone.
- Every mistake, highlight or score comes from the skill's documented
  engine and passes its test vectors.

## Security (open source, so assume attackers read the code)

| Concern | What we do |
| --- | --- |
| Secrets | `Config/Secrets.xcconfig` (git-ignored) → `Config/Info.plist` → `BuildSecrets`. Only public client keys ship. The Supabase secret key never goes in the app. |
| Transport | ATS defaults (HTTPS only), with local networking allowed only for the debug web server. `URLPolicy` checks every URL and the final URL after redirects. No cookies, no URL cache. |
| Untrusted input | Typed `Decodable` models, a 32 MB body cap, `SafePath` against path traversal, and tafseer and footnotes shown as plain `Text`, never HTML or Markdown. |
| Sign-in (task) | `ASWebAuthenticationSession` with PKCE, never a WebView. Session in the Keychain (`ThisDeviceOnly`). |
| Privacy | No personal data in logs (`NoorLog`). Recitation audio stays on the device. Bookmarks, progress and settings stay local unless a reviewed migration adds sync. Usage events: only the typed `AnalyticsEvent` catalog, no ad ID, off switch in Profile (ADR 0007). `NoorQuran/PrivacyInfo.xcprivacy` declares them; task 028 reviews it before release. |
| Supply chain | Pinned package versions, Dependabot, CodeQL, gitleaks in CI. |

## Debugging

- **Logs:** subsystem `com.noor.quran` in the Xcode console or Console.app.
  Filter by category (`Data`, `HTTP`, `Audio`, `Config`).
- **Where does X come from?** Open `AppContainer.swift`. Every port is wired
  there.
- **Test against your local web app:** set
  `NOOR_WEB_ORIGIN = http:/$()/localhost:3000` in `Config/Secrets.xcconfig`
  and run `make dev` in the web repo.
- **Tests:**
  - `make test-kit` runs only the package tests, which is fast.
  - Previews take fake ports.
- **Diagnostics screen:** a debug-only screen (task 027) shows the config,
  cache sizes, the last network errors and the audio source.

## Built for millions of readers

The phone does the work, and the servers only serve static files. The reading
path needs no database and no app server:
- static JSON from a CDN, cached on the device and revalidated with ETags
- audio from EveryAyah with our copy as backup

Signed-in features (Ramadan plan sync, profile) are the only server writes,
and they are throttled exactly as on the web.

## Work plan

Features are built from small task files in `docs/tasks/` (see its
`README.md`), in order. Each task names the web code to mirror, the
contract, the exact files and the tests.
