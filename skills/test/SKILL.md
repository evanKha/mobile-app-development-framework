---
name: test
description: Mobile test strategy and test execution. Writes or updates the test strategy (test pyramid per platform, unit, component, integration, end-to-end, manual device checks, accessibility, device and OS matrix, offline, permission, deep-link and lifecycle cases), runs the project's own test commands for a feature, task or release candidate, and writes a test report with PASSED / FAILED / PARTIAL / NOT RUN and the exact commands. Prepares the evidence for gate G5 (QA). Use for "test strategy", "run the tests", "verify FEAT-012", "test report", "QA sign-off", "regression", "device matrix", "accessibility check".
argument-hint: "[strategy | run | report | <FEAT-NNN | TASK-NNN | BUG-NNN>]"
---

# /mobile:test

## Purpose
Establish, with evidence produced in this session, whether the app (or one feature, task or bug fix) meets its acceptance criteria on the platforms and devices that matter. Owns `docs/quality/TEST-STRATEGY.md` and `docs/quality/test-reports/`. Never claims a pass that was not run.

## When to use
- Use: defining or revising the test strategy; verifying a task in `REVIEW`/`TESTING`; regression testing a bug fix; release-candidate QA before gate G5.
- Do not use: to write feature code (use `/mobile:feature`), to fix a failing test's root cause (use `/mobile:bugfix`), for a security review (use `/mobile:security`) or for performance measurement (use `/mobile:performance-audit`).

## Inputs
`$ARGUMENTS` selects the mode:
| Argument | Mode |
|---|---|
| `strategy` | Create or update `docs/quality/TEST-STRATEGY.md` |
| `run` (default) | Run the project's suites for the current focus or the whole app |
| `report` | Write a report from results already produced in this session |
| `FEAT-NNN` / `TASK-NNN` / `BUG-NNN` | Verify that item against its acceptance criteria |

Also needed: the build or commit under test, available simulators, emulators and devices, and NFR targets from the PRD. Ask only for what files cannot answer.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/task-lifecycle.md`.
2. `tracking/CURRENT-FOCUS.md`, `docs/quality/TEST-STRATEGY.md`, the latest report in `docs/quality/test-reports/`.
3. For an ID: its `acceptance-criteria.md` and `tasks.md` (or the `BUG-NNN` record).
4. Platforms from `.mobile-framework/config` (`platforms=`) or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`. Then, for each detected platform only, `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/testing.md`.
5. `${CLAUDE_SKILL_DIR}/reference/mobile-test-cases.md` (mobile-specific scenario catalogue and device matrix rules).

## Workflow
1. **Discover the project's commands.** Read `package.json` scripts, Gradle tasks, Xcode schemes and test plans, `Makefile`, `pubspec.yaml`, and CI workflow files. List each test command with what it covers. Use only these commands, or the commands named in the adapter's `testing.md` when they match the project's existing setup. Do not add a test framework or dependency without approval (it is a dependency change, see safety rule 6).
2. **Strategy mode.** Fill `${CLAUDE_PLUGIN_ROOT}/templates/quality/TEST-STRATEGY.md`:
   - Test pyramid per platform from the adapter: unit, component/widget, integration, end-to-end/UI, manual device checks. Say which layer owns which risk.
   - Device and OS matrix derived from the project's minimum and target OS versions (read from build files, not assumed), screen classes, and low-end devices. Mark which rows need a real device.
   - Mobile scenarios from the reference catalogue: offline and flaky network, permissions, deep links and push taps, lifecycle and process death, upgrade from the previous version, locale, dark mode, font scaling.
   - Regression scope for a feature or bug: every requirement listed as MODIFIED or REMOVED in its "Capability changes", plus the scenarios of the affected requirements in `specs/capabilities/<domain>/spec.md`.
   - Accessibility checks per platform (see reference) mapped to WCAG 2.2 where relevant.
   - Entry and exit criteria, including what G5 requires.
   Ask the user to approve the strategy before it is used for G5.
