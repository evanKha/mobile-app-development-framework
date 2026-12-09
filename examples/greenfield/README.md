# Example: greenfield (new app)

Starting point: an empty repository containing only a `README.md` (fixture `tests/fixtures/empty-greenfield`).

## 1. Initialise
`/mobile:project-init greenfield demo-notes` runs `scripts/init.sh` as a dry run first and asks for approval (gate GI). The dry run writes nothing:

```text
[dry-run] Mode: greenfield · Platforms: capacitor · Framework: 0.1.0

[dry-run] CREATE   .claude/rules/mobile-framework.md
[dry-run] CREATE   CHANGELOG.md
[dry-run] CREATE   CLAUDE.md
[dry-run] CREATE   docs/README.md
[dry-run] CREATE   docs/decisions/README.md
[dry-run] CREATE   docs/product/README.md
[dry-run] CREATE   plans/README.md
[dry-run] CREATE   specs/README.md
[dry-run] CREATE   tracking/BACKLOG.md
[dry-run] CREATE   tracking/BLOCKERS.md
[dry-run] CREATE   tracking/CURRENT-FOCUS.md
[dry-run] CREATE   tracking/MILESTONES.md
[dry-run] CREATE   tracking/PROJECT-STATUS.md
[dry-run] CREATE   tracking/RELEASE-STATUS.md
[dry-run] CREATE   tracking/sessions/README.md

[dry-run] Summary: 15 create, 0 skip, 0 keep, 0 propose
```

After approval the same command with `--apply` creates those files plus `.mobile-framework/` (config and a checksum list used by `/mobile:update`). The existing `README.md` is untouched.

## 2. Follow the lifecycle
The [new-app workflow](../../workflows/new-app.md) drives the order. Each step ends at an approval gate ([shared/approval-gates.md](../../shared/approval-gates.md)).

| Step | Command | Gate |
|---|---|---|
| Validate the idea | `/mobile:idea "note taking for climbers"` | |
| Research | `/mobile:research market` | |
| Product definition | `/mobile:prd full` | G1 |
| UX | `/mobile:design full` | G2 |
| Architecture | `/mobile:architect select` | G3 |
| Build | `/mobile:feature "<requirement>"`, `/mobile:implementation TASK-001` | GS |
| QA | `/mobile:test strategy`, `/mobile:test run` | G4, G5 |
| Release | `/mobile:release plan 1.0.0`, `/mobile:deploy status` | G6, G7, G8 |
| Operate | `/mobile:monitor release 1.0.0`, `/mobile:maintain` | |

Check progress at any time with `/mobile:status`. End a session with `/mobile:handoff`.
