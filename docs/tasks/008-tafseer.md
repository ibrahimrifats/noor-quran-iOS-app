# 008 · Tafseer sheet

| | |
| --- | --- |
| Status | open |
| Depends on | 003 |
| Module | NoorData + FeatureReader |
| Who | Any contributor or agent, following this file exactly |

## Goal
Open an ayah's tafseer in the reader's language from the reader.

## Why
Understanding is half of Noor's promise; the web has it.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/app/api/tafseer/[lang]/[slug]/route.ts`
- `learn-quran-with-ai/apps/web/src/lib/quran-data/tafseer-compact.ts` (tafseerByAyah)
- `learn-quran-with-ai/apps/web/src/components/reader/tafseer-sheet.tsx`
- `learn-quran-with-ai/apps/web/src/data/ports/quran-ports.ts` (TafseerReader)
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`GET {api.baseUrl}/api/tafseer/{lang}/{slug}` (openapi.yaml): ranges. Empty list = "coming soon". Cache the whole surah's answer in the cache store under `tafseer/{lang}/{n}.json`. Paragraphs are plain text: never render as HTML/Markdown.

## Files
- Packages/NoorKit/Sources/NoorData/Ports/TafseerReader.swift
- Packages/NoorKit/Sources/NoorData/Adapters/APITafseerReader.swift
- Packages/NoorKit/Sources/FeatureReader/TafseerSheet.swift
- tests

## Port / signature (keep it exactly)
```swift
public protocol TafseerReader: Sendable {
    /// nil when this ayah has no tafseer in `languageCode` yet.
    func forAyah(surah: Surah, ayah: Int, languageCode: String) async throws -> Tafseer?
}
```

## Acceptance criteria
- [ ] Shows source name, description and paragraphs; 'coming soon' when empty.
- [ ] One request per surah per language; later ayat open instantly and offline.
- [ ] Respects `features.tafseer` from app-config (hidden when false).

## Tests to add
- Range expansion (2:6–7 → both ayat get the same entry).
- Empty list → null.
- Cached copy used offline.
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
