# 032 · Adapter sends checks

| | |
| --- | --- |
| Status | done |
| Depends on | 030, 031 |
| Module | NoorRecitationQuranLab |
| Who | Open (design approved). Touches the Quran Lab SDK: follow `AGENTS.md` "Quran Lab SDK" first (version check) |

## Goal
After a single-ayah take, turn the engine's strict flags into
`RecitationCheck`s and send them before `.ended`.

## Read first
- `openspec/changes/show-recitation-checks/design.md` §1, §4 (mapping rules: follow exactly)
- https://sdk.quranlab.ai/skills/quranlab-sdk/ref/engine.md ("What may show", "Which rule id")
- `QuranLabPronunciationEngine.swift` (`start`, `finalizeTake`)

## Files
- `Packages/NoorKit/Sources/NoorRecitationQuranLab/CheckMapper.swift` (new, pure)
- `Packages/NoorKit/Sources/NoorRecitationQuranLab/QuranLabPronunciationEngine.swift`
- `Packages/NoorKit/Tests/NoorRecitationQuranLabTests/CheckMapperTests.swift` (new)

## Signatures (keep exactly)
```swift
public enum CheckMapper {
    /// Which checks may show beyond `validated` (design §4).
    public static func optIn(for options: RecitationOptions) -> Set<String>
    public static func map(
        output: RecitationFeedbackEngine.Output,
        status: CalibrationStatus,
        ayah: AyahTajweed,
        rule: (String) -> RuleInfo?
    ) -> [RecitationCheck]
}
```

## Adapter changes
1. Hold one `TajweedTable` (created lazily, first take).
2. In `start(_:options:)`, after the `session.chunks` loop: if
   `!Task.isCancelled`, the take is one ayah and `model.calibration != nil`,
   yield `.checking`.
3. `finalizeTake` returns `[RecitationCheck]?` (nil = engine did not run).
   Pass to `RecitationFeedbackEngine.Input`: `lengthening`/`geminate` from
   `table.ayah(...)` **only when** `table.tokensSHA256 == CalibrationStatus.tokensSHA256`
   (else empty, and `NoorLog.debug` the mismatch); `optIn: CheckMapper.optIn(for: options)`;
   presets stay `["strict"]`. Run `evaluate` detached as today. Then
   `CheckMapper.map` (rules looked up before, outside the detached task, or
   pass a prepared dictionary: the closure must not cross actors).
4. When it returned non-nil and the task is not cancelled: yield
   `.checks(checks, tokens: table.tokens)` (also when `checks` is empty), then `.ended`.
5. Delete `lastFeedbackSummary` (nothing reads it).
6. `reportRecited` stays as it is.

## Acceptance criteria
- [ ] `optIn(for: .init(showsUnvalidatedChecks: true))` is exactly the 10 ids of design §4; `false` → empty.
- [ ] On every fixture case with heads, run the engine with the case's own `opt_in` and input, then `map`: the number of site checks equals `must_flag.strict` count, each with `expected == window` and `heard == alternative` of its class; every madd/qalqalah/gemination item flagged at `strict` gives one check; `wordIndex == pathWord[unit]`; all `isValidated == false`.
- [ ] A madd check of a `free` entry with `aaredAtStop` uses `maddAaredRule`, else `maddCiteRule`.
- [ ] No check comes from live chunks; no decoded text is compared with anything.

## Done when
- [ ] `EngineVectorsTests` still pass unchanged. `make check` passes. Status `done`, index row ticked.

## Do not
- Change `RecitationFeedbackEngine` or any threshold. No numbers from the calibration in code.
- Flag ghunna, tafkheem, `insertion`, `lazim` (unless validated) or `word`.
- Add AI attribution anywhere.
