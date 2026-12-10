# 031 · Recitation checks in the port

| | |
| --- | --- |
| Status | done |
| Depends on | 026 |
| Module | NoorRecitation (+ the two conformers' signatures) |
| Who | Open: the port change below is approved by the maintainer; apply it exactly |

## Goal
Let a take report checks to the screens, without the screens knowing the SDK.

## Read first
- `openspec/changes/show-recitation-checks/design.md` §3 (types: copy exactly)
- `Packages/NoorKit/Sources/NoorRecitation/PronunciationEngine.swift`

## Files
- `Packages/NoorKit/Sources/NoorRecitation/PronunciationEngine.swift`: `RecitationOptions`, new events, `start(_:options:)` + extension
- `Packages/NoorKit/Sources/NoorRecitation/RecitationCheck.swift` (new): `CheckCategory`, `CheckKind`, `RuleCitation`, `RecitationCheck`
- `Packages/NoorKit/Sources/NoorRecitation/MockPronunciationEngine.swift`
- `Packages/NoorKit/Sources/NoorRecitationQuranLab/QuranLabPronunciationEngine.swift`: signature only (`start(_ ayat:, options:)`, store `options` in a private var; no behaviour change yet)
- `Packages/NoorKit/Tests/FeatureReaderTests/PracticeControllerTests.swift`: `DownloadingEngine` signature only
- `Packages/NoorKit/Tests/NoorRecitationTests/MockPronunciationEngineTests.swift` (new) and a `NoorRecitationTests` test target in `Package.swift` (dependencies: `NoorRecitation`, `NoorModel`)

## Port / signature (keep exactly)
As design §3. `RecitationEvent` stays `Equatable`, so `RecitationCheck`,
`CheckKind` and `RuleCitation` are `Hashable`. All public types get public
memberwise `init`s.

## Mock behaviour
- `start(_:options:)` yields `.listening`.
- `stop()`: when `options.showsUnvalidatedChecks` is true, yield `.checking`,
  then `.checks(MockPronunciationEngine.sampleChecks, tokens: MockPronunciationEngine.sampleTokens)`,
  then `.ended`; otherwise only `.ended`.
- `sampleTokens`: 38 entries for previews only, Latin, no Arabic:
  `["", "|", "ʔ","b","t","th","j","ḥ","kh","d","dh","r","z","s","sh","ṣ","ḍ","ṭ","ẓ","ʕ","gh","f","q","k","l","m","n","h","w","y", "ñ", "a","i","u","aa","ii","uu", "?"]`
  (comment: preview stand-in; the real app uses the model's tokens).
- `sampleChecks`: one of each category, `isValidated: false`:
  `cons_sub` heardAs `[13, 31]`→`[15, 31]` word 0; `vowel_sub` heardAs `[24, 32]`→`[24, 31]` word 1;
  `short_to_long` heardAs `[11, 31]`→`[11, 34]` word 2; `madd` count 2 allowed `[4, 5]` word 2;
  `gemination` shaddaNotHeard letter 24 word 1.

## Acceptance criteria
- [ ] Existing callers of `start(_:)` compile through the extension.
- [ ] Mock tests: opted in → events in the order listening, checking, checks(5), ended; not opted in → listening, ended.

## Done when
- [ ] `make check` passes. Status `done`, index row ticked.

## Do not
- Import TajweedFormer in `NoorRecitation`.
- Put Arabic characters in Swift source.
- Add AI attribution anywhere.
