---
name: feature-design
description: Use when adding a feature, refactoring, or changing architecture in Noor's iOS app, for example the surah reader, translations, tafseer, bookmarks, audio or recitation practice.
---

# Feature design (planned work)

Planned work goes through OpenSpec, so the plan is reviewable before code exists.

1. **Define.** Link or create a GitHub issue. Create an OpenSpec change with the `openspec-propose` skill. The proposal needs a measurable goal, for example "surah opens in < 300 ms on a low-end phone" or "app size grows < 2 MB".
2. **Look at the web app first.** The same feature may exist in `learn-quran-with-ai` (`apps/web/src/data/ports/`, `openspec/changes/`). Reuse its port names, data format and decisions.
3. **Generate.** List 2–3 real options. Never stop at the first idea.
4. **Evaluate.** Compare on performance, app size, offline behaviour, accessibility, i18n/RTL, privacy and cost. Recommend one. **Stop and wait for the maintainer's approval.**
5. **Implement.** Use `openspec-apply-change`. Small steps; `make check` passes after each one. For a data feature follow `add-data-feature`: port → adapter → one line in `Services`.
6. **Review.** Measure against the goal. Archive with `openspec-archive-change`. If the architecture changed, add an ADR in `docs/adr/`. Close the issue.

## Where things go

| Kind of change | Location |
| --- | --- |
| Data shapes | `NoorQuran/Model/` |
| Data contract (port) | `NoorQuran/Data/Ports/` |
| Implementation (adapter) | `NoorQuran/Data/Adapters/` |
| Wiring | `NoorQuran/Data/Services`, and only there |
| Screens | SwiftUI views in `NoorQuran/UI/<Feature>/`; ports are passed in (default `Services.x`) so previews and tests can inject fakes |
| UI text | NoorQuran/Localizable.xcstrings (String Catalog; Xcode extracts SwiftUI literals into it) |
| Tests | Swift Testing (`@Test` in `NoorQuranTests/`, with fakes) |

Read `docs/architecture.md` and `INVARIANTS.md` before proposing.
