## Why

Noor runs TajweedFormer V4 (4.1.x, phoneme model) on the device. Quran Lab's
leaderboard lists what this model can show: words, letters, harakat,
long/short vowels and tajweed rules. The app already contains the documented
feedback engine (`NoorRecitationQuranLab/RecitationFeedbackEngine.swift`,
its vectors pass in `EngineVectorsTests`), but the learner never sees a
result:

1. **The engine almost never runs.** It needs a take of one ayah, and the
   reader starts every take with all ayat of the surah
   (`ReaderView` → `MicDockView(ayahNumbers: allNumbers)`).
2. **Its result is thrown away.** Only a flag count is kept in
   `lastFeedbackSummary`, which nothing reads.
3. **Madd and shadda get no input.** They need a per-ayah table from Quran
   Lab's `quran-tajweed-phonetics` dataset; the adapter passes none.

GitHub issue: _to be created on approval_.

### What the 4.1 calibration allows today

Read from the published 4.1.5 engine vectors (byte-identical to our fixture,
sha256 `052ca3e1…`), every context:

| Leaderboard column | Engine check(s) | Status in 4.1 |
| --- | --- | --- |
| Letters | `cons_sub`, `cons_del` | unverified |
| Harakat | `vowel_sub`, `vowel_del`, `vowel_ins` | unverified |
| Long / short vowels | `short_to_long`, `long_to_short` | unverified |
| Tajweed: madd | `madd` (lazim class: **off**) | unverified |
| Tajweed: qalqalah | `qalqalah` | unverified |
| Tajweed: shadda | `gemination` | unverified |
| Words | per-word readout (`word` block) | **absent** in 4.1 |
| Ghunna, tafkheem | none | never shown (`ref/engine.md`) |

SDK rule: `unverified` shows only where the learner chose it, labelled "not
validated yet"; `validated` shows by default; `off` never. Statuses are read
at run time from `model.calibration`, so a check Quran Lab validates later
turns on by itself.

**Maintainer decisions (2026-12-11):** learner opt-in setting, off by
default; madd and shadda included.

**Goals (measurable):**

1. **Shown after the take.** With the setting on, checks appear within 1.5 s
   of the take ending for a 75-unit ayah (the mean) on an A12 iPhone,
   computed off the main actor (no hitch > 33 ms).
2. **Correct.** `EngineVectorsTests` keep passing; a new test proves the
   bundled table gives exactly the vectors' `lengthening` and `geminate`
   input for every vectors ayah. Nothing shows when the setting is off or
   `model.calibration` is null.
3. **Light.** App size grows < 3 MB (table, citations, tokens).
4. **Honest wording.** Every item says what was heard against what the ayah
   has, carries "Not validated yet" while unvalidated, and the sheet shows
   the existing disclaimer (`mic.disclaimer`). No word of judgement
   ("wrong", "mistake", "incorrect") about the learner.

**Out of scope:** multi-ayah checks, the per-word readout (absent in 4.1),
ghunna, tafkheem, sets other than `strict`, `client.analytics.reportChecks`,
splitting the 803-line engine file, the portal declaration (`checks_shown`,
needs the maintainer's setup token).

## What changes

- **Data** (`tools/tajweed-table/`, new): a Python script, pinned to exact
  dataset and quran-g2p revisions with sha256 checks, writes three bundled
  resources into `NoorRecitationQuranLab/Resources/TajweedTable/`.
- **Port** (`NoorRecitation`): `RecitationOptions`, `RecitationCheck`,
  `RuleCitation`; events `.checking` and `.checks([RecitationCheck])`;
  `start(_:options:)`.
- **Adapter** (`NoorRecitationQuranLab`): `TajweedTable` loader,
  `CalibrationStatus` reader, `CheckMapper` (pure: engine output → checks),
  wired into `QuranLabPronunciationEngine.finalizeTake`.
- **Setting**: `ReaderSettings.showTajweedChecks` (default false), a toggle
  in Profile.
- **Reader**: with the setting on, AI mode practises **one ayah at a time**
  (focus ayah, tap a row to choose it, "Next ayah" after a take); a
  "Checking…" bar; a "See details" button; `TajweedChecksSheet`; marks under
  the checked words.
- **Strings**: new `tajweedChecks.*` keys in the web repo's `en.json`, then
  `make strings`.

## Options

| | A. Checks as events on the existing engine stream (recommended) | B. Separate `FeedbackService` port called after the take | C. Server-side checking |
| --- | --- | --- | --- |
| Performance | Engine already runs detached after `finish()`; two extra events | Same compute, but heads (MBs of floats) cross a port and are copied | Network round trip per take |
| App size | + table (< 3 MB) | Same | None |
| Offline | Works | Works | Breaks practice offline |
| Privacy | Audio and heads stay on device | Same | **Forbidden**: audio leaves the device; the licence bars running V4 on a server |
| Architecture | SDK types stay in the adapter; screens see plain values | SDK head types leak into the port module | n/a |
| Cost | Free | Free | Server cost |

**Recommendation: A.**

## The web app

`learn-quran-with-ai` has no tajweed-check display (no `unverified`,
`qalqalah` or `checks_shown` in `apps/web/src`). The `RecitationCheck` field
names follow the engine's check ids so the web can reuse them by name.
