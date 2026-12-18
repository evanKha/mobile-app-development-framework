---
name: handoff
description: Write a session handoff so the next session (or another developer) can continue without the conversation. Updates tracking/CURRENT-FOCUS.md and creates tracking/sessions/YYYY-MM-DD-<topic>.md with completed work, modified files, tests and results, decisions, blockers and next steps. Use at the end of significant work.
argument-hint: "[topic]"
---

# /mobile:handoff

## Purpose
Persist session continuity in git-tracked files. A new session must be able to resume from `tracking/CURRENT-FOCUS.md` and the newest session file alone.

## When to use
- Use: end of a work session; before switching tasks; after a milestone, release step or significant decision; when context is about to be compacted.
- Do not use: as a substitute for updating task records during work (those updates happen as work progresses).

## Inputs
- Optional topic in `$ARGUMENTS` (used in the file name). Otherwise derive one from the current task.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/documentation-duties.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `tracking/CURRENT-FOCUS.md`, `tracking/BLOCKERS.md`, the active task record(s).
3. `git status --short` and `git diff --stat` (and `git log --oneline` since the session start if commits were made) for the list of modified files.
4. Template: `${CLAUDE_PLUGIN_ROOT}/templates/tracking/SESSION.md`.

## Workflow
1. Collect facts from this session: work completed (by task ID), files modified (from git, not memory), commands run with results (from actual outputs in this session), decisions made (with ADR or decision-log references), blockers raised or cleared, open issues.
2. Write `tracking/sessions/YYYY-MM-DD-<topic>.md` (UTC date; add `-2`, `-3` if the name exists) from the template.
3. Update `tracking/CURRENT-FOCUS.md` (team mode, when `tracking/focus/` exists: your own `tracking/focus/<handle>.md`, as printed at session start; touch the shared CURRENT-FOCUS only for team-level next actions — `shared/team-workflow.md`) so it answers all six questions in `documentation-duties.md`, with absolute dates.
4. Make sure task states in records and in `tracking/BACKLOG.md` match reality. A task is not moved to `DONE` here unless its evidence already exists.
5. Update `tracking/PROJECT-STATUS.md` "Last updated" (and health if it changed).
6. Show the user the handoff summary and the files written. Do not commit unless the user asks.

## Agent delegation
Optional: `mobile:technical-writer` for wording and consistency on large sessions. Facts must come from this skill's collection step.

## Artifacts
- `tracking/sessions/YYYY-MM-DD-<topic>.md` (new)
- `tracking/CURRENT-FOCUS.md` (updated)
- `tracking/PROJECT-STATUS.md` (date and health)
- Task records and `tracking/BACKLOG.md` rows, if states were stale

## Validation
- The modified-files list matches `git status`/`git diff` output.
- Every test result listed was produced in this session or links to a verifiable report. Otherwise it is listed as NOT RUN.
- CURRENT-FOCUS names the next 1–3 concrete actions and links the relevant spec and plan.
- No secrets in the handoff.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Writes only tracking files. Never commits or pushes without being asked.

## Documentation updates
The artifacts above are the documentation update. In addition, ask whether the session taught anything that will matter again (build quirk, flaky test, platform behaviour, process) and add it to `docs/knowledge/LEARNINGS.md` with evidence; the session file links to the new rows.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`: list the files written and quote the "Next actions" from CURRENT-FOCUS.
