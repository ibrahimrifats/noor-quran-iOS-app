# 019 · Google sign-in (Supabase, PKCE)

| | |
| --- | --- |
| Status | open |
| Depends on | 017 |
| Module | NoorAuth (new target) |
| Who | **Architect review**: write the plan, then stop and ask the maintainer before coding |

## Goal
Optional Google sign-in through Supabase Auth, in the system browser, with the session stored securely.

## Why
Needed for Profile and Ramadan sync. Reading never requires it.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/components/auth/google-sign-in-button.tsx`
- `learn-quran-with-ai/apps/web/src/app/api/auth/callback/route.ts`
- `learn-quran-with-ai/apps/web/src/lib/supabase/`
- `learn-quran-with-ai/docs/adr/0005-auth-session-in-browser.md`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
mobile-contract.md §6. Redirect `com.noor.quran://auth-callback` must be added in Supabase → Auth → URL configuration by the maintainer. Publishable key only.

## Files
- supabase-swift (Auth) package
- ASWebAuthenticationSession with PKCE; URL type com.noor.quran
- Session in Keychain (kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly)
- protocol AuthSession

## Port / signature (keep it exactly)
```swift
public protocol AuthSession: Sendable { var user: AppUser? { get async }; func signInWithGoogle() async throws; func signOut() async throws }
```

## Acceptance criteria
- [ ] Sign-in, restart (still signed in), sign-out (session removed from secure storage).
- [ ] No token in logs, backups or plain preferences.
- [ ] Cancelled sign-in returns quietly.

## Tests to add
- Callback URL validation (wrong scheme/host rejected).
- Session store round trip with a fake secure store.
- Use the existing fakes: `FakeHTTPClient`, `FixedConfig` (NoorDataTests) and `InMemoryFileStore` (NoorStorage).

## Done when
- [ ] `make check` passes.
- [ ] New ports are wired in `NoorQuran/App/AppContainer.swift` only.
- [ ] UI text comes from `NoorI18n` (generated: `L10n.text(.homeTitle)`, keys in `L10nKeys.swift`).
- [ ] This file's Status is set to `done` and the index row is ticked.

## Do not
- Change a port signature given in this task, the data contract or `INVARIANTS.md`. If one seems wrong, stop and ask.
- Edit Quran text or translations, or show AI-generated religious content (INVARIANTS #1, #2).
- Write a user-visible string in code. Add it to the web's `en.json`, then run `make strings`.
- Call the network or the disk from a screen. Screens use ports only.
- Add a dependency that isn't listed here without asking. Pin every version you add.
- Upload anything the privacy page doesn't list (bookmarks, activity, settings, audio stay on the device).
- Add AI attribution anywhere (commits, files, PRs).
