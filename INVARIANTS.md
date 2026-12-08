# INVARIANTS.md

Hard rules. No change may break these, whoever or whatever writes the code.
If a task seems to require breaking one, stop and ask the maintainer.
They match the web app's invariants, adapted to iOS.

## Content
1. **The Quran text and translations are never edited.** Arabic text and
   translations are shown exactly as published by their source (QuranEnc.com,
   quran.com), with attribution. Display-only cleanup happens in code, never
   in the source data.
2. **Only verified sources** for tafseer, translations and recitation, and
   only ones we may publish. Never generate religious content with AI.

## Users and privacy
3. **Free for everyone.** No ads, no paywall, no in-app purchase for reading
   or practice.
4. **Privacy by default.**
   - Recitation audio is analysed on the device and never sent to our servers.
   - Crash reports contain no personal data.
   - Ask for a permission (microphone, notifications) only when the reader
     starts the feature that needs it, never at launch.
   - Collect only what the privacy policy (shared with the web app) describes,
     and update it in the same change as any new data.
5. **Secrets never reach git or the app binary.** Server keys never ship in
   the app; anything in the binary is public.

## Speed and offline
6. **Reading works offline.** The Quran text and the chosen translation are
   on the device after the first download. Downloads are idempotent and
   resumable, and an app update never deletes the reader's downloads or the
   AI model.
7. **Fast on low-end phones.** Nothing slow on the main thread: file, network
   and database work runs off it. Long lists are lazy.
8. **Same data as the web.** Quran data comes from the same static JSON as
   the web app (or a bundled copy of it). No second, divergent copy.

## Code
9. **Data goes through ports.** Screens and view models never import a network
   client, file reader or database for app data. They use ports wired in `AppContainer`.
10. **UI text lives in resources.** No hard-coded user-facing strings
    (NoorQuran/Localizable.xcstrings (String Catalog; Xcode extracts SwiftUI literals into it)). Layout uses leading/trailing, never left/right, so RTL works; check with the scheme's Right-to-Left pseudolanguage.
11. **Migrations are append-only.** Database schema changes (SwiftData or files in Application Support) add a
    new migration; never edit one that has shipped.
12. **No AI attribution** in commits, pull requests or files (AGENTS.md, Rule 2).
