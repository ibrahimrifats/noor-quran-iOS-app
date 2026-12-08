# Security policy

Noor is open source and used by people reading the Quran, many of them on
shared or low-end phones. We take reports seriously and thank reporters in
the release notes (unless you prefer not to be named).

## Reporting a vulnerability

Please **do not open a public issue**. Use GitHub's private
[security advisory form](../../security/advisories/new) for this repository.
Include the app version, iOS version, steps to reproduce and the impact.
You'll get an answer within 7 days.

## What this app does to stay safe

- **No secrets in the repository.** Keys live in a git-ignored
  `Config/Secrets.xcconfig` (or CI secrets). Only public client keys ship in the
  app; the Supabase database is protected by row-level security.
- **HTTPS only**: App Transport Security defaults plus `URLPolicy`, which
  checks every URL and redirect. Only local networking is exempt, for the
  web app in debug builds.
- **Strict input handling.** Network files are decoded into typed models,
  size-capped, and storage paths are checked against traversal
  (`Packages/NoorKit/Sources/NoorStorage/SafePath.swift`).
- **Sign-in** (when added) uses ASWebAuthenticationSession with PKCE, never
  a WebView; the session lives in the Keychain, this device only.
- **Privacy.** Recitation audio is analysed on the device only and never
  uploaded. Logs never contain personal data.
- **Supply chain.** Package versions are pinned (`Package.resolved`);
  Dependabot proposes upgrades; CI runs CodeQL and a secret scan.
