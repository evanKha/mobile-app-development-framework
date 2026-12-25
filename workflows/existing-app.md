# Workflow: existing app (brownfield)

**Entry command:** `/mobile:project-init brownfield` (first time) or `/mobile:audit` (re-audit). Detail: `skills/project-init/reference/brownfield.md` and `skills/audit/reference/audit-checklist.md`.

## Entry criteria
- The repository contains an existing app (`detect-platform.sh` reports platforms and source files), or the user confirms it is an existing app.
- The working tree state is known (`git status`). Uncommitted changes are reported to the user before init.

## Steps
```mermaid
flowchart TD
  S[Snapshot: commit + git status] --> GI{{"GI: approve create-only scaffold"}}
  GI --> I[Safe integration check: only new files, CLAUDE.md/AGENTS.md preserved]
  I --> D[Repository discovery]
  D --> T[Technology detection with exact versions]
  T --> B[Baseline audit documents]
  B --> F[Feature inventory]
  F --> V[Baseline validation: existing tests, builds, lint, type checks]
  V --> C{{"User confirms baseline"}}
  C --> N[Next: product review, feature, bug fix, or modernisation assessment]
```

## Approval gates
- GI before writing any file.
- Approval before any command that modifies tracked files or installs dependencies (e.g. a build that rewrites a lockfile).
- Conflict resolution (existing docs that overlap framework docs) requires the user's choice.
- Any migration proposal goes to the modernisation workflow with gate GM. It is never started from here.

## Required artifacts
`docs/audit/BASELINE.md`, `docs/audit/DEPENDENCIES.md`, `docs/audit/TECHNICAL-DEBT.md`, `docs/audit/SECURITY.md`, `docs/architecture/OVERVIEW.md`, `docs/architecture/TECHNICAL-STACK.md`, `docs/architecture/CODEBASE-MAP.md`, `docs/features/FEATURE-INVENTORY.md`, plus the scaffold from `init.sh`.

## Exit criteria
- All required artifacts exist and every section is filled or marked N/A with a reason.
- Validation results are recorded with exact commands and PASSED / FAILED / PARTIAL / NOT RUN.
- `git diff` shows no change to any pre-existing tracked file.
- The user confirmed (or corrected) the baseline, and corrections are recorded.

## Failure handling
| Situation | Action |
|---|---|
| Toolchain missing (Xcode, Android SDK, Flutter) | Record NOT RUN with the reason. Continue with static analysis |
| Dependencies not installed | Ask before installing. Otherwise NOT RUN |
| Build or tests fail | Record FAILED with the key output lines and add a TECHNICAL-DEBT entry. **Do not fix** |
| Existing `docs/` uses another structure | Keep it. Link it from `docs/README.md`. Ask before moving anything |
| Secrets found in the repo | Record type and location only in SECURITY.md. Recommend rotation. Never print the value |
| Monorepo with several apps (`monorepo: yes`) | Ask which app(s) are in scope. Run init per app root with `--target <app dir>`, or document the shared root explicitly |
| Stack without an adapter (`unsupported` is not `none`) | Treat as an existing app, never greenfield. Record the stack in BASELINE.md and the guidance gap in TECHNICAL-DEBT.md. Cordova: propose `/mobile:migrate cordova-to-capacitor` (gate GM). Others: process layer only, platform steps NOT RUN with the reason |
