---
name: feature
description: Full new-feature workflow for a mobile app, from requirement to documented, tested code. Assigns FEAT-NNN, runs impact analysis (modules, APIs, native config, permissions, data, store declarations, existing features), writes the four-file spec, asks gate GS, creates the implementation plan and READY tasks, then develops task by task with the platform adapters, code review, testing against acceptance criteria and documentation. Resumes across sessions from the tracking files. Use when the user asks to add, build or implement a feature, user story or enhancement, or to continue a FEAT-NNN or TASK-NNN.
argument-hint: "<requirement text> | quick <requirement text> | FEAT-NNN | TASK-NNN"
---

# /mobile:feature

## Purpose
Carry one feature through the workflow in `${CLAUDE_PLUGIN_ROOT}/workflows/new-feature.md`: requirement → impact analysis → specification → gate GS → plan and tasks → development → code review → testing → documentation. Every step leaves its result in the project files, so any session can pick the feature up where the last one stopped.

## When to use
- Use: a new capability, user story or enhancement; continuing a feature (`FEAT-NNN`) or one of its tasks (`TASK-NNN`).
- Do not use: defects in existing behaviour (`/mobile:bugfix`); framework or SDK upgrades (`/mobile:migrate`); a single small task that already has an approved spec (`/mobile:implementation`); product discovery for a new app (`/mobile:project-init`).

## Inputs
`$ARGUMENTS` is one of:
- **Requirement text** → start a new feature.
- **`quick <requirement text>`** → start a quick change (see "Quick change" below). The user may also accept a quick change when step 2 finds it eligible.
- **`FEAT-NNN`** → resume that feature at the step its files show.
- **`TASK-NNN`** → resume that task (and its feature) at its current state.
- **Empty** → read `tracking/CURRENT-FOCUS.md`. If it names an active FEAT/TASK, offer to resume it. Otherwise ask for the requirement.

