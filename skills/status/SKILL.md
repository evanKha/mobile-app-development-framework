---
name: status
description: Report the current state of a mobile app project from its tracking files (phase, health, current focus, task counts, blockers, releases, framework version) and recommend the next step. Use when the user asks where the project stands or what to do next.
argument-hint: "[brief | full | dashboard | json]"
---

# /mobile:status

## Purpose
Give an accurate, file-based status of the project without relying on conversation history. Spot inconsistencies between tracking files and point to the next concrete action.

## When to use
- Use: at the start of a session, when the user asks "where are we?", before planning, before a release.
- Do not use: to change status (state changes happen in the skill doing the work); to write a handoff (use `/mobile:handoff`).

## Inputs
- `$ARGUMENTS`: `brief` (default), `full` (adds consistency checks and milestone/release detail), `dashboard` (show the one-screen output of `status.sh --dashboard` as is, in a code block, plus one recommended next action) or `json` (print `status.sh --json` for a tool or CI; no prose).

## Context to load
1. Run `"${CLAUDE_PLUGIN_ROOT}/scripts/status.sh" --target "<project root>"` (add `--dashboard` or `--json` for those modes; the JSON fields are listed in the script header and in `docs/guides/COMMANDS.md`). If it exits 2, the project is not initialised: suggest `/mobile:project-init` and stop.
2. For `full`: `tracking/PROJECT-STATUS.md`, `CURRENT-FOCUS.md`, `BACKLOG.md`, `MILESTONES.md`, `BLOCKERS.md`, `RELEASE-STATUS.md`, newest `tracking/sessions/*`.
3. `${CLAUDE_PLUGIN_ROOT}/shared/task-lifecycle.md` for valid states.

## Workflow
1. Run the status script and read its output.
2. `brief`: summarise phase, health, current task and state, feature step, next actions, task counts, milestone progress (tasks DONE / total per milestone, from the script), open blockers, knowledge gaps, latest session, framework version note.
3. `full`: also check consistency and list every problem found:
   - The task in CURRENT-FOCUS exists in BACKLOG (or a feature `tasks.md`) with the same state. Team mode (`tracking/focus/` exists): the same for every `tracking/focus/<handle>.md`; two people on the same task, or an IN_PROGRESS task whose Owner has no focus file, is a finding.
   - Tracker (when `.mobile-framework/tracker.conf` exists): `tracker.sh --show`; the last rows of `tracking/TRACKER-SYNC.md`; FAILED rows not retried are findings. If the user wants a tracker comparison, read the linked issues with the tracker's tool (read-only) and report issues whose state disagrees with the task; never change the task from the tracker.
   - Every `BLOCKED` task has an `OPEN` blocker row, and every `OPEN` blocker references an existing task.
   - Every `DONE` task has completion evidence.
   - `PROJECT-STATUS` "Last updated" is not older than the newest session file.
   - The active milestone exists in MILESTONES.
   - The RELEASE-STATUS stage is consistent with the gate checkboxes.
   - Tasks reported "Not in BACKLOG" or "State mismatch" by the script: name each and say which record has evidence (fix only with the user's go-ahead).
   - Milestones: every feature in an ACTIVE milestone's scope has a spec folder or a PRD entry; a milestone past its target date that is not DONE is flagged for re-planning (`/mobile:prd roadmap`), never silently re-dated.
   - Specs: run `"${CLAUDE_PLUGIN_ROOT}/scripts/validate-specs.sh" --target .` and list its errors and warnings; flag DONE features whose spec is not Archived (delta not merged into `specs/capabilities/`).
   - Knowledge: every "Knowledge gaps" line from the script, plus OVERVIEW and TECHNICAL-STACK versions compared with `detect-platform.sh` output; recommend the skill that owns each document (`/mobile:audit stack`, `/mobile:architect review`, `/mobile:feature` step 9).
4. Recommend one next action, based on CURRENT-FOCUS next actions, blockers and gates.

## Agent delegation
None required. For a formatted status document on request, delegate to `mobile:technical-writer`.

## Artifacts
None by default (report in chat). If the user asks, update the "Overall health" and "Last updated" fields in `tracking/PROJECT-STATUS.md`.

## Validation
- Every number in the report comes from the script output or a file read in this run.
- Inconsistencies are reported, not silently fixed.

## Safety
Read-only unless the user asks for an update. Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`.

## Documentation updates
Only on request: `tracking/PROJECT-STATUS.md` health and date. Fixing inconsistencies requires the user's go-ahead and is recorded in the next session file.

## Completion report
A short status block, then the consistency findings (for `full`), then one "Next step". Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md` when anything was written.
