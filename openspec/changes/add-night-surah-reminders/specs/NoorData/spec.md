## ADDED Requirements

### Requirement: Night-surah reminders
When the reader turns "Night surahs at 9 PM" on, the app SHALL schedule two
separate local notifications repeating daily at 21:00 local time: one for
Surah Al-Mulk that opens 67:1, and one for Al-Ikhlas, Al-Falaq and An-Nas that
opens 112:1. They SHALL keep 21:00 whatever the daily reminder's time is.

#### Scenario: Tapping the Al-Mulk reminder
- **WHEN** the reader taps the 9 PM Al-Mulk notification
- **THEN** the reader opens Surah Al-Mulk at ayah 1 and `reminder_open` is reported with kind `night_mulk`

#### Scenario: A plan saved before this change
- **WHEN** a reminder plan without `nightSurahsOn` is read
- **THEN** the night reminders are off and the other reminders are unchanged

### Requirement: Reminders can be changed in Profile
Profile SHALL show the daily reminder (with its time), Verse of the Day and
the night surahs. Turning one on SHALL ask for notification permission only if
it was never asked; when notifications are denied, the reminder SHALL stay off
and the section SHALL explain how to turn them on. Every change SHALL be saved
and every reminder rescheduled.

#### Scenario: Notifications denied
- **WHEN** iOS has notifications off for the app and the reader turns Verse of the Day on
- **THEN** the toggle stays off, nothing is rescheduled, and the footer explains the iOS setting
