# 004 · Reader settings store

| | |
| --- | --- |
| Status | open |
| Depends on | nothing |
| Module | NoorStorage |
| Who | Any contributor or agent, following this file exactly |

## Goal
Persist the reader's settings on the device with the same fields and defaults as the web.

## Why
Translation choice, script, font sizes and toggles must survive restarts; many later tasks read them.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/reader/reader-settings.ts` (fields, zod schema, defaults per screen size)
- `learn-quran-with-ai/apps/web/src/lib/reader/arabic-script.ts` (default script per language)
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Device only. Never uploaded (INVARIANTS: privacy).

## Files
- Packages/NoorKit/Sources/NoorModel/ReaderSettings.swift (Codable struct + defaults)
- Packages/NoorKit/Sources/NoorStorage/SettingsStore.swift (protocol) and UserDefaultsSettingsStore.swift (JSON in one UserDefaults key)
- NoorQuran/App/AppContainer.swift (wire)
- Packages/NoorKit/Tests/NoorStorageTests/ReaderSettingsTests.swift

## Port / signature (keep it exactly)
```swift
public protocol SettingsStore: Sendable {
    func current() async -> ReaderSettings
    func update(_ change: @Sendable (inout ReaderSettings) -> Void) async
    func changes() -> AsyncStream<ReaderSettings>
}
```

## Acceptance criteria
- [ ] Same fields as the web's reader settings: showArabic, showTranslation, showTransliteration, showWordByWord, translationByLanguage, wordByWordByLanguage, arabicScript, arabicFontSize, translationFontSize.
- [ ] Defaults match the web (phone: Arabic 24, translation 14; script from `LocaleDefaults`).
- [ ] Corrupt stored data falls back to defaults field by field, never crashes.
- [ ] Font sizes are clamped to the web's ranges.

## Tests to add
- Defaults for `bn` use IndoPak, for `en` Uthmani.
- Round trip save/load.
- Corrupt JSON → defaults.
- Use the existing fakes: `FakeHTTPClient`, `FixedConfig` (NoorDataTests) and `InMemoryFileStore` (NoorStorage).

## Done when
- [ ] `make check` passes.
- [ ] New ports are wired in `NoorQuran/App/AppContainer.swift` only.
- [ ] UI text comes from `NoorI18n` (generated: `L10n.text(.homeTitle)`, keys in `L10nKeys.swift`).
- [ ] This file's Status is set to `done` and the index row is ticked.

## Do not
- Change a port signature given in this task, the data contract or `INVARIANTS.md`. If one seems wrong, stop and ask.
- Edit Quran text or translations, or show AI-generated religious content (INVARIANTS #1, #2).
- Write a user-visible string in code. Add it to the web's `en.json`, then run `make strings`.
- Call the network or the disk from a screen. Screens use ports only.
- Add a dependency that isn't listed here without asking. Pin every version you add.
- Upload anything the privacy page doesn't list (bookmarks, activity, settings, audio stay on the device).
- Add AI attribution anywhere (commits, files, PRs).
