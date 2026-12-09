# Brownfield initialisation: existing application

**Goal:** understand the existing app and record a reliable baseline **without changing how it builds or runs**.

## Ground rules
- Read before concluding. Behaviour comes from code, tests and existing docs. A filename is not evidence.
- Preserve: source code, configurations, existing documentation, `CLAUDE.md`, `AGENTS.md`, CI files, lockfiles.
- Do not fix anything during discovery, not even obvious bugs or lint errors. Record them in `docs/audit/TECHNICAL-DEBT.md`.
- Do not install, upgrade or remove dependencies. If a validation command needs installed dependencies and they are missing, record `NOT RUN — dependencies not installed` and ask before installing.

## Step 1: Safe integration (already done by `init.sh`, verify it)
- Compare `git status` before and after the scaffold. Only new files may appear.
- `CLAUDE.md` kept if present. If only `AGENTS.md` existed, the new `CLAUDE.md` imports it (`@AGENTS.md`).
- Conflicts (`PROPOSE` lines, or existing folders such as `docs/` with a different structure): list them in `docs/audit/BASELINE.md` §17 and ask how to resolve them. Options: keep both, map the existing docs into the index, or merge (with a backup copy under `.mobile-framework/backups/<UTC stamp>/` before any edit).
- If existing documentation already covers architecture or features, link to it from the new docs instead of duplicating it.

## Step 2: Baseline audit
Run the audit workflow: invoke the `mobile:audit` skill with scope `full`. It performs:
1. Repository discovery (structure, sources, manifests, lockfiles, build config, native projects, CI/CD, environment configuration (names only), existing docs, test suites).
2. Technology detection with exact versions (Capacitor, React Native/Expo, Flutter, Swift/SwiftUI, Kotlin/Compose, hybrids, native plugins, backend integrations).
3. Baseline documents: `docs/audit/BASELINE.md`, `DEPENDENCIES.md`, `TECHNICAL-DEBT.md`, `SECURITY.md`, `docs/architecture/OVERVIEW.md`, `TECHNICAL-STACK.md`, `CODEBASE-MAP.md`.
4. Feature inventory: `docs/features/FEATURE-INVENTORY.md`.
5. Baseline validation: existing tests, builds, lint, type checks, dependency checks, with recorded results.

## Step 3: Agree on the baseline
- Present a short summary: stack, architecture, feature count, validation results, top risks.
- Ask the user to confirm or correct the inventory and architecture description. Corrections from the user are recorded as such.
- Create follow-up tasks (state `BACKLOG`) only for items the user wants tracked. Do not schedule a migration. That is `/mobile:migrate` with gate GM.

## Exit criteria for brownfield initialisation
- All seven baseline documents exist and every section is filled or marked "N/A — <reason>".
- Validation results are recorded with PASSED / FAILED / PARTIAL / NOT RUN and the exact commands.
- No pre-existing tracked file was modified, as shown by `git status`/`git diff`.
- `tracking/CURRENT-FOCUS.md` points to the next step chosen by the user (e.g. first feature, bug fix, or modernisation assessment).
