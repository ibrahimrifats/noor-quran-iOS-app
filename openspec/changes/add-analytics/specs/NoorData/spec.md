## ADDED Requirements

### Requirement: Only catalogued, anonymous events
The app SHALL send only the events of `AnalyticsEvent`, which match
`learn-quran-with-ai/docs/analytics/events.md`. No event SHALL carry a name,
email, typed text, recitation audio, the result for a single word, a user ID
or a precise location. Every event name SHALL be snake_case, at most 40
characters and not reserved by Firebase; at most 25 parameters, string values
at most 100 characters.

#### Scenario: A long value
- **WHEN** a translation id longer than 100 characters is reported
- **THEN** it is cut to 100 characters

### Requirement: The reader's switch
Analytics SHALL be on by default and SHALL stop at once when the reader turns
"Share anonymous usage data" off in Profile, including events buffered before
Firebase started. The choice SHALL survive relaunch. Nothing SHALL be
collected before the app applies the saved choice.

#### Scenario: Off before Firebase starts
- **WHEN** the saved choice is off and the app launches
- **THEN** the events buffered during launch are dropped and Firebase collection stays off

### Requirement: No cost to reading
Logging SHALL never block or fail. Firebase SHALL be configured after the
first frame. Debug builds SHALL send nothing unless launched with `-FIRDebugEnabled`.

#### Scenario: No keys
- **WHEN** a build has no Firebase keys
- **THEN** the app uses `NoAnalyticsTracker` and makes no request to Google

### Requirement: Feature use is measurable
Every opening of the reader SHALL report `surah_open` with the surah, mode and
source. Every AI or Memorise take SHALL report one `practice_start`, and one
`practice_end` with result ended, failed (a fixed code) or cancelled.

#### Scenario: Leaving mid-take
- **WHEN** the reader leaves the reader while a take is listening
- **THEN** one `practice_end` with result `cancelled` is reported, and nothing more for that take