3. **Run mode / ID mode.**
   1. Record commit (`git rev-parse --short HEAD`), branch, dirty state, tool versions printed by the commands themselves.
   2. Build an acceptance-criteria traceability table: criterion → test (automated file or manual step) → result.
   3. Run the cheap suites first (lint, type check, unit), then integration, then E2E on the simulators or devices available. Capture for each: exact command, exit code, counts, relevant failure lines.
   4. Manual device checks: perform only those you can actually perform with the available tools; otherwise list them as NOT RUN with the reason and who must run them.
   5. Accessibility checks that are automated in the project are run like any other suite. Manual screen-reader passes are recorded as NOT RUN unless the user reports them; a user report is labelled "Reported by user".
4. **Classify each check** as PASSED, FAILED, PARTIAL or NOT RUN. A simulator result is never reported as a real-device result. One OS version is never reported as coverage of another. A flaky test that passed on retry is reported with the number of attempts.
5. **Failures.** For each failure, give reproduction steps and the failing output. Create a `BUG-NNN` record (template `${CLAUDE_PLUGIN_ROOT}/templates/specification/BUG.md`) when the user wants it tracked. Do not change application code, and do not skip, weaken or delete tests to get a green run. Quarantining a test needs user approval and a tracked bug.
6. **Write the report** from `${CLAUDE_PLUGIN_ROOT}/templates/quality/TEST-REPORT.md` to `docs/quality/test-reports/YYYY-MM-DD-<scope>.md`. For a small task, the evidence may go in the task's "Completion evidence" instead; say which.
7. **Task states.** Move a task to `DONE` only when every acceptance criterion has PASSED evidence; then event `task_done` with a one-line evidence summary (tracker sync: `${CLAUDE_PLUGIN_ROOT}/shared/tracker-sync.md`). On failure, move it back to `IN_PROGRESS` and record why.
8. **Gate G5 (release QA).** When the scope is a release candidate, G5 passes only if the critical tests (as defined in the approved strategy) are executed and PASSED and no `BLOCKED` item is open in scope. Ask the G5 question per `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, with links to the report. Without approval the outcome is `NEEDS APPROVAL (G5)`.

## Agent delegation
- `mobile:qa-engineer`: strategy drafting, suite execution, device-matrix and accessibility testing, the report and the G5 request.
- `mobile:ios-specialist` / `mobile:android-specialist`: when a native build or test target fails for toolchain reasons (signing for tests, simulator runtimes, Gradle configuration). Diagnosis only unless a task is approved.
- `mobile:mobile-developer`: fixes, through an approved `BUG-NNN` or task, never inside this skill.

## Artifacts
| Mode | Files |
|---|---|
| strategy | `docs/quality/TEST-STRATEGY.md` |
| run / ID | `docs/quality/test-reports/YYYY-MM-DD-<scope>.md`, task evidence, optional `specs/bugs/BUG-NNN-<slug>.md` |
| report | `docs/quality/test-reports/YYYY-MM-DD-<scope>.md` |

## Validation
- Every check has an exact command (or written manual steps), a result word, and evidence; every NOT RUN and PARTIAL has a reason and a follow-up owner.
- Every acceptance criterion in scope appears in the traceability table.
- The report names commit, environment, simulators/devices with OS versions, and what was not covered.
- `git diff --stat` shows no change to application code made by this skill.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Never run tests against production services or with real user data. Never install SDKs, simulator runtimes or dependencies without approval. Commands that would modify tracked files (snapshot updates, formatters with `--write`, `npm audit fix`) need approval first. Never print secrets from test configuration.

## Documentation updates
- `docs/quality/TEST-STRATEGY.md`, `docs/quality/test-reports/*`.
- `CLAUDE.md` "Project facts" Test line when the test commands were discovered or changed (approval first if `CLAUDE.md` predates the framework).
- `docs/knowledge/LEARNINGS.md` "Tests" rows for flaky, slow or environment-dependent tests, with the run that showed it.
- Task records and `tracking/BACKLOG.md` rows for state changes.
- `tracking/BLOCKERS.md` when a missing device, toolchain or credential blocks testing.
- `tracking/PROJECT-STATUS.md` decision log for G5 and strategy approval.
- `tracking/CURRENT-FOCUS.md`: results and next actions.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include the verification table exactly as in the test report (command, result word, counts), the traceability summary (criteria PASSED / total), open bugs, and the G5 status.
