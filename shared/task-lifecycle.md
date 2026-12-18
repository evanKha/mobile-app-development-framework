# Task lifecycle

## States
`BACKLOG → READY → IN_PROGRESS → REVIEW → TESTING → DONE`, plus `BLOCKED` and `CANCELLED`.

| State | Entry condition |
|---|---|
| BACKLOG | Captured, not refined |
| READY | Has acceptance criteria, test requirements, and no unresolved dependency. Its spec passed gate GS (if it is a feature or bug) |
| IN_PROGRESS | Someone (or a session) is working on it. It appears in `tracking/CURRENT-FOCUS.md` (team mode: the owner's `tracking/focus/<handle>.md`) and, in team mode, has an Owner |
| REVIEW | Code complete. Awaiting code review |
| TESTING | Review passed. Verification running |
| DONE | **Every** acceptance criterion has evidence recorded (see [evidence-and-verification.md](evidence-and-verification.md)) |
| BLOCKED | Cannot proceed. Must have an entry in `tracking/BLOCKERS.md` |
| CANCELLED | Will not be done. The reason is recorded |

Moving backwards is allowed (e.g. TESTING → IN_PROGRESS when a test fails). Record why.

## Identifiers
| Kind | Format | Example |
|---|---|---|
| Feature | `FEAT-NNN` | `FEAT-007` |
| Task | `TASK-NNN` | `TASK-042` |
| Bug | `BUG-NNN` | `BUG-013` |
| Blocker | `BLK-NNN` | `BLK-002` |
| Milestone | `M-NN` | `M-03` |
| ADR | `ADR-NNNN` | `ADR-0005` |
| Incident | `INC-NNN` | `INC-004` |
| Learning | `L-NNN` | `L-012` |
| Requirement (living spec) | `REQ-<DOMAIN>-NNN` | `REQ-AUTH-004` |
| Release | SemVer of the app | `2.4.0` |

IDs are never reused. Get the next number with `scripts/next-id.sh --target <project> <KIND>` (for example `FEAT`, `TASK`, `REQ-AUTH`): it scans the working tree **and every local and remote-tracking branch**, so parallel branches do not pick the same number. Run `git fetch` first when teammates push work. If two merged branches still collide, renumber the one merged last ([team-workflow.md](team-workflow.md)); `validate-specs.sh` reports duplicate FEAT, TASK and BUG IDs.

## Task record
Tasks live in `specs/features/FEAT-NNN-*/tasks.md` (feature work) or `tracking/BACKLOG.md` (everything else). Each task has:

```markdown
### TASK-042: <title>
- **Status:** READY
- **Priority:** P1            <!-- P0 critical · P1 high · P2 normal · P3 low -->
- **Owner:** kha              <!-- team handle; required in team mode once IN_PROGRESS -->
- **Feature:** FEAT-007       <!-- or "none" -->
- **Depends on:** TASK-041    <!-- or "none" -->
- **Description:** <what and why>
- **Acceptance criteria:**
  - [ ] AC1 …
- **Test requirements:** <unit / integration / e2e / manual device checks>
- **Completion evidence:** <commands + results, review link; filled when DONE>
```

`tracking/BACKLOG.md` keeps one summary table row per task:
`| TASK-042 | <title> | P1 | READY | FEAT-007 | TASK-041 |`. For bug work the Feature column holds the `BUG-NNN` ID. `scripts/status.sh` counts states from those rows.
