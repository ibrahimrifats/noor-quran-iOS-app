# 026 · Quran Lab TajweedFormer adapter

| | |
| --- | --- |
| Status | open |
| Depends on | 025 |
| Module | NoorRecitationQuranLab (new target) |
| Who | **Architect review**: write the plan, then stop and ask the maintainer before coding |

## Goal
Replace the mock with the real on-device engine.

## Why
The AI practice feature.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/pronunciation/` (tajweedformer-model.ts, tajweedformer-engine.ts, recitation-judge.ts, device-profile.ts)
- `AGENTS.md → Quran Lab SDK block`
- `.agents/skills/quranlab-sdk/SKILL.md`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
Follow the skill exactly: check `https://api.quranlab.ai/v1/sdk/latest` first, install only with the maintainer's yes, an app key bound to com.noor.quran with attestation, model never bundled, feedback only from `ref/engine.md` with its test vectors in this repo's tests.

## Files
- TajweedFormer Swift package at the version the skill names; App Attest capability
- QuranLabPronunciationEngine conforms to PronunciationEngine
- engine vectors test

## Port / signature (keep it exactly)
```swift
PronunciationEngine (exists; do not change it without the architect)
```

## Acceptance criteria
- [ ] Everything the skill's setup check lists passes.
- [ ] No diff of decoded text against the ayah anywhere.
- [ ] Works offline once the model is downloaded.

## Tests to add
- The engine vectors from the skill.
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
