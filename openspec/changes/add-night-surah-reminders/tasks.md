Each task ends with `make check` passing. Code is written without a local
build: `make check` on a Mac is the open gate for every ticked box below.

## 0. Web (first)

- [x] 0.1 `reminders.*` in en, ar, tr, es, ja, id, zh (non-English: AI draft, needs native review); strings exported to NoorI18n
- [x] 0.2 Privacy page: the two 9 PM reminders in the iPhone reminders sentence

## 1. Model and planner

- [x] 1.1 `ReminderPlan.nightSurahsOn` (tolerant decode, in `isAnyOn`), `nightHour` / `nightMinute`
- [x] 1.2 `ReminderKind`, `ReminderRequest.kind`, `ReminderTap`
- [x] 1.3 `ReminderPlanner.nightRequests` (67:1, 112:1, 21:00, repeating); `ReminderTexts` night texts
- [x] 1.4 Tests: two requests at 21:00 with ids and ayat; independent of the daily time; kinds on every request; 33 ≤ 64; old plan decodes off

## 2. Adapter and app

- [x] 2.1 `UserNotificationReminderScheduler`: kind in `userInfo`, thread id per kind, `taps` yields `ReminderTap`
- [x] 2.2 `AppContainer.refreshReminders()` night texts; `remindersSettings()`; `RootView` tap opens the surah and reports `reminder_open`

## 3. Profile

- [x] 3.1 `RemindersSettingsModel` + `RemindersSection` (daily + time, Verse of the Day, night); permission only on turning on; denied footer
- [x] 3.2 Tests: prompt once then save and reschedule; denied stays off; off never prompts; time change keeps other answers

## 4. Check (on a Mac)

- [ ] 4.1 `make check`
- [ ] 4.2 Turn on Night surahs on a fresh install: the prompt appears only then
- [ ] 4.3 Simulator clock 20:59 → two separate banners at 21:00; each tap opens 67:1 or 112:1
- [ ] 4.4 Arabic (RTL) and largest Dynamic Type on the Reminders section
