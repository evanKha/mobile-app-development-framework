# Workflow: modernization

**Entry commands:** [`/mobile:audit`](../skills/audit/SKILL.md) (assessment, read-only), then [`/mobile:migrate`](../skills/migrate/SKILL.md) (plan and execution, gate GM). `/mobile:migrate` runs only when invoked explicitly. Step detail: `skills/migrate/reference/step-protocol.md` and `skills/migrate/reference/migration-types.md`.

Assessment → Target research → Plan → Approval → Branch → Step loop → Final validation → Documentation → Release.

## Entry criteria
- Existing app with a baseline ([existing-app.md](existing-app.md)): `docs/audit/BASELINE.md`, `DEPENDENCIES.md`, `TECHNICAL-DEBT.md`.
- A modernisation trigger: framework or SDK major version, toolchain or store requirement (minimum OS, target SDK, Xcode), deprecated dependency, dependency-manager change, Cordova → Capacitor, or an architecture change agreed in an ADR. Triggers often come from [app-maintenance.md](app-maintenance.md) or [bug-fix.md](bug-fix.md).
- `git status --short` is clean.

## Steps
```mermaid
flowchart TD
  AU["audit: current state, versions, debt"] --> RS["Research target: official guide, adapter upgrades.md"]
  RS --> PL["PLAN-NNN-migrate-slug + ADR if major"]
  PL --> GM{{"GM: approve plan"}}
  GM --> BR["Branch migrate/slug"]
  BR --> ST["Next step: confirm guarded commands"]
  ST --> RUN["Run step commands"]
  RUN --> VAL["Validate against baseline"]
  VAL -->|no regression| DN["Step DONE, local commit if agreed"]
  VAL -->|regression| FIX{"Fixable in step scope?"}
  FIX -->|yes| RUN
  FIX -->|no| RB["Roll back step, BLOCKED, ask user"]
  DN -->|more steps| ST
  DN -->|last step| FV["Final validation + device matrix"]
  FV --> DOC["Docs, ADR Accepted"]
  DOC --> REL["Merge / release: separate approval"]
```

| # | Step | Owner (agent) | Output |
|---|---|---|---|
| 1 | Assess current state with exact resolved versions (`/mobile:audit stack` or `dependencies`) | mobile-architect | Updated `docs/audit/*` |
| 2 | Baseline validation: install check, lint, typecheck, unit tests, debug builds | qa-engineer | Baseline table with result words |
| 3 | Research target: official upgrade guide (fetched now, URL + date), breaking changes, plugin/module compatibility, toolchain requirements | mobile-architect, ios/android specialists | Research notes in the plan |
| 4 | Plan: small reversible steps with commands, files, risk, verification, rollback; store impact; device matrix; abort criteria | mobile-architect | `plans/implementation/PLAN-NNN-migrate-<slug>.md`, ADR (Proposed) |
| 5 | **Gate GM** | user | Decision-log row |
| 6 | Create branch `migrate/<slug>` | — | Branch |
| 7 | Step loop per `step-protocol.md`, one step at a time | mobile-developer, specialists | Step table rows with before/after results |
| 8 | Final validation (baseline commands + device matrix) | qa-engineer | Test report |
| 9 | Documentation: TECHNICAL-STACK, DEPENDENCIES, ADR → Accepted, CHANGELOG `Changed` | technical-writer | Updated docs |
| 10 | Merge, push, release: each with separate approval; release via [app-release.md](app-release.md) | user, release-manager | — |

## Approval gates
GM before any change. Each dependency or native-config command still needs per-command confirmation (safety rule 6; the guard hook asks). Merge, push and release are separate approvals; releases pass G5–G8.

## Required artifacts
Updated audit docs, migration plan with live step table and verified version facts (URL + date), ADR for major or architectural migrations, test reports, `docs/architecture/TECHNICAL-STACK.md`, `docs/audit/DEPENDENCIES.md`, CHANGELOG entry, RELEASE-STATUS note for store-facing impact (minimum OS, target SDK, privacy declarations).

## Exit criteria
- Every plan step `DONE` (or explicitly descoped with approval) with before/after validation.
- No unexplained regression against the baseline; accepted regressions are approved and tracked.
- Final state recorded in TECHNICAL-STACK and DEPENDENCIES; ADR accepted.

## Failure handling
| Situation | Action |
|---|---|
| Working tree not clean | Stop; the user commits or stashes |
| Required toolchain missing (e.g. Xcode version) | `BLK-NNN`; affected steps `BLOCKED`; continue unaffected steps if independent |
| Plugin or module has no compatible version | Record "no compatible version found"; propose replace, fork or defer; revise plan and re-ask GM |
| Step regression not resolved | `git revert` the step commit (or ask before discarding uncommitted changes); `BLOCKED`; ask the user |
| Abort criteria met | Stop; report state and rollback point; default branch is untouched |
| Unplanned command needed | Add it to the plan as a change and ask before running |
