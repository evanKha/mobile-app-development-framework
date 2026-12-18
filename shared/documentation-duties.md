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
| A module or top-level folder added, moved or removed | `docs/architecture/CODEBASE-MAP.md` (create it from `templates/architecture/CODEBASE-MAP.md` if absent, including in greenfield projects once code exists) |
| A feature reaches DONE, or a bug reaches VERIFIED, with a "Capability changes" delta | Merge it into `specs/capabilities/<domain>/spec.md` with `scripts/spec-archive.sh --target . <ID>` (dry run, then `--apply`). Living specs change only this way, or by `/mobile:audit` recording confirmed existing behaviour |
| A feature reaches DONE, or a bug fix changes a limitation | `docs/features/FEATURE-INVENTORY.md` row (both modes; create it from `templates/audit/FEATURE-INVENTORY.md` on the first shipped feature of a greenfield project) |
| Build, test, lint or run commands discovered or changed | `CLAUDE.md` "Project facts". If `CLAUDE.md` existed before the framework (KEEP at init), propose the lines to the user and edit only with approval |
| Something cost time and will matter again (build quirk, flaky test, platform quirk, recurring root cause) | `docs/knowledge/LEARNINGS.md` row with evidence. Mark rows OBSOLETE instead of deleting them |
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
