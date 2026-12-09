# Vendored third-party skills

These two skills are copied in from upstream so every agent and contributor
gets them with a plain clone. Do not edit them except for the local patches
listed here; update by re-copying from upstream and re-applying the patches.

| Skill | Upstream | Version | License |
| --- | --- | --- | --- |
| `app-store-compliance/` | app-store-compliance repo (`agent-os/skill/SKILL.md` + `docs data references templates scripts`, guard in `hooks/`) | 2.4.0 (`d2156ba`) | see `app-store-compliance/LICENSE`, `NOTICE` |
| `security-audit/` | https://github.com/cloudflare/security-audit-skill (`skills/security-audit/`) | `c1c8a8c` | MIT, `security-audit/LICENSE` |
| `perf-aware-code-review/` | `perf-aware-code-review.skill` supplied by the maintainer (single `SKILL.md`) | 2026-12-09 | n/a |

## Local patches

1. `app-store-compliance/hooks/app-store-compliance-guard.sh`: `.agents` and
   `.claude` added to the pruned vendor folders (3 `find` calls). Without it the
   guard scans its own rule files in this folder and reports false criticals.
2. `app-store-compliance/SKILL.md`: one row in the Step 2 guard table pointing
   at the in-repo guard and `make app-store-check`.

## How to use

- `make app-store-check`: App Store rejection-risk scan (exit 2 = a critical).
- Ask the agent "run an app store compliance audit" for the full audit
  (scan + human checks + ranked fix plan).
- Ask the agent "security audit this codebase" for a full audit. Its output
  defaults to `~/security-audit-skill/noor-quran-iOS-app/run-<N>`; validate it
  with `make security-validate RUN=<that folder>`.
