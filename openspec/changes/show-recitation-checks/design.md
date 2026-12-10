# Design: show recitation checks

Source of truth for tasks 029–034. Rules come from
`https://sdk.quranlab.ai/skills/quranlab-sdk/ref/engine.md` and
`…/ref/reference.md` (both read 2026-12-11). If anything here seems to
conflict with them, stop and ask the maintainer.

## 1. Data flow

```
ReaderView (AI mode, focus ayah N, setting on)
  └─ MicDockView ─ start(surah, [N], showUnvalidated: true) ─▶ PracticeController
        └─ engine.start([AyahRef], options: RecitationOptions) ─▶ PronunciationEngine (port)
                                                                     │
QuranLabPronunciationEngine (adapter) ◀─────────────────────────────┘
  listen → chunks ─▶ .heard(text)                      live: what was heard only
  chunks end ─▶ .checking                               only when checks will be computed
  finish() → 5 heads
  TajweedTable.entries(surah, ayah)  ─┐
  model.calibration, model.reference ─┼─▶ RecitationFeedbackEngine.evaluate (Task.detached)
  options → optIn set                 ─┘
  Output ─▶ CheckMapper.map(...) ─▶ [RecitationCheck]
  ─▶ .checks([...]) ─▶ .ended
PracticeController: phase .checking → .ended; checks; checkedAyah
  └─ MicDockView "See details (n)" ─▶ TajweedChecksSheet
  └─ AyahRow(markedWords:) underlines checked words
```

## 2. Bundled data (task 029)

Folder `Packages/NoorKit/Sources/NoorRecitationQuranLab/Resources/TajweedTable/`
(added to `Package.swift` as `.copy("Resources/TajweedTable")`):

| File | Content |
| --- | --- |
| `manifest.json` | `{ "dataset_revision", "g2p_revision", "files": {name: sha256}, "tokens_sha256", "ayat": 6236 }` |
| `001.json` … `114.json` | one per surah: `{ "<ayah>": { "l": [...], "g": [...], "q": [...] } }` |
| `rules.json` | `{ "<rule_id>": { "name_ar", "name_en", "row": {…} \| null } }` |
| `tokens.json` | the 38 tokens of the model's vocabulary, index = id |

Per ayah (all unit indices count **without word bars**, like the engine's
`LengtheningEntry.unit` and `geminate`):

- `l`: lengthening entries `[unit, class, [counts], citeRule|null, aaredRule|null]`.
  `class` ∈ `lazim`, `muttasil`, `free`, `fixed2` (engine.md step 11),
  `counts` = the madd phone's `length.scoring`. `citeRule`: the rule id the
  citation uses (engine.md "Which rule id", Lengthening). `aaredRule`:
  `"R189_AARED"` when the unit carries it, else null (used only when the
  engine says `aaredAtStop`).
- `g`: geminate letters `[unit, citeRule|null]` (engine.md "Which rule id",
  Shadda; null for a shadda of the word's own spelling and at the 338
  noon-into-ra/lam places).
- `q`: qalqalah letters `[unit, citeRule]` for units whose rules contain one
  of `R200_QALQALAH_SUGHRA`, `R201_QALQALAH_KUBRA`, `R202_QALQALAH_AKBAR`.

`rules.json` `row` is the first `rule_citations.jsonl` row, in order of
`n`, whose `status` is `quoted`, `bayt`, `on_cited_page` or `located`, with
its fields copied as is: `work`, `work_ar`, `author`, `edition`, `volume`,
`page`, `bayt`, `excerpt`, `url`, `status`, `remark`. Only rules that appear
in some `citeRule` are kept. `R112_STRIP_INITIAL_SHADDA`-like rules with no
such row get `"row": null` (name only).

No Quran text, no phones and no `text` field are written: units come from
`model.reference` at run time.

## 3. Port (`NoorRecitation`, task 031)

