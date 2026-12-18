# Resuming a feature

The files decide where work continues, not memory of an earlier conversation. Read them, determine the step, tell the user "FEAT-NNN is at step N: <reason from files>", then continue.

## Locate the feature
| Argument | How to find it |
|---|---|
| `FEAT-NNN` | `specs/features/FEAT-NNN-*/` |
| `TASK-NNN` | `grep -l "### TASK-NNN" specs/features/*/tasks.md tracking/BACKLOG.md`, then its `**Feature:**` line |
| empty | `tracking/CURRENT-FOCUS.md` "Current task" and "Feature step" lines (the template has both) |

Not found → say so and list the active features from `tracking/PROJECT-STATUS.md`. Never create a second folder for an ID that exists.

## Determine the step (first match wins)
Quick change (`Size: quick` on the `_Status:` line): read "Impact analysis" as the Eligibility table, "Specification" as the change, delta and AC sections of `requirements.md`, and skip the PLAN file in step 5.

| Files show | Resume at |
|---|---|
| No `requirements.md`, or its problem statement/scope is empty | 1 Requirement |
| "Impact analysis" section empty | 2 Impact analysis |
| `technical-design.md` or `acceptance-criteria.md` missing or unfilled | 3 Specification |
| Spec status `Draft` and no GS row for this FEAT in the decision log | 4 Gate GS (ask again; earlier approval in an old chat does not count unless recorded) |
| GS recorded, but no `tasks.md` tasks or no PLAN file | 5 Plan and tasks |
| Any task `IN_PROGRESS` | 6, that task first (read its record and CURRENT-FOCUS "Files being modified"; run `git status --short` to see uncommitted work) |
| Any task `REVIEW` | 7, that task |
| Any task `TESTING` | 8, that task |
| Any task `READY` with dependencies `DONE` | 6, next such task |
| All tasks `BLOCKED` | Report blockers from `tracking/BLOCKERS.md`; stop with `BLOCKED` |
| All tasks `DONE`/`CANCELLED`, but the spec is not `Archived (<date>)` or CHANGELOG/inventory/status not updated | 9 Documentation |
| Everything done | Report the feature complete; offer `/mobile:handoff` |

## Consistency checks before continuing
- Task state in `tasks.md` equals the BACKLOG row. If they differ, trust the record with evidence, fix the other, and note it.
- A task marked `DONE` without completion evidence is moved back to `TESTING` with a note. Tell the user.
- If the spec was edited after GS (compare the GS date with `git log -1 --format=%cs -- specs/features/FEAT-NNN-*`), ask whether the change needs re-approval. Material scope changes do.
- If code on the branch changed files outside the task scope, list them before continuing.

## Stopping cleanly
Before ending a session mid-feature:
1. The current task is in a defined state with an accurate record.
2. `tracking/CURRENT-FOCUS.md` names FEAT, TASK, "Feature step N/9", files being modified and the next 1–3 actions.
3. Partial evidence is recorded with result words (PARTIAL / NOT RUN and why).
