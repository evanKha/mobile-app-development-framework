# Getting started

## Install
```bash
claude plugin marketplace add <owner>/mobile-app-development-framework
claude plugin install mobile@mobile-app-development-framework
```
For local development: `claude --plugin-dir /path/to/mobile-app-development-framework`. `<owner>` is not decided yet.

## First run in an app repository
1. Open Claude Code in the app repository.
2. Run `/mobile:project-init`. It detects greenfield or brownfield, shows a dry run and waits for your approval before writing.
3. New app: `/mobile:idea`. Existing app: `/mobile:audit full`.
4. Check where you are with `/mobile:status`. Close a session with `/mobile:handoff`.

Examples with real output: [greenfield](../../examples/greenfield/README.md), [brownfield](../../examples/brownfield/README.md).

## How it behaves
- **Gates.** Work stops at approval gates (G1–G8 and GS, GM, GI). See [approval gates](../../shared/approval-gates.md). Nothing is uploaded to a store without an explicit confirmation of that submission.
- **Evidence.** A task is `DONE` only with evidence: command output, test results, file and line references ([evidence](../../shared/evidence-and-verification.md)).
- **Files, not chat.** State lives in `tracking/`, `specs/`, `plans/` and `docs/` in your repository, so a new session continues from the files.
- **Safety.** A hook asks before pushes, store uploads, signing material writes and dependency changes ([safety rules](../../shared/safety-rules.md)).
- **Updates.** After upgrading the plugin, `/mobile:update` shows a dry run, backs up files and can roll back.
- **Living specs.** `specs/capabilities/` says how the app behaves today; features and bugs change it through a delta that `scripts/spec-archive.sh` merges when the work is done. `scripts/validate-specs.sh --target .` checks project specs (add `--json` for CI).
- **Your rules.** Put team conventions in `.claude/rules/project.md`. The framework never overwrites it; its rules can tighten, never loosen, the gates.
- **Teams.** Create `tracking/focus/` to give each person a focus file, and take new IDs from `scripts/next-id.sh` so parallel branches do not collide ([team workflow](../../shared/team-workflow.md)).

## Reference
- [Commands and skills](COMMANDS.md)
- [Customising: quick changes, project rules, profiles, presets](CUSTOMISING.md)
- [Workflows](../../workflows/README.md)
- [Platform adapters](../../platforms/README.md)
- [Architecture](../architecture/FRAMEWORK-ARCHITECTURE.md)