```swift
public struct RecitationOptions: Sendable, Equatable {
    /// Show checks whose calibration status is `unverified` or `experimental`.
    public var showsUnvalidatedChecks: Bool
    public init(showsUnvalidatedChecks: Bool = false)
}

public enum CheckCategory: String, Sendable, CaseIterable {
    case letters, harakat, vowelLength, tajweed
}

public enum CheckKind: Sendable, Hashable {
    /// A unit window heard as another: cons_sub, cons_del, vowel_sub,
    /// vowel_del, vowel_ins, short_to_long, long_to_short.
    case heardAs(expected: [Int], heard: [Int])
    /// Lengthening held `count` where the ayah allows `allowed`.
    case madd(count: Int, allowed: [Int])
    case qalqalahNotHeard(letter: Int)
    case shaddaNotHeard(letter: Int)
}

public struct RuleCitation: Sendable, Hashable {
    public let nameAr: String, nameEn: String
    public let work: String?, workAr: String?, author: String?, edition: String?
    public let volume: String?, page: String?, bayt: String?
    public let excerpt: String?   // nil when the row has a `remark`
    public let url: URL?
    public let status: String     // quoted | bayt | on_cited_page | located
}

public struct RecitationCheck: Sendable, Hashable, Identifiable {
    public let id: String            // "\(checkID)@\(unit)"
    public let checkID: String       // engine id: cons_sub … madd, qalqalah, gemination
    public let category: CheckCategory
    public let kind: CheckKind
    public let wordIndex: Int        // 0-based word of the ayah (engine pathWord)
    public let isValidated: Bool
    public let ruleNameAr: String?   // from rules.json; nil when no rule applies
    public let ruleNameEn: String?
    public let citation: RuleCitation?
}
```

`CheckKind` carries **token ids**; the screen turns them into text with the
token list `RecitationCheckText` gets from the adapter (see 5). Token ids:
blank 0, word bar 1, consonants 2–29, ikhfa nasal 30, a 31, i 32, u 33,
aa 34, ii 35, uu 36, foreign 37.

```swift
public enum RecitationEvent: Equatable, Sendable {
    case listening
    case heard(text: String, settled: Bool)
    case checking                          // NEW: take ended, checks computing
    case checks([RecitationCheck], tokens: [String])   // NEW: before .ended
    case ended
    case failed(RecitationFailure)
}

public protocol PronunciationEngine: AnyObject {
    …
    func start(_ ayat: [AyahRef], options: RecitationOptions) -> AsyncStream<RecitationEvent>  // CHANGED
}
public extension PronunciationEngine {
    func start(_ ayat: [AyahRef]) -> AsyncStream<RecitationEvent> { start(ayat, options: .init()) }
}
```

`.checks` carries `tokens` (the 38 token strings from `tokens.json`) so the
feature module can show consonants without importing the adapter and
without Arabic typed into code.

## 4. Mapping rules (`CheckMapper`, task 032)

Input: engine `Output`, the calibration JSON, the context, the table entries
of the ayah, `rules.json`. Output: `[RecitationCheck]` sorted by unit index.

1. **Sites.** For each `SiteResult` with `siteClass["strict"]` = some class
   `c` (non-nil): `expected = site.window`, `heard = site.classes[c].alternative`,
   `kind = .heardAs`, `wordIndex = site.word`, `unit = site.index`.
   Category: `cons_sub`/`cons_del` → letters; `vowel_sub`/`vowel_del`/`vowel_ins`
   → harakat; `short_to_long`/`long_to_short` → vowelLength. No citation.
2. **Madd.** For each `madd.items` with `flagged["strict"] == true` and
   `count["strict"]` non-nil: `kind = .madd(count:, allowed: scoring)`,
   category tajweed, `checkID "madd"` (or `"lazim"` when class is lazim).
   Citation rule: `aaredAtStop` ? table `aaredRule` (else none) : table `citeRule`.
3. **Qalqalah.** Each `qalqalah` with `flagged["strict"] == true`:
   `kind = .qalqalahNotHeard(letter: path[unit])`; citation rule: table `q`.
4. **Shadda.** Each `gemination` with `flagged["strict"] == true`:
   `kind = .shaddaNotHeard(letter: path[unit])`; citation rule: table `g`.
5. `wordIndex` for 2–4 = `output.pathWord[unit]`.
6. `isValidated` = the status read by `CalibrationStatus` for that check
   (`sites.<class>.status`, `madd.status`, `madd.cuts.lazim.status`,
   `qalqalah.status`, `gemination.status` at the context) equals `"validated"`.
7. Citation = `rules.json[ruleId]` → `RuleCitation` (nil when no rule or no
   row: then only the rule name, if any, shows).

The engine itself already hides anything whose status does not allow it
(via `optIn`). `optIn` when `showsUnvalidatedChecks` is true:
`["vowel_sub","vowel_del","vowel_ins","short_to_long","long_to_short",
"cons_sub","cons_del","madd","qalqalah","gemination"]`; when false: `[]`.
Never `insertion`, `lazim`, `word`.

## 5. Text on screen (task 034)

`RecitationCheckText` (in `FeatureReader`) builds one line per check:

