---
name: migrate
description: Plans and executes a mobile migration incrementally and reversibly - framework major upgrades (e.g. Capacitor 8 to 9), React Native version upgrades, Expo SDK steps, Swift 6 language mode, CocoaPods to Swift Package Manager, Cordova to Capacitor, or architecture modernisation. Writes a migration plan with steps, risk, per-step verification and rollback, asks gate GM before any change, then works on a branch one step at a time with baseline validation before and after each step. Run explicitly with /mobile:migrate.
argument-hint: "<migration, e.g. capacitor-9 | expo-sdk-58 | swift-6 | cocoapods-to-spm | cordova-to-capacitor> | PLAN-NNN [status]"
disable-model-invocation: true
---

# /mobile:migrate

## Purpose
Move an existing app from one technical state to another without breaking it: an approved plan first (gate GM), then small steps, each validated against a recorded baseline and each with a rollback. The plan file records progress, so a migration can span sessions.

## When to use
- Use: framework or SDK major upgrades, toolchain-driven changes (minimum OS/SDK, Xcode, Node, AGP), dependency manager changes, language mode changes, Cordova → Capacitor, architecture modernisation agreed in an ADR.
- Do not use: a single patch-level dependency bump with no code change (ask for approval and do it directly); new features (`/mobile:feature`); bug fixes that do not need an upgrade (`/mobile:bugfix`).

## Inputs
- `$ARGUMENTS`: the migration to plan, or `PLAN-NNN` to continue one, or `PLAN-NNN status` for a read-only progress summary.
- The current state from the repo (lockfiles, native projects) and the target state from the user. If the target version is not given, propose the current stable one after verifying it (see Context to load).

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `${CLAUDE_SKILL_DIR}/reference/migration-types.md` (per-type notes and verified facts) and `${CLAUDE_SKILL_DIR}/reference/step-protocol.md` (how each step runs and rolls back).
3. Platforms (`.mobile-framework/config` or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`), then `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md` and `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/upgrades.md` (Tier 1: capacitor, react-native, ios-native). Tier 2 has no `upgrades.md`: use the official upgrade guide.
4. The official upgrade guide for the target version, fetched now. Versions and requirements change; record URL and "verified <date>" in the plan. Facts in `${CLAUDE_PLUGIN_ROOT}/docs/research/mobile-platform-research.md` are a starting point, not a substitute.
5. `docs/audit/BASELINE.md`, `docs/audit/DEPENDENCIES.md`, `docs/architecture/TECHNICAL-STACK.md`, relevant ADRs.
6. Template: `${CLAUDE_PLUGIN_ROOT}/templates/specification/MIGRATION-PLAN.md`.

## Workflow
Resume: for `PLAN-NNN`, read the plan's status and step table and continue at the first step not `DONE`; `status` only reports.

1. **Preconditions.** `git status --short` must be clean (else stop and ask the user to commit or stash themselves). Note the current branch and commit.
2. **Current state.** Exact resolved versions from lockfiles and native projects (framework, plugins/native modules, deployment targets, `minSdk`/`targetSdk`/`compileSdk`, Xcode/Node/JDK/AGP/Gradle requirements). Mark declared-only ranges.
3. **Baseline validation.** Run the project's own commands: install check, lint, typecheck, unit tests, web build if any, iOS and Android debug builds where the toolchain exists. Record each with result words. This is the reference every step is compared to; pre-existing failures are recorded, not fixed.
4. **Research the target.** Read the official guide(s) and the adapter's `upgrades.md`. List breaking changes, new toolchain requirements, and compatibility of every plugin/native module/SDK with the target (version that supports it, or "no compatible version found"). Toolchain missing on this machine (e.g. required Xcode) → record as a blocker for the affected steps.
5. **Plan.** With `mobile:mobile-architect`, write `plans/implementation/PLAN-NNN-migrate-<slug>.md` from the template: scope and out of scope, steps (each small, independently verifiable and reversible, with exact commands, files, risk, verification, rollback), dependency change list, store/release impact (minimum OS, target SDK, privacy declarations), device test matrix, abort criteria. Major or architectural migrations also get an ADR (Proposed).
6. **Gate GM.** Ask the user to approve the plan: steps, every dependency change, every native config change, branch name, whether to make one local commit per step, what is reversible. Without approval stop with `NEEDS APPROVAL (GM)`. Record the decision.
7. **Branch.** Create `migrate/<slug>` from the current commit (`git switch -c`). Never migrate on the default or a release branch.
8. **Execute one step at a time** following `reference/step-protocol.md`: show the exact commands, run them (the guard hook will ask for dependency commands; that confirmation is per command), validate against the baseline, record results in the plan's step table, commit the step locally if agreed. Regression → stop, diagnose; if not resolved, roll back that step and ask the user.
9. **Finish.** Full validation (same commands as the baseline plus device checks on the matrix with `mobile:qa-engineer`), compare with the baseline, update docs, ADR → Accepted if approved. Merging, pushing or releasing need separate approval; releases go through `/mobile:release`.

## Agent delegation
- `mobile:mobile-architect`: plan, risk assessment, ADR, GM preparation.
- `mobile:ios-specialist`: Xcode, CocoaPods/SPM, Swift language mode, deployment target, privacy manifests.
- `mobile:android-specialist`: Gradle/AGP, SDK levels, manifest changes, R8.
- `mobile:mobile-developer`: code changes required by breaking API changes, within an approved step.
- `mobile:qa-engineer`: baseline and final validation, device matrix. `mobile:security-reviewer`: when the migration touches network, storage, WebView or auth configuration.

## Artifacts
- `plans/implementation/PLAN-NNN-migrate-<slug>.md` (template `templates/specification/MIGRATION-PLAN.md`), with the live step table.
- `docs/decisions/ADR-NNNN-*.md` for major or architectural migrations.
- Branch `migrate/<slug>` with one change set per step; test reports in `docs/quality/test-reports/`.

## Validation
- GM recorded before the first change; the plan lists every dependency and native config change that was made.
- Baseline results recorded before step 1; each completed step has before/after validation with result words and a working rollback description.
- No regression relative to the baseline is left unexplained; any accepted regression is approved and tracked.
- Every version fact in the plan has a source URL and verification date.
- Final state recorded in `docs/architecture/TECHNICAL-STACK.md` and `docs/audit/DEPENDENCIES.md`.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md` (rules 6 and 7 in particular). No change before GM. Never run destructive git commands (`reset --hard`, `clean -f`, force-push) for rollback; use `git revert` of the step commit, or ask the user. Never change signing, bundle IDs or application IDs as part of a migration unless that is the approved goal. Never push, merge or release without separate approval.

## Documentation updates
The plan's step table after every step; `CLAUDE.md` "Project facts" when a build or test command changes (approval first if `CLAUDE.md` predates the framework); `docs/knowledge/LEARNINGS.md` for upgrade quirks and workarounds, marking rows the migration made obsolete; `tracking/CURRENT-FOCUS.md` (plan ID, current step, next action); PROJECT-STATUS decision log (GM); BLOCKERS for missing toolchains or incompatible dependencies; `docs/architecture/TECHNICAL-STACK.md`, `docs/audit/DEPENDENCIES.md`, ADR; `CHANGELOG.md` `Unreleased` → `Changed` (e.g. new minimum OS); `tracking/RELEASE-STATUS.md` for store-facing impact.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`: from → to versions, steps done / remaining, baseline vs current validation table, dependency changes made, open blockers, rollback point (commit), and the next step.
