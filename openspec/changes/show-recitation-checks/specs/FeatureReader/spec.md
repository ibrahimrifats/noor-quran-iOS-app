## ADDED Requirements

### Requirement: Checks shown after the take
After a single-ayah take with checks, the reader SHALL mark each word that has
a check and offer a sheet that groups them as Letters, Harakat, Long / short
vowels and Tajweed rules. Each item SHALL say what was heard against what the
ayah has, and SHALL carry "Not validated yet" while its check is not
validated. The sheet SHALL show the existing disclaimer (`mic.disclaimer`:
"Automatic feedback can be wrong. When in doubt, check with a teacher.").

### Requirement: One ayah at a time when checks are on
With "Show tajweed checks (beta)" on, AI mode SHALL record one focus ayah
per take (tap a row to choose it; "Next ayah" after a take). With it off, AI
mode SHALL behave as before.

#### Scenario: Setting on, reader opens AI mode
- **WHEN** the reader switches to AI mode in a surah
- **THEN** the first ayah is focused and the mic records only that ayah

#### Scenario: Learner taps a marked word
- **WHEN** the take ended with a `harakat` check on word 3
- **THEN** word 3 is marked, and tapping it opens the sheet at that check

#### Scenario: Arabic interface
- **WHEN** the app language is Arabic
- **THEN** the sheet and its wording are in Arabic and laid out right to left

### Requirement: Where the books state the rule
Under a madd, qalqalah or shadda check, the sheet SHALL show "Where the books
state this rule" with the first citation row whose status is `quoted`,
`bayt`, `on_cited_page` or `located`, as the dataset gives it, and SHALL show
none at the 338 noon-into-ra or lam places.

#### Scenario: Shadda of the word's own spelling
- **WHEN** a shadda check is on a letter that carries no tajweed rule id
- **THEN** no citation is shown

### Requirement: Opt-in setting
Profile → AI recitation SHALL offer "Show tajweed checks (beta)", off by
default, saved on the device.

#### Scenario: Fresh install
- **WHEN** the app is installed and a take ends
- **THEN** no checks are shown
