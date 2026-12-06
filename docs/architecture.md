# Architecture

How the iOS app is built, and how to add features without breaking what
already works. It mirrors the web app (`learn-quran-with-ai/docs/architecture.md`)
so a feature can move between platforms with the same names.

## The idea in one picture

```
 Screens / view models          UI/                      (iOS UI)
        │  depend on
        ▼
 Ports (interfaces)             Data/Ports/              (what the UI needs)
        ▲  implemented by
        │
 Adapters                       Data/Adapters/           (how it is done)
        │  use
        ▼
 Sources                        bundled JSON, the web app's CDN, SwiftData or files in Application Support, Quran Lab SDK

 Composition root               Data/Services            (wires adapters to ports)
```

Screens call `Services.surahs.list()`. They never touch a file reader,
HTTP client or database. Only `Services` decides which adapter backs each
port, so tests and previews swap in fakes.

## SOLID, applied here

| Principle | Where you see it |
| --- | --- |
| **S**ingle responsibility | `SurahCatalog` only lists surahs. A reader port builds one surah with its translation. |
| **O**pen/closed | A new feature is a new port, a new adapter and one line in `Services`. |
| **L**iskov substitution | Any `SurahCatalog` (bundled, CDN, database, fake) replaces another: each honours "returns nil when not found". |
| **I**nterface segregation | Small ports (`SurahCatalog`, `TafseerReader`, `BookmarkStore`…), not one big repository. |
| **D**ependency inversion | Adapters receive their sources through the constructor; view models receive ports. |

## Layers

| Layer | Location | Notes |
| --- | --- | --- |
| Model | `NoorQuran/Model/` | Plain value types. Data holds codes (`"hal"`), the UI holds labels. |
| Ports | `NoorQuran/Data/Ports/` | Swift `protocol` (`Sendable`), small, `async`. |
| Adapters | `NoorQuran/Data/Adapters/` | `struct`/`final class X: Port`. Fall back instead of failing (English when a translation is missing). |
| Composition root | `NoorQuran/Data/Services` | The only place adapters are created. |
| UI | `NoorQuran/UI/` | SwiftUI views in `NoorQuran/UI/<Feature>/`; ports are passed in (default `Services.x`) so previews and tests can inject fakes. |

## Data and offline

- **Same source as the web.** Quran text and translations are per-surah static
  JSON (the web app's `public/quran/`, or its CDN). The app downloads them
  once and keeps them on the device; first launch can ship a bundled copy.
- **Downloads are idempotent and resumable.** A file already on disk is
  skipped, a failure doesn't stop the rest, an interrupted job continues.
- **Two kinds of storage:** cache (safe to rebuild) and the reader's own
  downloads (translations, tafseer, audio, the AI model), which updates never
  delete.
- **The AI runs on the device** (Quran Lab TajweedFormer, Swift package `TajweedFormer`). Recitation
  checking costs no server CPU and sends no audio anywhere.

## Built for millions of readers

The phone does the work and the servers serve static files. The reading path
never needs a database or an app server: static JSON from a CDN, cached on the
device. Signed-in features (bookmarks sync, progress) are the only server
writes, and they are throttled and batched.

## Planned features (same contracts as the web)

| Feature | Port |
| --- | --- |
| Surah reader with translation | `ScriptureReader` |
| Tafseer | `TafseerReader` |
| Word-by-word, dictionary, verb forms | `WordByWordReader`, `Dictionary`, `VerbConjugator` |
| Bookmarks and reading progress | `BookmarkStore` |
| Recitation practice | `PronunciationEngine` (Quran Lab SDK adapter + mock) |
| Audio recitation with word sync | `RecitationAudio` |

Before adding a port, check the web app's `apps/web/src/data/ports/` and reuse
its name and contract.
