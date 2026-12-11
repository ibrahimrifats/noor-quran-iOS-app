## Why

Readers asked for a gentle nightly reminder to read Surah Al-Mulk and the
last three surahs (Al-Ikhlas, Al-Falaq, An-Nas) before sleep. They also had
no way to change their reminders after onboarding: Profile had no reminder
settings.

GitHub issue: _to be created on approval_.

**Goals (measurable):**

1. **Two distinct notifications** at 9 PM local time, each opening its own
   surah (67:1 and 112:1) when tapped.
2. **No server, no new permission prompt at launch.** Local notifications
   only; the prompt appears only when the reader turns a reminder on (INVARIANTS #4).
3. **Under the system limit.** Daily, 30 Verse of the Day and 2 night
   reminders give 33 pending notifications, under iOS's 64.
4. **Old installs unaffected.** A plan saved before this change decodes with
   the night reminders off.

## What changes

- `ReminderPlan.nightSurahsOn` (default off; 9 PM fixed: `nightHour`, `nightMinute`).
- `ReminderPlanner`: two daily repeating requests, `noor.reminder.night.mulk`
  (67:1) and `noor.reminder.night.quls` (112:1).
- `ReminderRequest.kind` and `ReminderTap` (`ReminderKind`: daily, verse,
  night_mulk, night_quls). The kind travels in the notification's `userInfo`,
  so a tap reports which reminder it was, and each kind gets its own thread
  identifier, so the two night reminders show as two banners.
- Profile → **Reminders** section (`RemindersSettingsModel`): daily reminder
  and its time, Verse of the Day, night surahs. Turning one on asks for
  permission only then; when iOS has notifications off, the toggle stays off
  and a footer says how to turn them on.
- UI and notification text in 7 languages (`reminders.*`); privacy page
  sentence about the night reminders.

## Options

| | A. Two fixed 9 PM reminders, one switch (recommended) | B. One reminder naming all four surahs | C. A time picker per reminder |
| --- | --- | --- | --- |
| Matches the request | Yes: two distinct popups | No | Yes |
| UI | One toggle | One toggle | Two toggles and two pickers |
| Pending notifications | +2 | +1 | +2 |
| Effort | Small | Smallest | Larger, more strings |

Recommend **A**; per-reminder times can follow if readers ask.

## Content (INVARIANTS #2)

The text only invites the reader to read ("A few minutes with Surah Al-Mulk
before you sleep"). It makes no claim about a surah's reward or virtue, so no
religious content is generated.

## Decisions (maintainer, 2026-12-11)

- Night reminders only. The morning reminder and the reminders at salah times
  are skipped for now (salah needs a prayer-time source; see Out of scope).

## Out of scope

- Morning reminder.
- Reminders at prayer times. These need prayer times calculated on the device
  (e.g. adhan-swift) or entered by the reader, and a location decision.
- Choosing the night time; Android (same `ReminderKind` names when it lands).

## Impact

NoorModel (`ReminderPlan`), NoorData (`ReminderScheduler` types,
`ReminderPlanner`), NoorReminders (kind in `userInfo`, thread id, tap kind),
FeatureProfile (`RemindersSection.swift`), `AppContainer` (texts,
`remindersSettings()`), `RootView` (tap handling). Web: `reminders.*` in 7
message files and the privacy sentence.
