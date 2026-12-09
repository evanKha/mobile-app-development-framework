# Workflow: app testing

**Entry command:** [`/mobile:test`](../skills/test/SKILL.md) with `strategy`, `run`, `report` or an ID (`FEAT-NNN`, `TASK-NNN`, `BUG-NNN`). The skill implements this workflow; the steps below are its contract.

Strategy → Approval → Command discovery → Execution → Classification → Failures → Report → G5.

## Entry criteria
- The project is initialised and the app builds, or build failure is itself what is being reported.
- For an ID: its acceptance criteria (or bug record) exist.
- For release-candidate QA: G4 is recorded (every task in scope `DONE` with evidence) and the build or commit under test is named.

## Steps
```mermaid
flowchart TD
  S["test strategy: pyramid, device/OS matrix, scenarios, a11y"] --> SA{{"User approves strategy"}}
  SA --> C["Discover project test commands"]
  C --> E["Record commit, branch, environment"]
  E --> TR["Acceptance-criteria traceability table"]
  TR --> RUN["Run: lint, typecheck, unit, integration, E2E, manual device checks"]
  RUN --> CL["Classify: PASSED / FAILED / PARTIAL / NOT RUN"]
  CL --> F{"Failures?"}
  F -->|yes| B["Repro steps; BUG-NNN if tracked; bug-fix workflow"]
  F -->|no| REP["Test report"]
  B --> REP
  REP --> RC{"Release candidate?"}
  RC -->|yes| G5{{"G5: QA"}}
  RC -->|no| TS["Task states updated"]
```

| # | Step | Owner (agent) | Output |
|---|---|---|---|
| 1 | Strategy (`/mobile:test strategy`): pyramid per platform from the adapter `testing.md`, device and OS matrix from build files, mobile scenarios (offline, permissions, deep links, lifecycle, upgrade, locale, dark mode, font scaling), accessibility, entry/exit and G5 criteria | qa-engineer | `docs/quality/TEST-STRATEGY.md` |
| 2 | User approves the strategy before it is used for G5 | user | Decision-log row |
| 3 | Discover commands from `package.json`, Gradle, Xcode schemes/test plans, Makefile, CI files | qa-engineer | Command list |
| 4 | Record commit, branch, dirty state, tool versions; build traceability table | qa-engineer | Report header, traceability |
| 5 | Run cheap suites first, then integration, then E2E on available simulators/emulators/devices; manual checks only if actually performed | qa-engineer (+ ios/android specialists for toolchain failures) | Exact commands, exit codes, counts |
| 6 | Classify every check; simulator ≠ real device; one OS ≠ another; retries reported | qa-engineer | Result words |
| 7 | Failures: reproduction and failing output; `BUG-NNN` when tracked; fixes go through [bug-fix.md](bug-fix.md) | qa-engineer | Bug records |
| 8 | Report (`/mobile:test report`) | qa-engineer | `docs/quality/test-reports/YYYY-MM-DD-<scope>.md` or task evidence |
| 9 | Task states: `DONE` only with PASSED evidence for every criterion; else back to `IN_PROGRESS` | qa-engineer | BACKLOG / task records |
| 10 | **Gate G5** for a release candidate | user | Decision-log row; RELEASE-STATUS G5 |

## Approval gates
Strategy approval before G5 use. **G5** passes only when the critical tests defined in the approved strategy were executed and PASSED and no `BLOCKED` item is open in scope. Commands that modify tracked files (snapshot updates, `--write` formatters, `npm audit fix`), new test frameworks, SDKs or simulator runtimes need approval first.

## Required artifacts
`docs/quality/TEST-STRATEGY.md`; a test report per run with commit, environment, devices with OS versions, verification table, traceability summary and uncovered areas; bug records for tracked failures.

## Exit criteria
- Every check has a command or manual steps, a result word and evidence; every NOT RUN and PARTIAL has a reason and an owner.
- Every acceptance criterion in scope appears in the traceability table.
- No application code changed by this workflow (`git diff --stat`).
- For a release candidate: G5 recorded, or `NEEDS APPROVAL (G5)` reported with the blocking items. Release continues in [app-release.md](app-release.md).

## Failure handling
| Situation | Action |
|---|---|
| Test fails | Record failing output and reproduction; never skip, weaken or delete the test. Quarantine only with approval and a tracked bug |
| Flaky test | Report attempts; open a bug; it does not count as PASSED for G5 without the user's acceptance |
| Device, toolchain or credential missing | NOT RUN with reason; `BLK-NNN` if it blocks G5 |
| Manual device or screen-reader check not performed | NOT RUN with the person who must run it; a user report is labelled "Reported by user" |
| Build fails for toolchain reasons | ios/android specialist diagnoses; fixes only through an approved task |
| Critical test FAILED on a release candidate | G5 not requested; route to [bug-fix.md](bug-fix.md) and re-run |
