# Documentation duties

What must be updated, and when. "Update" means editing the project's own files. A conversation summary does not count.

| After… | Update |
|---|---|
| Starting work on a task | `tracking/CURRENT-FOCUS.md` (task, objective, files, next actions). Task status → `IN_PROGRESS` |
| Any task state change | The task record and its row in `tracking/BACKLOG.md` |
| An approval decision | Decision log in `tracking/PROJECT-STATUS.md` |
| A significant technical decision | New ADR in `docs/decisions/` (template: `templates/architecture/ADR.md`) |
| A blocker appears or clears | `tracking/BLOCKERS.md`, then the task → `BLOCKED` or back |
| Tests run | Test report in `docs/quality/test-reports/` (or the task's completion evidence for small tasks) |
| Architecture or stack changes | `docs/architecture/OVERVIEW.md`, `TECHNICAL-STACK.md` |
| User-visible change merged | `CHANGELOG.md` → `Unreleased` |
| Milestone progress | `tracking/MILESTONES.md`, then `tracking/PROJECT-STATUS.md` |
| Release activity | `tracking/RELEASE-STATUS.md`, `docs/release/RELEASE-HISTORY.md` |
| Production incident or monitoring check | `docs/operations/incidents/INC-NNN-<slug>.md` or `docs/operations/monitoring/`, then `tracking/PROJECT-STATUS.md` health |
| Maintenance check | `docs/operations/maintenance/`, follow-up rows in `tracking/BACKLOG.md` |
| End of significant work or session | `tracking/CURRENT-FOCUS.md` and a session file in `tracking/sessions/` (run `/mobile:handoff`) |

## CURRENT-FOCUS.md must always answer
1. What is the current task (ID and title), and its objective?
2. What state is it in? Which files are being modified?
3. What is done, and what remains?
4. What known problems exist?
5. What are the next 1–3 concrete actions?
6. Which specs and plans are relevant (links)?

A new session must be able to continue from the files alone.

## Style
- Write facts, not narrative. Link instead of repeating.
- Dates are absolute (`2026-12-09`), never "yesterday".
- Never paste secrets. Mention secret **names** only.
