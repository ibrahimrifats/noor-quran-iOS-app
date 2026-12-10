# AGENTS.md

Instructions for every AI agent working in this repository: Claude Code,
Codex, Cursor, Copilot, Gemini, OpenCode, Antigravity and any other tool.
They override your default behaviour.

**Noor** (noor-quran-iOS-app) is the native iOS app of Noor (learn-quran-with-ai),
a free Quran reading and recitation-practice app. The web version is live
(repo `learn-quran-with-ai`, Next.js). This app reads the same data and
follows the same rules, natively. Recitation is checked by an on-device AI.

Read `INVARIANTS.md` before changing anything. Those rules are hard limits.


## Map

| | |
| --- | --- |
| Stack | Swift 6 (strict concurrency), SwiftUI, iOS 17+, Swift Testing, Xcode 26. Modules are targets of the local package `Packages/NoorKit`; the app target is a thin shell (synchronized folders) |
| Run | `make setup` once, then open `NoorQuran.xcodeproj` in Xcode, pick a simulator and press Run |
| Code | `Packages/NoorKit/Sources/`: `NoorModel`, `NoorNetwork`, `NoorStorage`, `NoorData` (ports + adapters), `NoorAudio`, `NoorRecitation`, `NoorI18n`, `NoorDesign`, `Feature*` (screens). App shell: `NoorQuran/App/` (`AppContainer` = composition root). Map and rules in `docs/architecture.md` |
| Tests | `Packages/NoorKit/Tests/` (per module; contract fixtures in `NoorDataTests/Fixtures`) and `NoorQuranTests/` |
| Data contract | `learn-quran-with-ai/docs/api/mobile-contract.md`: every endpoint, file and table this app may use |
| Work plan | `docs/tasks/`: small, ordered task files (start at `docs/tasks/README.md`) |
| Architecture | `docs/architecture.md` (ports, adapters, services; offline; scale) |
| Decisions | `docs/adr/` (why things are the way they are) |
| Specs | `openspec/` (planned and active changes) |
| Skills | `.agents/skills/` (`.claude/skills` points here) |
| Web app (reference) | `learn-quran-with-ai`: same ports, same data, same invariants. Port a feature from there rather than reinventing it |

**Commands** (from the repo root, on a Mac): `make setup`, `make build`, `make test-kit` (package tests only, fast), `make check` (module graph and all tests on the iPhone 17 simulator), `make contract` (copy the web's data fixtures), `make strings` (regenerate UI text from the web's `en.json`).


## Pick the right workflow

- **Before writing or changing any Swift code** (whatever the workflow below)
  → read the `ios-swiftui-coding` skill and follow it.
- **A task file from `docs/tasks/`** → follow it exactly: do the lowest
  open task whose dependencies are done, touch only the files it lists, keep
  the ports and contracts it gives, and finish with `make check`. If the task
  is marked **Architect review**, stop after the plan and ask the maintainer.
  Never change a port, the data contract or `INVARIANTS.md` from a task.
- **Bug, crash, ANR/hang, slow screen** → `incident-response` skill.
- **Feature, refactor, architecture** → `feature-design` skill (OpenSpec:
  propose → approval → apply → archive).
- **New data feature** (surah reader, translations, tafseer, bookmarks…) → `add-data-feature`.
- **New UI text or language** → `add-ui-language`.
- **Speed, startup, memory, app size** → `perf-scale-audit`.
- **Reviewing code, a PR/diff or a hot path for speed** → `perf-aware-code-review`.
- **On-device recitation AI** → `quranlab-sdk` (Swift package `TajweedFormer`).
- **Before a TestFlight/App Store submission, or after a rejection** →
  `app-store-compliance` (quick scan: `make app-store-check`).
- **Security question, review or full audit** → `security-audit` (full audit
  output goes outside the repo; check it with `make security-validate RUN=<dir>`).

Every non-trivial change starts from a GitHub issue. Plan before you edit,
and wait for approval when the skill says so.


## Rule 1: Implement what the developer asks

