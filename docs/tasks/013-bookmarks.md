# 013 · Bookmarks (saved ayat)

| | |
| --- | --- |
| Status | open |
| Depends on | 003 |
| Module | NoorStorage + FeatureSaved (new) |
| Who | Any contributor or agent, following this file exactly |

## Goal
Save, note, tag and list ayat, on the device only.

## Why
Same as the web's Saved tab.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/reader/bookmarks.ts` (format, 500 limit)
- `learn-quran-with-ai/apps/web/src/components/saved/`
- `learn-quran-with-ai/apps/web/src/data/ports/planned-ports.ts` (BookmarkStore)
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Device only, never uploaded (privacy page says so). Up to 500 items like the web.

## Files
- Packages/NoorKit/Sources/NoorStorage/: SwiftData @Model BookmarkRecord + versioned schema (VersionedSchema, migrations append-only)
- Packages/NoorKit/Sources/NoorData/Ports/BookmarkStore.swift + SwiftDataBookmarkStore
- Packages/NoorKit/Sources/FeatureSaved/
- tests (in-memory ModelContainer)

## Port / signature (keep it exactly)
```swift
public protocol BookmarkStore: Sendable {
    func all() -> AsyncStream<[Bookmark]>
    func toggle(_ ayah: AyahRef) async throws
    func update(_ bookmark: Bookmark) async throws
}
```

## Acceptance criteria
- [ ] Bookmark icon on each ayah toggles; Saved tab lists newest first.
- [ ] Notes and tags editable; the 501st bookmark shows the limit message.
- [ ] Survives restart; included in device backup.

## Tests to add
- Toggle twice = removed.
- Limit 500.
- Schema migration test file exists (empty v1).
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
