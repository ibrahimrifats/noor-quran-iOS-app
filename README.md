# Noor Quran: iOS

The native iOS app of Noor (learn-quran-with-ai). Read the Quran in 56
languages with 77 translations, and practise recitation with an on-device AI.

- Once per clone, on a Mac with Xcode 26: run `make setup`. It installs the git hooks, so commits show your name only and never your email, and creates an empty `Config/Secrets.xcconfig`. Only sign-in and the AI need keys; reading works without them.
- Open `NoorQuran.xcodeproj`, pick a simulator and press Run.
- `make check` runs the module-graph check and every test. `make test-kit` runs the package tests only.
- Architecture: `docs/architecture.md`. Work plan: `docs/tasks/`. Data contract: `learn-quran-with-ai/docs/api/mobile-contract.md`.
- AI agents: start with `AGENTS.md` and `INVARIANTS.md`.
