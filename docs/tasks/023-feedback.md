# 023 · Feedback form

| | |
| --- | --- |
| Status | open |
| Depends on | 017 |
| Module | FeatureFeedback (new) |
| Who | Any contributor or agent, following this file exactly |

## Goal
Rating + message + type + area feedback, anonymous or signed in.

## Why
Same as the web; reaches the admin dashboard.

## Read first (web reference)
- `learn-quran-with-ai/apps/web/src/lib/feedback/feedback-api.ts` (types, areas, 1000 chars)
- `learn-quran-with-ai/apps/web/src/lib/feedback/engagement.ts` (when to ask)
- `learn-quran-with-ai/apps/web/src/components/feedback/`
- `learn-quran-with-ai/docs/api/mobile-contract.md` and this repo's `docs/architecture.md`

## Contract
`feedback` insert only (mobile-contract.md §6). `device_info`: OS version, app version, model family only, no identifiers. `page_path`: the screen name.

## Files
- NoorData/Ports/FeedbackSender.swift + SupabaseFeedbackSender
- FeatureFeedback
- tests

## Port / signature (keep it exactly)
```swift
public protocol FeedbackSender: Sendable { func send(_ feedback: FeedbackInput) async throws }
```

## Acceptance criteria
- [ ] Message limited to 1000 characters; rating 1–5; types and areas as on the web.
- [ ] Prompt rules match engagement.ts.
- [ ] Rate-limit errors show a friendly message.

## Tests to add
- Validation.
- Engagement rules (port the web tests).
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