| Kind | String key | Arguments |
| --- | --- | --- |
| `heardAs`, heard not empty, same length or longer | `tajweedChecks.heardInstead` | heard, expected |
| `heardAs`, heard empty or shorter (a deletion) | `tajweedChecks.notHeard` | expected |
| `madd` | `tajweedChecks.maddHeld` | count, allowed joined with ", " |
| `qalqalahNotHeard` | `tajweedChecks.qalqalahNotHeard` | letter |
| `shaddaNotHeard` | `tajweedChecks.shaddaNotHeard` | letter |

A token list renders as: consonant ids 2–29 → `tokens[id]` (from the event);
30 → `tajweedChecks.sounds.nasal`; 31–36 → `tajweedChecks.sounds.a|i|u|aa|ii|uu`;
joined with " + ". Never type Arabic letters or harakat into Swift.

## 6. Reader behaviour (tasks 033–034)

- Setting off: AI mode exactly as today (all ayat, no checks).
- Setting on: AI mode keeps a **focus ayah** (`@State focusAyah: Int`,
  starts at the first ayah). The focused `AyahRow` gets an accent border;
  tapping a row in AI mode focuses it. The mic starts `[focusAyah]` with
  `showsUnvalidatedChecks: true`.
- After `.checking` the dock shows "Checking…" with a spinner.
- After `.ended`: if checks are not empty, "See details (n)" opens
  `TajweedChecksSheet`; there is always a "Next ayah" button (when one
  exists) that moves focus and resets the controller.
- Marked words: `AyahRow(markedWords: Set<Int>)`; when non-empty and
  `model.arabicWords(for:)` has as many words as the engine's word count,
  the row renders words with `WordGrid` and an accent underline under marked
  ones. Count mismatch: no marks (the sheet still lists "Word n").
- Sheet: sections in `CheckCategory` order with titles; each row: word
  (Arabic word from `arabicWords` when counts match, else "Word n"), the
  line from section 5, the badge "Not validated yet" when not validated,
  then for tajweed rows with a rule: rule name (`name_ar` when the app
  language is Arabic, else `name_en`) and, with a citation, a disclosure
  "Where the books state this rule" showing work, edition, volume/page,
  bayt, excerpt, link and the status in words. Footer: `mic.disclaimer`.

## 7. Strings (task 033)

Add to `learn-quran-with-ai/apps/web/src/i18n/messages/en.json`, a new
top-level object `"tajweedChecks"` (exact English below), then run
`make strings` in this repo. Translations for `ar`, `tr`, `es`, `ja`, `id`,
`zh` go into those files in the web repo (AI-drafted, mark for native
review in the PR); other languages fall back to English.

```json
"tajweedChecks": {
  "settingTitle": "Show tajweed checks (beta)",
  "settingBody": "After you recite one ayah, see where the AI heard something different: letters, harakat, vowel length, madd, qalqalah and shadda. These checks are not validated yet and can be wrong.",
  "focusHint": "Tap an ayah to practise it",
  "checking": "Checking…",
  "seeDetails": "See details ({count})",
  "nothingFlagged": "No checks flagged in this ayah",
  "nextAyah": "Next ayah",
  "sheetTitle": "What the AI heard",
  "word": "Word {number}",
  "notValidated": "Not validated yet",
  "heardInstead": "Heard {heard} where the ayah has {expected}",
  "notHeard": "{expected} was not heard",
  "maddHeld": "Held about {count} counts where {allowed} are expected",
  "qalqalahNotHeard": "Qalqalah not heard on {letter}",
  "shaddaNotHeard": "Shadda not heard on {letter}",
  "citationTitle": "Where the books state this rule",
  "categories": {
    "letters": "Letters",
    "harakat": "Harakat",
    "vowelLength": "Long / short vowels",
    "tajweed": "Tajweed rules"
  },
  "sounds": {
    "a": "fatha",
    "i": "kasra",
    "u": "damma",
    "aa": "long fatha (ā)",
    "ii": "long kasra (ī)",
    "uu": "long damma (ū)",
    "nasal": "ikhfa nasal"
  },
  "citationStatus": {
    "quoted": "The quoted words are on this page",
    "bayt": "The cited bayt is on this page",
    "onCitedPage": "This page holds the rule's terms",
    "located": "Found in this work by the rule's terms"
  }
}
```

## 8. Risks

- **Long ayat** (672 units ≈ 20 s single-thread per the docs): the dock
  shows "Checking…"; the engine runs detached; `cancel()` drops the result.
- **False alarms**: unverified checks, so opt-in, labelled, `strict` only.
- **No vectors for 4.1.3**: unit tests use the 4.1.5 file; the debug live
  check is out of scope here.
- **Reference vs table drift**: the adapter skips madd/shadda/qalqalah
  entries for an ayah when the table's `manifest.json` `tokens_sha256`
  differs from the calibration's `tokens_sha256`, and logs it in debug.
