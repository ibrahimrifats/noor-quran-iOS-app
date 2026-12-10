# Tasks (iOS)

Small, ordered tasks that bring every web feature to this app. Each file
says what to build, which web code to mirror, which contract to use, which
files to touch and how to test. The same numbers exist in the other app's
repo, so iOS and Android stay in step.

## How to work a task (humans and AI agents)

1. Pick the lowest-numbered open task whose dependencies are done.
2. Read the task file, the web files it lists and `docs/architecture.md`.
3. **Architect review** tasks (sign-in, sync, the AI SDK, releases): write
   a short plan and stop; the maintainer approves before any code.
4. Touch only the files the task lists. Keep the given port signatures.
5. Add the tests it lists. `make check` must pass.
6. Set the task's Status to `done` and tick it below, in the same change.

Already in place (no task needed): modules and build setup, app-config,
HTTPS-only network client with retries, offline-first data files,
bundled surah list, audio source failover logic, the recitation port with
a mock, UI text in 56 languages, contract fixture tests, CI.

| Done | # | Task | Depends on | Who |
| --- | --- | --- | --- | --- |
| [x] | [001](001-scripture-reader-data.md) | Scripture reader data (Arabic + translation) | – | Open |
| [x] | [002](002-quran-fonts.md) | Quran fonts and reading typography | – | Open |
| [x] | [003](003-reader-screen.md) | Reader screen and navigation from Home | 001, 002 | Open |
| [x] | [004](004-settings-store.md) | Reader settings store | – | Open |
| [x] | [005](005-translation-picker.md) | Translation picker (77 translations) | 003, 004 | Open |
| [x] | [006](006-indopak-script.md) | IndoPak script option | 002, 003, 004 | Open |
| [x] | [007](007-word-by-word.md) | Word-by-word: transliteration and meanings | 003, 004 | Open |
| [ ] | [008](008-tafseer.md) | Tafseer sheet | 003 | Open |
| [ ] | [009](009-surah-info.md) | Surah introduction (Tadabbur sheet) | 003 | Open |
| [ ] | [010](010-audio-player.md) | Ayah audio player with source failover | 003 | Open |
| [ ] | [011](011-word-sync.md) | Word highlight synced with audio | 007, 010 | Open |
| [ ] | [012](012-offline-downloads.md) | Offline downloads (translations, tafseer, audio) | 001, 008, 010 | Open |
| [ ] | [013](013-bookmarks.md) | Bookmarks (saved ayat) | 003 | Open |
| [ ] | [014](014-continue-reading.md) | Last read and Continue reading | 003, 004 | Open |
| [x] | [015](015-activity-dashboard.md) | Reading activity and progress dashboard | 014 | Open |
| [ ] | [016](016-search.md) | Search: surahs, juz and ayah references | 003 | Open |
| [ ] | [017](017-settings-screen.md) | Settings screen | 004, 005, 006 | Open |
| [x] | [018](018-language-and-rtl.md) | App language picker and right-to-left layout | 017 | Open |
| [x] | [019](019-sign-in.md) | Google sign-in (Supabase, PKCE) | 017 | Architect review |
| [x] | [020](020-profile.md) | Profile tab | 019, 015 | Open |
| [x] | [021](021-ramadan-planner.md) | Ramadan planner (on device) | 003 | Open |
| [ ] | [022](022-ramadan-sync.md) | Ramadan plan sync across devices | 019, 021 | Architect review |
| [x] | [023](023-feedback.md) | Feedback form | 017 | Open |
| [ ] | [024](024-verse-cards.md) | Verse cards (share an ayah as an image) | 003, 002 | Open |
| [x] | [025](025-practice-ui.md) | Recitation practice screen (with the mock engine) | 003, 010 | Open |
| [x] | [026](026-quranlab-sdk.md) | Quran Lab TajweedFormer adapter | 025 | Architect review |
| [ ] | [027](027-diagnostics.md) | Diagnostics screen (debug builds only) | 010, 012 | Open |
| [ ] | [028](028-release-setup.md) | Store release setup | 017 | Architect review |
| [x] | [029](029-tajweed-table.md) | Tajweed table: build script and bundled data | 026 | Open |
| [x] | [030](030-tajweed-table-loader.md) | TajweedTable loader and calibration status | 029 | Open |
| [x] | [031](031-recitation-checks-port.md) | Recitation checks in the port | 026 | Open |
| [x] | [032](032-adapter-sends-checks.md) | Adapter sends checks | 030, 031 | Open |
| [x] | [033](033-tajweed-checks-setting.md) | Setting and strings for tajweed checks | 031 | Open |
| [x] | [034](034-reader-checks-ui.md) | Reader: focus ayah, checks sheet, word marks | 031, 033 | Open |

## Writing a new task

Copy any task file and keep its sections. Name the web files to mirror,
the exact files to create, the port signature, acceptance criteria a
reviewer can check, and the tests. One task = one module, under ~600
changed lines.
