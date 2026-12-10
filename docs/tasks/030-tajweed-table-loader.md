# 030 · TajweedTable loader and calibration status reader

| | |
| --- | --- |
| Status | done |
| Depends on | 029 |
| Module | NoorRecitationQuranLab |
| Who | Open (design approved: `openspec/changes/show-recitation-checks/`) |

## Goal
Read the bundled table and the calibration's check statuses, with tests.

## Read first
- `openspec/changes/show-recitation-checks/design.md` §2 and §4 rule 6
- `Packages/NoorKit/Sources/NoorRecitationQuranLab/RecitationFeedbackEngine.swift` (`LengtheningEntry`, `Input`)
- `Packages/NoorKit/Tests/NoorRecitationQuranLabTests/EngineVectorsTests.swift` (how the fixture is read)

## Files
- `Packages/NoorKit/Sources/NoorRecitationQuranLab/TajweedTable.swift` (new)
- `Packages/NoorKit/Sources/NoorRecitationQuranLab/CalibrationStatus.swift` (new)
- `Packages/NoorKit/Tests/NoorRecitationQuranLabTests/TajweedTableTests.swift` (new)
- `Packages/NoorKit/Tests/NoorRecitationQuranLabTests/CalibrationStatusTests.swift` (new)

## Signatures (keep exactly)
```swift
public struct AyahTajweed: Sendable, Equatable {
    public let lengthening: [RecitationFeedbackEngine.LengtheningEntry]
    public let geminate: [Int]
    public let maddCiteRule: [Int: String]    // unit → rule id
    public let maddAaredRule: [Int: String]   // unit → "R189_AARED"
    public let geminateCiteRule: [Int: String]
    public let qalqalahCiteRule: [Int: String]
    public static let empty: AyahTajweed
}

public struct RuleInfo: Sendable, Equatable {
    public let nameAr: String
    public let nameEn: String
    public let row: [String: String]?   // the citation row's fields, as strings
}

public actor TajweedTable {
    public init(bundle: Bundle = .module)
    /// The model vocabulary (38 strings, index = token id).
    public nonisolated let tokens: [String]
    public nonisolated let tokensSHA256: String
    /// Loads that surah's file on first use and keeps it in memory.
    public func ayah(surah: Int, ayah: Int) -> AyahTajweed
    public func rule(_ id: String) -> RuleInfo?
}

public struct CalibrationStatus: Sendable {
    public init(calibrationJSON: Data, context: String) throws
    /// "validated" | "experimental" | "unverified" | "off".
    /// check: a site class, or "madd", "lazim", "qalqalah", "gemination", "word".
    public func status(of check: String) -> String
    public var tokensSHA256: String? { get }
}
```

`tokens` and `tokensSHA256` are read synchronously in `init` from
`tokens.json` and `manifest.json` (small files). Missing or corrupt files:
`tokens = []`, `ayah` returns `.empty`, `rule` returns nil: never crash, never
`!` / `try!`. Use `JSONSerialization` (arrays are mixed types). Numbers in
`row` (`page`, `volume`) become strings.

`CalibrationStatus.status(of:)`: site classes → `contexts.<ctx>.sites.<c>.status`;
`madd` → `madd.status`; `lazim` → `madd.cuts.lazim.status`;
`qalqalah`, `gemination`, `word` → `<name>.status`; anything missing → `"off"`.

## Acceptance criteria
- [ ] For every `clean` case of the fixture: `ayah(surah:ayah:)` gives `lengthening` and `geminate` equal to the case's `input` (same order).
- [ ] `tokens.count == 38`, `tokensSHA256 == "66fe6eb8…"` and equals the fixture calibration's `tokens_sha256`.
- [ ] With the fixture calibration at `c16_l128`: every site class and `madd`, `qalqalah`, `gemination` → `"unverified"`; `lazim` → `"off"`; `word` → `"off"`; `"nonsense"` → `"off"`.
- [ ] Every `rule(...)` row that exists has a `status` in `quoted`, `bayt`, `on_cited_page`, `located`.

## Done when
- [ ] `make check` passes. Status `done`, index row ticked.

## Do not
- Read the dataset or the network. Only bundled files.
- Change `RecitationFeedbackEngine`.
- Add AI attribution anywhere.