Preconditions: `tracking/` exists (else stop and point to `/mobile:project-init`). Brownfield projects need `docs/audit/BASELINE.md` and `docs/features/FEATURE-INVENTORY.md` (else recommend `/mobile:audit` first and stop unless the user accepts the risk, which is recorded).

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/task-lifecycle.md`, `${CLAUDE_PLUGIN_ROOT}/shared/documentation-duties.md`.
2. Project session read order from `${CLAUDE_PLUGIN_ROOT}/shared/project-layout.md` (CURRENT-FOCUS, PROJECT-STATUS, BLOCKERS, architecture OVERVIEW and TECHNICAL-STACK).
3. `${CLAUDE_SKILL_DIR}/reference/resume.md` (how to find the current step) and `${CLAUDE_SKILL_DIR}/reference/impact-analysis.md` (checklist).
4. Platforms: `.mobile-framework/config` `platforms=`, or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`. Then only those adapters: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md`, plus topic files when a step needs them (`native-integration.md`, `testing.md`, `security.md`).
5. Templates: `${CLAUDE_PLUGIN_ROOT}/templates/specification/feature/` (requirements, technical-design, acceptance-criteria, tasks), `${CLAUDE_PLUGIN_ROOT}/templates/specification/IMPLEMENTATION-PLAN.md`, and for a quick change `${CLAUDE_PLUGIN_ROOT}/templates/specification/QUICK-CHANGE.md`.

## Quick change
For a small change with no risky impact (copy or label changes, a small UI tweak, a narrow behaviour fix that is not a defect), the spec is one file: `${CLAUDE_PLUGIN_ROOT}/templates/specification/QUICK-CHANGE.md` saved as `specs/features/FEAT-NNN-<slug>/requirements.md`, plus `tasks.md`. It holds the change, an eligibility table, the capability delta, the acceptance criteria and regression scope.
- Step 2 is the eligibility table instead of the full impact analysis: answer every row from the code, not from the request. Any "yes" → switch to the full flow (create the other files from the feature templates) and tell the user why.
- Step 3 writes only that file; there is no technical design or implementation plan (step 5 creates tasks directly).
- Everything else is unchanged: `validate-specs.sh` and gate GS before code, implementation with evidence, code review, tests for every AC, step 9 archive and documentation. Release gates G4–G8 do not change.
- A quick change is still a `FEAT-NNN`: it appears in BACKLOG, milestones and the feature inventory like any feature.

## Workflow
Determine the starting step with `reference/resume.md`, then continue from there. A quick change (`Size: quick` on the status line) follows the "Quick change" rules above. After each step, update `tracking/CURRENT-FOCUS.md` with "Feature step N/9" and the next action.

1. **Requirement.** Get the next `FEAT-NNN` from `"${CLAUDE_PLUGIN_ROOT}/scripts/next-id.sh" --target . FEAT` (scans the working tree and every branch; IDs are never reused). Team mode: put the owner on the `_Status:` line. Create `specs/features/FEAT-NNN-<slug>/requirements.md` from the template (status Draft). Ask the user only what blocks the spec: goal, users, scope boundaries, acceptance expectations. Link the PRD item if one exists. Add the feature to "Active features" in PROJECT-STATUS.
2. **Impact analysis.** Walk `reference/impact-analysis.md`: modules, APIs, native config, permissions, data and storage, store declarations, existing features (brownfield: cite FEATURE-INVENTORY rows and `file:line`), and the living specs it touches: read `specs/capabilities/<domain>/spec.md` for each affected capability and list the requirement IDs that change. Write it into the "Impact analysis" section of `requirements.md`. If it shows an architecture change, stop: draft an ADR proposal with `mobile:mobile-architect` and ask for approval (G3) before continuing.
3. **Specification.** Write the "Capability changes" section of `requirements.md`: the delta to the living specs as `### ADDED:` / `### MODIFIED:` / `### REMOVED: REQ-<DOMAIN>-NNN <title>` blocks (format in the template; MODIFIED carries the full new text; new IDs from `next-id.sh --target . REQ-<DOMAIN>`; "None" when behaviour does not change). Fill `technical-design.md` (optional for a small change: say so in `requirements.md`) and `acceptance-criteria.md` (Given/When/Then, each with a test type and location, device/OS matrix, accessibility checks, regression scope starting from every MODIFIED and REMOVED requirement; each AC names the requirement it proves). Screens or flows changed → UI spec from `mobile:ui-ux-designer` in `docs/design/ui-specifications/`, linked from the design. API changes → contract from `mobile:backend-specialist`. Mark open questions; do not guess them.
4. **Gate GS.** First run `"${CLAUDE_PLUGIN_ROOT}/scripts/validate-specs.sh" --target . FEAT-NNN`: errors block the gate; show warnings in the question. Then ask in one message per `approval-gates.md`: what the spec covers, new dependencies, permissions or store-declaration changes it implies (each listed explicitly), what is reversible, and the capability changes (ADDED / MODIFIED / REMOVED requirement IDs). If UI specs are included, the same question records G2 for this feature. Without approval, stop with `NEEDS APPROVAL (GS)`. Rejected → revise, never start code. Record the decision in the PROJECT-STATUS decision log and set the spec status to `Approved (GS, <date>)`. Event `spec_approved` (tracker sync: `${CLAUDE_PLUGIN_ROOT}/shared/tracker-sync.md`).
5. **Plan and tasks.** Create `plans/implementation/PLAN-NNN-<slug>.md` and `tasks.md`. Tasks are small (one reviewable change each), ordered by dependency, each with acceptance criteria mapped to AC IDs and test requirements, and tagged with its owner (shared code / iOS host / Android host). Add one BACKLOG row per task with status `READY` (or `BACKLOG` if a dependency is unresolved).
6. **Development, task by task.** For the next `READY` task whose dependencies are `DONE`: run `/mobile:implementation TASK-NNN`, which delegates to the right agent and records evidence. The task ends in `REVIEW`. One task at a time unless the user asks for parallel work on independent tasks.
7. **Code review.** Run `/mobile:code-review TASK-NNN`. Blockers or majors → task back to `IN_PROGRESS`, fix via step 6, review again. Clean review → `TESTING`.
8. **Testing.** Run `/mobile:test` for the task or feature scope (or delegate to `mobile:qa-engineer`). Every acceptance criterion gets a result word and evidence in `acceptance-criteria.md`. Failure → task `IN_PROGRESS` with a note; never `DONE`. When all ACs of a task have evidence → `DONE` (event `task_done`, as `/mobile:test` does). Repeat steps 6–8 until every task is `DONE` or `CANCELLED`.
9. **Documentation.** Archive the delta: run `"${CLAUDE_PLUGIN_ROOT}/scripts/spec-archive.sh" --target . FEAT-NNN` (dry run), show the user the plan and diff, then re-run with `--apply`; it merges the delta into `specs/capabilities/` and marks the spec Archived. If the user wants to hold the archive (for example until the release ships), record that in CURRENT-FOCUS. Then, per `documentation-duties.md`: CHANGELOG `Unreleased`, architecture docs and ADRs for decisions taken, `docs/architecture/CODEBASE-MAP.md` for new or moved modules, FEATURE-INVENTORY row (both modes; created on the first shipped feature of a greenfield project), LEARNINGS rows for anything that cost time, test report link, PROJECT-STATUS active features, CURRENT-FOCUS moved on. Offer `/mobile:handoff`.