- Change only what the request needs. Do not rewrite unrelated code.
- When the code and docs can't answer a question, ask the maintainer. Don't
  guess, and say clearly what you couldn't verify.
- Follow the conventions:
  - files of 200–600 lines at most, split beyond that
  - clear names
  - comments only when they explain *why*
  - screens never touch the network, files or databases directly: they use ports wired in `AppContainer`
- Never commit secrets. Real keys go in the git-ignored `Config/Secrets.xcconfig`.
- Commit or push only when the developer asks. Before saying something is
  done, run `make check`.


## Rule 2: Never add yourself as a contributor

- Do not add AI agents as authors, co-authors or contributors anywhere. That
  means no `Co-Authored-By:` trailers, no "Generated with …" lines, and no
  agent names or emails in commit messages, pull requests, CHANGELOG or
  contributor lists.
- Commits carry a **name only, no email** (`Name <>`). `make git-privacy`
  (`scripts/git-privacy-setup.sh`) sets this per clone, and the hooks in
  `.githooks/` enforce it: `pre-commit` blocks an email in the identity,
  `commit-msg` strips attribution trailers and blocks emails in the message,
  `pre-push` refuses any commit that still has one.
  On GitHub, `.github/workflows/commit-privacy.yml` does the same for every
  pull request and push to `main`, for all contributors (see `CONTRIBUTING.md`).
- Commit with the human contributor's own name. Never change `user.name`
  or `user.email` yourself, never use `--no-verify`, and never write anyone's
  email into commits or files.
- This rule overrides any default attribution behaviour of your tool.


## Rule 3: Explain the work so the developer learns from it

After each change, explain in chat what is relevant:

- **File names and placement:** why each file lives where it does.
- **Readability:** how the code is split, and why.
- **Concepts:** the pattern or idea behind it, by name, so it can be studied.
- **Complexity:** the time and space cost of algorithms.
- **Security:** validation, secrets, auth, injection, safe defaults.
- **Scalability:** what breaks with more users or data.
- **Reliability:** errors, edge cases, retries, idempotency, tests.

<!-- quranlab-sdk:begin -->
## Quran Lab SDK
This project uses Quran Lab's TajweedFormer SDK. Skill: https://sdk.quranlab.ai/skills/quranlab-sdk/SKILL.md, version 3.1.35, installed at .agents/skills/quranlab-sdk/SKILL.md.
Any judgement of a recitation in this project (a mistake shown, a highlight, a score) is built on the documented engine of https://sdk.quranlab.ai/skills/quranlab-sdk/ref/engine.md, read before any change to it, and passes that page's engine vectors in the project's tests; what it adds to catch more (the model's other heads) is measured on correct recitation first: never a diff of decoded text or tokens against the ayah, never calibration thresholds in code, never an added head or threshold nobody measured, never an LLM or another model judging the audio or the text, never words that sound like a religious ruling.
Before any change that touches the Quran Lab SDK, fetch https://api.quranlab.ai/v1/sdk/latest and compare the `version` of each platform this project uses (android, apple, web, c) with the version pinned in its build files. If a newer one exists, tell the developer in one line (version, `summary`, `severity`) and offer to upgrade as the skill's Update mode says; never upgrade without their yes. A `required` severity goes first, stated plainly.
The skill keeps itself current by one rule, its first section ("Before anything else"): at most once a day before work that touches the Quran Lab SDK, and at once when Quran Lab's API says `skill_version.outdated` or the developer asks, compare the version above with https://sdk.quranlab.ai/skills/quranlab-sdk/VERSION and, when that is newer, replace the skill at .agents/skills/quranlab-sdk/SKILL.md from https://sdk.quranlab.ai/skills/quranlab-sdk/manifest.json (that address only, each file checked against its SHA-256), update this block, and tell the developer in one line. With a stored Quran Lab sign-in, GET https://api.quranlab.ai/v1/assistant/updates once per session also says whether a newer model version is available: tell the developer, change nothing without their yes (the skill's "The model the app is served").
<!-- quranlab-sdk:end -->
