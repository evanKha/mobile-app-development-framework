---
name: audit
description: Read-only baseline audit of an existing mobile app (brownfield) or a focused re-audit. Detects the real stack with exact versions, maps architecture, modules, integrations, permissions, tests and build/deploy config, inventories features, runs existing checks, and records findings without fixing anything.
argument-hint: "[full | stack | dependencies | security | features | validation]"
---

# /mobile:audit

## Purpose
Produce an evidence-based picture of an existing app so future work preserves what exists. Used by `/mobile:project-init` in brownfield mode, and on its own for periodic or focused re-audits.

## When to use
- Use: integrating the framework into an existing app; before a modernisation or large feature; periodically (e.g. before a major release); when the documented baseline is stale.
- Do not use: to fix problems (use `/mobile:bugfix` or `/mobile:feature`); for a deep security review (use `/mobile:security`, which this audit may recommend).

## Inputs
- Scope from `$ARGUMENTS`: `full` (default), or one of `stack`, `dependencies`, `security`, `features`, `validation`.
- Target repository (current directory unless told otherwise).

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `${CLAUDE_SKILL_DIR}/reference/audit-checklist.md` (what to inspect, per area and per platform).
3. Existing audit documents in `docs/audit/` (for a re-audit, compare and note what changed).
4. After detection, the adapter of each detected platform: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md`.

## Workflow
1. **Record the baseline point.** `git rev-parse --short HEAD` and `git status --short`. Audit documents cite this commit.
2. **Detect.** Run `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target "<target>"`. Then confirm and refine by reading manifests and lockfiles (versions **resolved** in lockfiles, not only declared ranges).
3. **Discover.** Walk the checklist areas in order: structure, stack, architecture, modules, dependencies, API integrations, database/storage, authentication, native integrations, permissions, security observations, tests, build/deploy configuration, CI/CD, environment configuration (variable **names** only), existing docs.
4. **Feature inventory.** Identify features from navigation/routes, screens, API usage and tests. For each one, record ID, name, description, related modules, API dependencies, status, test coverage, limitations and confidence (`confirmed` from code/tests vs `inferred`). Read the code before describing behaviour.
5. **Baseline validation.** Run the project's own existing commands (from `package.json` scripts, Gradle tasks, Xcode schemes, Makefile, CI config): install check, lint, type check, unit tests, web build, iOS/Android builds where the toolchain exists. Each command gets PASSED / FAILED / PARTIAL / NOT RUN with the reason. Never modify code to make a check pass. If a command would modify tracked files, ask first.
6. **Security observations.** For scope `full` or `security`, delegate a read-only pass to `mobile:security-reviewer` covering the MASVS groups at baseline depth. Write its findings into `docs/audit/SECURITY.md`.
7. **Write documents** from the templates in `${CLAUDE_PLUGIN_ROOT}/templates/audit/` and `${CLAUDE_PLUGIN_ROOT}/templates/architecture/` (see Artifacts). For a re-audit, update in place and add a "Changes since <previous date>" section.
8. **Summarise** for the user: stack, architecture in two or three sentences, feature count with confidence split, validation table, top five risks, recommended next steps.

## Agent delegation
- `mobile:mobile-architect`: architecture, module boundaries, data flow, codebase map.
- `mobile:ios-specialist` / `mobile:android-specialist`: native projects (targets, entitlements, Info.plist usage strings, manifest permissions, Gradle config, signing *approach*).
- `mobile:backend-specialist`: API integrations, auth flows, data contracts.
- `mobile:security-reviewer`: MASVS observations (read-only).
- `mobile:qa-engineer`: existing test suites and baseline validation runs.

## Artifacts
| Scope | Files |
|---|---|
| full | `docs/audit/BASELINE.md`, `DEPENDENCIES.md`, `TECHNICAL-DEBT.md`, `SECURITY.md`, `docs/architecture/OVERVIEW.md`, `TECHNICAL-STACK.md`, `CODEBASE-MAP.md`, `docs/features/FEATURE-INVENTORY.md` |
| stack | `docs/architecture/TECHNICAL-STACK.md`, BASELINE §1 |
| dependencies | `docs/audit/DEPENDENCIES.md` |
| security | `docs/audit/SECURITY.md` |
| features | `docs/features/FEATURE-INVENTORY.md` |
| validation | BASELINE §14 |

## Validation
- Every section of each produced document is filled or marked "N/A — <reason>".
- Every version is exact (from a lockfile or resolved build file) or explicitly marked "declared range only".
- Every feature row has a confidence value. No behaviour is described from file names alone.
- Every validation command is listed with its exact command line and result word.
- `git diff --stat` for pre-existing files is empty. The audit changed nothing except documentation.
- No secret values appear anywhere in the documents.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Specific to audits: read-only toward app code and config; no dependency installs or upgrades without approval; never print `.env` values, keys or certificates; never run dynamic security tests against production services.

## Documentation updates
- The artifacts above.
- `CLAUDE.md` "Project facts": the build, test, lint/typecheck and run commands found and run in validation, with their result word. If `CLAUDE.md` existed before init, propose the lines and edit only with approval.
- Optional, only for capabilities the user names: seed `specs/capabilities/<domain>/spec.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/specification/CAPABILITY-SPEC.md`) with requirements whose behaviour is **confirmed** by code read or tests, each citing its evidence. Inferred behaviour stays in FEATURE-INVENTORY. Otherwise living specs grow change by change.
- `docs/knowledge/LEARNINGS.md`: anything that cost time during validation (missing toolchain step, required environment variable names, a command that only works with a flag).
- `tracking/PROJECT-STATUS.md`: phase "Baseline established" (or "Re-audited <date>"), health based on validation results.
- `tracking/CURRENT-FOCUS.md`: next actions agreed with the user.
- `tracking/BACKLOG.md`: only the follow-up tasks the user wants tracked.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`, including the commit audited, the validation table, the counts (modules, dependencies, features confirmed/inferred, security items by classification) and the recommended next step.
