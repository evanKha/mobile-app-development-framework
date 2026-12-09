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

## Reference
- [Commands and skills](COMMANDS.md)
- [Workflows](../../workflows/README.md)
- [Platform adapters](../../platforms/README.md)
- [Architecture](../architecture/FRAMEWORK-ARCHITECTURE.md)
