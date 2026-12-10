# 034 · Reader: focus ayah, checks sheet, word marks

| | |
| --- | --- |
| Status | done |
| Depends on | 031, 033 (032 for the real engine; the mock is enough to build) |
| Module | FeatureReader |
| Who | Open (design approved) |

## Goal
With the setting on, the learner practises one ayah, sees "Checking…", then
the checks: marked words and a sheet grouped as Letters, Harakat, Long /
short vowels, Tajweed rules.

## Read first
- `openspec/changes/show-recitation-checks/design.md` §5, §6 (behaviour and text: follow exactly)
- `.agents/skills/ios-swiftui-coding/SKILL.md`
- `FeatureReader/ReaderView.swift`, `MicDockView.swift`, `PracticeController.swift`, `AyahRow.swift`, `WordGrid.swift`

## Files
- `PracticeController.swift`: `PracticePhase.checking`; `public private(set) var checks: [RecitationCheck]`, `checkTokens: [String]`, `checkedAyah: Int?`; `start(surah:ayahNumbers:showUnvalidatedChecks: Bool = false)` passes `RecitationOptions`; handle `.checking` and `.checks`; `reset()` clears them; `checkedAyah` = the single ayah when one was started
- `RecitationCheckText.swift` (new): pure `struct RecitationCheckText { init(tokens: [String]); func line(for: RecitationCheck) -> String; func sounds(_ ids: [Int]) -> String; func letter(_ id: Int) -> String }` per design §5
- `TajweedChecksSheet.swift` (new): the sheet of design §6, `#Preview` with `MockPronunciationEngine.sampleChecks`/`sampleTokens`, light, dark, Arabic
- `MicDockView.swift`: checking bar (`ProgressView` + `tajweedChecks.checking`); ended bar: "See details (n)" when `checks` not empty, else `tajweedChecks.nothingFlagged` when the engine ran; "Next ayah" when a next ayah exists; idle hint `tajweedChecks.focusHint` when checks are on. Split into a second file if it passes 300 lines
- `ReaderView.swift`: `@State focusAyah: Int?`; set to the first ayah when entering AI mode with `model.settings.showTajweedChecks`; pass `[focusAyah]` (else `allNumbers` as today) and `showUnvalidatedChecks: model.settings.showTajweedChecks`; row tap focuses (AI mode only); `.sheet` for the checks; `markedWords` for `practice.checkedAyah`
- `AyahRow.swift`: `isFocused: Bool = false` (accent border, `NoorTheme.accent`), `markedWords: Set<Int> = []`, `onFocus: (() -> Void)? = nil`; when `markedWords` is not empty (ReaderView passes it only under the rule in "Word marks" below), render with `WordGrid`; ReaderView passes `model.arabicWords(for:)` for that row even when word-by-word is off
- `WordGrid.swift`: `WordItem.isMarked` → underline in `NoorTheme.warn` (also an underline, not color alone)
- Tests in `Packages/NoorKit/Tests/FeatureReaderTests/`: `PracticeController` with a fake engine (events → phase/checks), `RecitationCheckText` (each kind, deletions, token rendering)

## Word marks: when to show them
`wordIndex` counts the words of `model.reference`, which usually but not
always split like the displayed text. Show marks (and the Arabic word in the
sheet) only when every check's `wordIndex < arabicWords.count`; otherwise no
marks, and the sheet says "Word n". Do not add any other matching.

## Acceptance criteria
- [ ] Setting off: AI mode behaves exactly as before (same `start` arguments, no new UI).
- [ ] Setting on: first ayah focused; tap another row → focus moves; mic records only the focused ayah.
- [ ] After a take with checks: words underlined, "See details (n)" opens the sheet at the right sections; every unvalidated row shows "Not validated yet"; the footer shows `mic.disclaimer`.
- [ ] Tajweed rows with a citation show "Where the books state this rule" and the status in words; rows without one show the rule name only (or nothing).
- [ ] No string says "wrong", "mistake" or "incorrect" about the learner.
- [ ] RTL (Arabic), Dynamic Type XXL, VoiceOver labels on the new buttons; `#Preview` for the sheet and dock states.
- [ ] No hitch when the sheet opens (no work in `body` beyond formatting).

## Done when
- [ ] `make check` passes. Status `done`, index row ticked.

## Do not
- Import `NoorRecitationQuranLab` or TajweedFormer in FeatureReader.
- Compute anything from `heardText` (it is only shown).
- Type Arabic letters or harakat into Swift.
- Add AI attribution anywhere.
