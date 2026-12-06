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
| Stack | Swift 6 (strict concurrency, MainActor by default), SwiftUI, iOS 17+, Swift Testing, Xcode 26 (folders are synchronized: new files in `NoorQuran/` are added to the target automatically) |
| Run | Open `NoorQuran.xcodeproj` in Xcode, pick a simulator and press Run |
| Code | `NoorQuran/`: `Model/` (data shapes), `Data/Ports/` (what the UI needs), `Data/Adapters/` (how it's done), `Data/Services` (composition root), `UI/` (screens) |
| Tests | `NoorQuranTests/` |
| Architecture | `docs/architecture.md` (ports, adapters, services; offline; scale) |
| Decisions | `docs/adr/` (why things are the way they are) |
| Specs | `openspec/` (planned and active changes) |
| Skills | `.agents/skills/` (`.claude/skills` points here) |
| Web app (reference) | `learn-quran-with-ai`: same ports, same data, same invariants. Port a feature from there rather than reinventing it |

**Commands** (from the repo root): `make build`, `make test`, `make check` (build and run unit tests on the iPhone 17 simulator).


## Pick the right workflow

- **Bug, crash, ANR/hang, slow screen** → `incident-response` skill.
- **Feature, refactor, architecture** → `feature-design` skill (OpenSpec:
  propose → approval → apply → archive).
- **New data feature** (surah reader, translations, tafseer, bookmarks…) → `add-data-feature`.
- **New UI text or language** → `add-ui-language`.
- **Speed, startup, memory, app size** → `perf-scale-audit`.
- **On-device recitation AI** → `quranlab-sdk` (Swift package `TajweedFormer`).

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
  - screens never touch the network, files or databases directly: they use ports via `Services`
- Never commit secrets. Real keys go in a git-ignored `Secrets.xcconfig`.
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
This project uses (or will use) Quran Lab's TajweedFormer SDK (Swift package `TajweedFormer`). Skill: https://sdk.quranlab.ai/skills/quranlab-sdk/SKILL.md, version 3.1.35, installed at .agents/skills/quranlab-sdk/SKILL.md.
Any judgement of a recitation in this project (a mistake shown, a highlight, a score) is built on the documented engine of https://sdk.quranlab.ai/skills/quranlab-sdk/ref/engine.md, read before any change to it, and passes that page's engine vectors in the project's tests; what it adds to catch more (the model's other heads) is measured on correct recitation first: never a diff of decoded text or tokens against the ayah, never calibration thresholds in code, never an added head or threshold nobody measured, never an LLM or another model judging the audio or the text, never words that sound like a religious ruling.
Before any change that touches the Quran Lab SDK, fetch https://api.quranlab.ai/v1/sdk/latest and compare the `version` of the platform this project uses with the version pinned in its build files. If a newer one exists, tell the developer in one line (version, `summary`, `severity`) and offer to upgrade as the skill's Update mode says; never upgrade without their yes. A `required` severity goes first, stated plainly.
The skill keeps itself current by its first section ("Before anything else"): at most once a day before work that touches the Quran Lab SDK, compare the version above with https://sdk.quranlab.ai/skills/quranlab-sdk/VERSION and, when that is newer, replace the skill from https://sdk.quranlab.ai/skills/quranlab-sdk/manifest.json (that address only, each file checked against its SHA-256), update this block, and tell the developer in one line.
<!-- quranlab-sdk:end -->
