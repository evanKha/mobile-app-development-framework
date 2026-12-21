---
name: implementation
description: Implements one READY task (TASK-NNN) whose feature or bug spec passed gate GS, following project conventions and the detected platform adapter. Writes tests with the code, runs the project's own lint, typecheck, test and build commands, records evidence in the task, and moves it to REVIEW. Never changes dependencies, native permissions, signing or architecture without approval. Used by /mobile:feature and /mobile:bugfix; use directly to code, implement or continue a single approved task.
argument-hint: "TASK-NNN"
---

# /mobile:implementation

## Purpose
Turn one approved task into a small, tested, reviewable change with evidence, and leave the tracking files accurate. This is the capability that `/mobile:feature` (step 6) and `/mobile:bugfix` (fix step) call for each task.

## When to use
- Use: a task in `READY` or `IN_PROGRESS` whose spec has passed GS; continuing an interrupted task.
- Do not use: work without a task or without an approved spec (use `/mobile:feature` or `/mobile:bugfix` first); dependency or SDK upgrades (`/mobile:migrate`); architecture changes (ADR via `mobile:mobile-architect`).

## Inputs
- `$ARGUMENTS`: `TASK-NNN`. Empty → the task in `tracking/CURRENT-FOCUS.md`; none there → ask.
- The task record (in `specs/features/FEAT-NNN-*/tasks.md` or `tracking/BACKLOG.md`), its spec, and linked UI specs and ADRs.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/task-lifecycle.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `tracking/CURRENT-FOCUS.md`, `tracking/BLOCKERS.md`, the task record, the spec (`technical-design.md` + `acceptance-criteria.md`, or the bug spec), relevant ADRs.
3. Platforms from `.mobile-framework/config` (`platforms=`) or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`. For each platform the task touches: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md` (commands, conventions), plus `native-integration.md`, `testing.md` or `security.md` when the task needs them.
4. `${CLAUDE_SKILL_DIR}/reference/change-guard.md` (files and changes that need approval).
5. Project conventions from the code itself: 2–3 existing files similar to what the task adds, lint/format config, test layout.

## Workflow
1. **Check preconditions.** Status `READY` or `IN_PROGRESS`; dependencies `DONE`; GS for the parent FEAT/BUG in the PROJECT-STATUS decision log; UI tasks have an approved UI spec. Missing → stop and report what is missing (outcome `BLOCKED` or `NEEDS APPROVAL`).
2. **Start.** Task → `IN_PROGRESS` in the record and BACKLOG row. Update CURRENT-FOCUS (task, objective, files expected to change, next actions). Run `git status --short` and note pre-existing changes so they are not mixed into this task. Event `task_started` (tracker sync: `${CLAUDE_PLUGIN_ROOT}/shared/tracker-sync.md`).
3. **Baseline.** Run the relevant existing tests for the area before editing. Record results. Pre-existing failures are recorded, not fixed (new BACKLOG item).
4. **Choose the implementer.** Shared app code → `mobile:mobile-developer`. iOS host project (Swift in the host app, Xcode project, Info.plist, entitlements) → `mobile:ios-specialist`. Android host project (Kotlin, Gradle, manifest) → `mobile:android-specialist`. Small tasks may be done inline under the same rules. Pass the task ID, spec paths and adapter paths.
5. **Test first where practical.** Write or extend a test that expresses each acceptance criterion; confirm it fails for the right reason. For UI that cannot be unit-tested, define the manual device check in the task.
6. **Implement** the smallest change that meets the criteria, in the project's style and the adapter's conventions. No unrelated refactors; unrelated problems become new BACKLOG items.
7. **Guard the diff.** `git diff --stat` and `git diff`. Compare against `reference/change-guard.md`. Any guarded change without a recorded approval → stop and ask, naming the file and the exact change.
8. **Verify.** Run the project's own commands (from `package.json` scripts, Gradle tasks, Xcode schemes, Makefile, CI config, or the adapter's commands table): format/lint, typecheck, unit tests, affected integration tests, and a debug build of each affected platform when native code or config changed. Record each with command, exit code and key output lines. Anything that cannot run → NOT RUN with the reason.
9. **Record evidence** in the task's "Completion evidence": commands and results, AC → test mapping, manual checks still needed, files changed.
10. **Hand over.** All criteria implemented and checks run → task `REVIEW` (never `DONE` here); event `task_review` (tracker sync: `${CLAUDE_PLUGIN_ROOT}/shared/tracker-sync.md`). Failing checks that you cannot resolve → stay `IN_PROGRESS` with notes, or `BLOCKED` with a `BLK-NNN` entry. Update CURRENT-FOCUS.

## Agent delegation
- `mobile:mobile-developer`: shared-code tasks (default).
- `mobile:ios-specialist`, `mobile:android-specialist`: host-project and native-module tasks, and native build failures.
- `mobile:mobile-architect`: only when the task cannot be done within the existing architecture; the task pauses until the decision is made.
Read the agent file before delegating; agents refuse tasks that are not `READY`/`IN_PROGRESS` or lack GS.

## Artifacts
- Source and test changes within the task's scope.
- Updated task record (status, completion evidence), BACKLOG row, CURRENT-FOCUS.
- `tracking/BLOCKERS.md` entry if blocked; new BACKLOG items for out-of-scope findings.

## Validation
- Each acceptance criterion maps to a test or a documented manual check.
- Lint, typecheck and tests ran in this session with recorded output, or are NOT RUN with a reason.
- New tests fail without the change and pass with it (state how this was checked).
- The diff contains no guarded change without a recorded approval, and no files outside the task scope.
- Task state is `REVIEW` (or `IN_PROGRESS`/`BLOCKED` with reasons) in both the record and BACKLOG.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Never add, remove or upgrade dependencies; change native permissions, entitlements, signing, bundle/application IDs or build settings; or depart from an ADR, without the user's approval for that specific change. Never weaken or delete tests to get a pass. Never store tokens or credentials in unencrypted storage. Never log secrets or personal data. Do not commit or push unless the user asks; push needs explicit approval.

## Documentation updates
Task record and BACKLOG row on every state change; CURRENT-FOCUS at start and end; BLOCKERS when blocked; `CHANGELOG.md` `Unreleased` for user-visible changes (the calling skill may batch this); an ADR only via `mobile:mobile-architect` if a decision was approved during the task; `docs/architecture/CODEBASE-MAP.md` when the task adds, moves or removes a module or top-level folder; `docs/knowledge/LEARNINGS.md` for build or toolchain quirks met during the task.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`: task ID and final state, files changed, verification table, AC → test mapping, approvals requested or recorded, and the next step (normally `/mobile:code-review TASK-NNN`).
