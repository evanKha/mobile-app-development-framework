# Team workflow

How several people (or several parallel sessions) work in one framework project without overwriting each other. Decision: [ADR-0009](../docs/architecture/decisions/ADR-0009-team-mode-and-project-rules.md).

## Solo and team mode
- **Solo (default):** one `tracking/CURRENT-FOCUS.md` holds the current task.
- **Team mode** is on when the folder `tracking/focus/` exists. Each person has `tracking/focus/<handle>.md`, in the same format as `CURRENT-FOCUS.md`. Wherever a skill or rule says "CURRENT-FOCUS", use **your** focus file. `tracking/CURRENT-FOCUS.md` stays as the shared summary: team-wide next actions and who is on what. Update it only for team-level changes, not for every step.
- **Handle:** the environment variable `MOBILE_FW_USER`, otherwise `git config user.name`, lowercased with other characters turned into `-` (`Kha Phạm` → `kha-ph-m`; set `MOBILE_FW_USER=kha` for a cleaner name). The SessionStart hook and `scripts/status.sh` print it and list teammates' current tasks.
- Turn team mode on by creating `tracking/focus/` with one file per person (copy `tracking/CURRENT-FOCUS.md`). Commit it so everyone gets it.

## Ownership
- Every task that is IN_PROGRESS, REVIEW or TESTING has `- **Owner:** <handle>` in team mode; `validate-specs.sh` warns when it is missing. Every feature has an Owner on the `_Status:` line of `requirements.md`.
- One owner per feature folder. Others may add tasks, but the owner decides the delta and asks for gate GS.
- Approval gates are per person and per action, as in solo mode. One person's approval does not cover another person's action.

## IDs on parallel branches
- Take every new ID from `scripts/next-id.sh --target . <KIND>` (`FEAT`, `TASK`, `BUG`, `BLK`, `INC`, `L`, `M`, `ADR`, `REQ-<DOMAIN>`). It scans the working tree and all local and remote-tracking branches. Run `git fetch` first.
- Push the branch soon after creating a feature folder or bug file. Unpushed branches on other machines are invisible to the scan.
- **Renumber after a collision** (two merged branches used the same ID; `validate-specs.sh` reports "ID used by more than one folder/file" or "defined in more than one feature"). The branch merged **later** renumbers:
  1. Get a fresh ID with `next-id.sh`.
  2. Rename the folder or file, and replace the old ID in that change only: its spec files, its `tracking/BACKLOG.md` rows, its focus file, `docs/features/FEATURE-INVENTORY.md`, `tracking/MILESTONES.md`, and commit messages still to be written. Do not touch the other change's references.
  3. Run `scripts/validate-specs.sh --target .` until VALID, and record the rename in the decision log of `tracking/PROJECT-STATUS.md`.

## Merge conflicts in framework files
| File | Resolution |
|---|---|
| `tracking/BACKLOG.md` | Keep every row from both sides. For a task on both sides, keep the row from its owner's branch. Then run `status.sh` and fix any "State mismatch" |
| `tracking/focus/<handle>.md` | Only its owner edits it. Take the owner's version |
| `tracking/CURRENT-FOCUS.md`, `PROJECT-STATUS.md`, `MILESTONES.md` | Merge by hand: keep both sides' entries and decisions; the newest "Last updated" date wins for single values |
| `docs/knowledge/LEARNINGS.md`, `CHANGELOG.md`, change logs | Append-only: keep both sides' entries. Renumber a duplicate `L-NNN` with `next-id.sh` |
| `specs/capabilities/**/spec.md` | Do **not** merge by hand. Take the target branch's version, revert your change's status to its pre-archive `_Status:` line, then re-run `scripts/spec-archive.sh --target . <ID>` (dry run, then `--apply`) so your delta applies on top of the other change. When both changes modified the same requirement, read the merged result and confirm it with the owners; `validate-specs.sh` warns about this case before archive |
| `specs/features/*`, `specs/bugs/*` | Normally only the owner's branch touches them. If both sides did, merge by hand and run `validate-specs.sh` |

After resolving any conflict in these files: `scripts/validate-specs.sh --target .` and `scripts/status.sh --target .` must run without new errors before the merge commit.

## Project rules
Team conventions (review rules, test tool, spec language) go in `.claude/rules/project.md`, which the project owns. See [project-layout.md](project-layout.md).
