## ADDED Requirements

### Requirement: Checks come only from the documented engine
Every recitation check shown to the learner SHALL come from
`RecitationFeedbackEngine` run on the whole take after it ended, with the
loaded model's `calibration` and `reference`, at the `strict` set. No check
SHALL come from live chunks, a comparison of decoded text with the ayah, or a
threshold written in code.

#### Scenario: No calibration
- **WHEN** the loaded model has no `calibration`
- **THEN** no check is sent and the reader shows only what was heard

#### Scenario: Several ayat in one take
- **WHEN** a take covers more than one ayah
- **THEN** no check is sent

### Requirement: Status decides what shows
A check SHALL be sent when its calibration status is `validated`, or when it
is `unverified` or `experimental` and the learner turned on "Show tajweed
checks (beta)". A check with status `off` SHALL never be sent. Ghunna and
tafkheem SHALL never be sent.

#### Scenario: Setting off with the 4.1 calibration
- **WHEN** the setting is off and every check in the calibration is `unverified`
- **THEN** the take ends with no checks

#### Scenario: Setting on
- **WHEN** the setting is on and the engine flags a `cons_sub` at the strict set
- **THEN** a `letters` check is sent with `isValidated` false

### Requirement: Madd and shadda use the dataset table
Lengthening and gemination SHALL read their entries from the bundled tajweed
table built from `quran-tajweed-phonetics`. An ayah missing from the table
SHALL get no madd or shadda check.

#### Scenario: Engine vectors with the table's input
- **WHEN** `EngineVectorsTests` run every case with heads
- **THEN** madd, qalqalah and gemination values and flags match within tolerance
