# Workflow: new feature

**Entry command:** `/mobile:feature`. The skill implements this workflow; the steps below are its contract. Supporting skills: `/mobile:implementation`, `/mobile:code-review`, `/mobile:test`.

Requirement → Impact analysis → Specification → Approval → Implementation plan → Development → Testing → Review → Documentation.

## Entry criteria
- The project is initialised (`tracking/` exists).
- The requirement comes from the user or from an approved PRD item.
- Brownfield: a baseline exists (`docs/audit/BASELINE.md`, `docs/features/FEATURE-INVENTORY.md`).

## Steps
| # | Step | Owner (agent) | Output |
|---|---|---|---|
| 1 | Capture the requirement, assign `FEAT-NNN` | product-manager | `specs/features/FEAT-NNN-<slug>/requirements.md` (draft) |
| 2 | Impact analysis: modules, APIs, native config, data, existing features, store declarations | mobile-architect (+ ios/android specialists for native) | "Impact analysis" section |
| 3 | Specification: technical design, acceptance criteria, tests | mobile-architect, ui-ux-designer (UI), backend-specialist (API) | `technical-design.md`, `acceptance-criteria.md` |
| 4 | **Gate GS**: user approves the spec | user | Decision-log row |
| 5 | Implementation plan and tasks | mobile-architect / product-manager | `plans/implementation/PLAN-NNN-*.md`, `tasks.md`, BACKLOG rows (`READY`) |
| 6 | Development, task by task (`IN_PROGRESS → REVIEW`), via `/mobile:implementation` | mobile-developer, ios-specialist, android-specialist | Code + tests, evidence in the task |
| 7 | Code review (`REVIEW → TESTING`), via `/mobile:code-review`; report in `docs/quality/code-reviews/` | code review (+ security-reviewer if the change touches auth, storage, network, WebView or deep links) | Review notes, fixes |
| 8 | Testing against acceptance criteria (`TESTING → DONE`) | qa-engineer | Test report with result words |
| 9 | Documentation | technical-writer | Architecture/ADR updates, CHANGELOG `Unreleased`, FEATURE-INVENTORY (brownfield), handoff |

## Approval gates
GS before step 5. Any dependency change, native permission change, or architecture deviation found during development needs its own approval and an ADR if significant.

## Required artifacts
The four files in the feature folder, the implementation plan, task evidence, a test report (or per-task evidence for small features) and a CHANGELOG entry.

## Exit criteria
Every task is `DONE` with evidence. All acceptance criteria are verified. Documentation is updated. CURRENT-FOCUS has moved on.

## Failure handling
| Situation | Action |
|---|---|
| Impact analysis reveals architecture change | Stop. Write an ADR proposal and get approval (or route to the modernisation workflow) |
| Spec rejected | Revise. Do not start development |
| Test fails | Task back to `IN_PROGRESS`, with a note. Never mark DONE |
| Blocked by external dependency | `BLK-NNN` in BLOCKERS.md, task `BLOCKED`, continue with other tasks |
| Scope grows during development | New tasks go to `BACKLOG`. Change the approved scope only with the user's approval |