The user can stop after any step. Long features normally span sessions: stop at a clean point (a task in a defined state) and write the next action into CURRENT-FOCUS.

## Agent delegation
- `mobile:product-manager`: requirement wording, user stories, scope cuts (step 1).
- `mobile:mobile-architect`: impact analysis, technical design, plan, ADRs (steps 2, 3, 5).
- `mobile:ios-specialist` / `mobile:android-specialist`: native config, permissions, entitlements, manifest and store-technical impact (step 2); host-project tasks (step 6).
- `mobile:ui-ux-designer`: UI specs and accessibility criteria (step 3). `mobile:backend-specialist`: API contracts (step 3).
- `mobile:mobile-developer`: shared-code tasks (step 6, through `/mobile:implementation`).
- `mobile:security-reviewer`: through `/mobile:code-review` when the change touches MASVS-relevant paths.
- `mobile:qa-engineer`: step 8. `mobile:technical-writer`: step 9.
Pass each agent the task or feature ID, the spec paths and the adapter paths for the detected platforms.

## Artifacts
- `specs/features/FEAT-NNN-<slug>/requirements.md`, `technical-design.md`, `acceptance-criteria.md`, `tasks.md`
- `plans/implementation/PLAN-NNN-<slug>.md`
- `docs/design/ui-specifications/*` (if UI), `docs/decisions/ADR-NNNN-*.md` (if decisions)
- Code and tests; review reports in `docs/quality/code-reviews/`; test report in `docs/quality/test-reports/` (or per-task evidence for small features)
- Tracking: BACKLOG rows, CURRENT-FOCUS, PROJECT-STATUS (active features, decision log), BLOCKERS when needed, CHANGELOG entry

## Validation
- The four spec files exist, every section filled or "N/A — <reason>"; GS is in the decision log before any code change for this feature.
- Every task has acceptance criteria, test requirements and a BACKLOG row whose state matches its record.
- Every `DONE` task has completion evidence for each criterion (commands, exit codes, results) and a review report.
- Every AC in `acceptance-criteria.md` has a result word; NOT RUN and PARTIAL have reasons.
- No dependency, permission, signing or architecture change in the diff without a recorded approval.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. No code before GS. New or upgraded dependencies, new native permissions, entitlement or manifest changes, and deviations from ADRs each need their own approval at the moment they arise, even if the spec mentioned them. Scope growth goes to new `BACKLOG` tasks; changing approved scope needs the user. Never store tokens in unencrypted storage. Never commit, push or open a PR unless the user asks; push needs explicit approval.

## Documentation updates
As listed in step 9 and Artifacts, plus: task state changes in both the task record and BACKLOG row; blockers in `tracking/BLOCKERS.md` (task `BLOCKED`); new store-declaration needs (App Privacy, Data safety, privacy manifest) recorded in `tracking/RELEASE-STATUS.md` for the next release.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include the feature step reached (N/9), a task table (ID, title, state, evidence link), the AC result summary, approvals recorded this run, and the next step. Outcome is `COMPLETED` only when every task is `DONE` and step 9 is complete; otherwise `PARTIAL`, `BLOCKED` or `NEEDS APPROVAL (<gate>)`.
