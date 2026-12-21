# Issue-tracker sync (lifecycle actions)

Keeps an external tracker (GitHub Issues, Jira, OpenProject) in step with the framework's own state. The framework files stay the source of truth; the tracker is told about changes. Decision: [ADR-0011](../docs/architecture/decisions/ADR-0011-tracker-sync-and-multi-repo-planning.md).

## Setup (once per project)
`scripts/tracker.sh --target . --setup github --repo OWNER/NAME` (or `jira --project KEY`, `openproject --project ID`): dry run, then `--apply` after the user approves. It writes `.mobile-framework/tracker.conf`, which the project owns: tracker, per-event mode, target state names, `require_issue`.

Link work to issues with an `Issue:` field: on the `_Status:` line of a feature's `requirements.md` or a bug spec, and as `- **Issue:**` in a task record. Formats: `#123` or `OWNER/NAME#123` (GitHub), `KEY-123` (Jira), `OP#123` (OpenProject), or a URL. A task without its own issue falls back to its feature's issue, with a comment only.

## Events
| Event | Fired by | IDs | Default change |
|---|---|---|---|
| `spec_approved` | `/mobile:feature` step 4, `/mobile:bugfix` after gate GS | FEAT, BUG | Comment with the spec link |
| `task_started` | `/mobile:implementation` when a task moves to IN_PROGRESS | TASK | State "In Progress", assign, comment |
| `task_review` | `/mobile:implementation` when a task moves to REVIEW | TASK | State "In Review", comment |
| `task_done` | `/mobile:feature` step 8 / `/mobile:test` when a task moves to DONE | TASK | State "Done" (GitHub: close), comment with evidence |
| `bug_verified` | `/mobile:bugfix` when the bug is VERIFIED | BUG | State "Done" (GitHub: close), comment with evidence |
| `release_shipped` | `/mobile:deploy` after a production release or OTA update is live | FEAT, BUG in the release | Comment "shipped in <version>" |

## Procedure at each event
1. Run `"${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh" --target . --event <event> [--evidence "<summary>"] [--version <v>] <IDs>`. No `tracker.conf` or tracker `none` → nothing to do; say nothing.
2. Act by the mode it prints:
   - **off**: nothing.
   - **suggest** (default): show the planned change and comment, and ask the user in one line. Act only on their yes. A tracker write is a message on the user's behalf.
   - **auto**: act without a framework question. The user turned this on per event in `tracker.conf`; Claude Code's own permission prompts still apply to the command or tool.
3. Carry it out with the tracker's own tool: the printed `gh` command for GitHub, or the connected Jira or OpenProject tool (MCP connector or the user's skill). No tool connected → give the user the instruction to do it by hand.
4. Record the outcome: `tracker.sh --target . --record <event> <ID> DONE|SKIPPED|FAILED --note "<what happened>" --apply` (appends to `tracking/TRACKER-SYNC.md`). A failure never blocks the framework step; mention it in the completion report.

## Rules
- Never create, close or transition issues for work the framework has not reached (no "done" before DONE).
- Never copy secrets, personal data or internal URLs the user has not shared into a tracker comment.
- The tracker never changes framework state. If the tracker disagrees (an issue closed while the task is IN_PROGRESS), report it in `/mobile:status full`; do not change the task from the tracker.
