---
name: update
description: Safely update framework-managed files in an app repository after the mobile plugin is upgraded. Shows a dry-run, preserves customised files by writing .proposed copies, backs up before applying, and supports rollback. Never touches project-owned docs, specs or tracking.
argument-hint: "[--apply | --rollback <stamp> | --list-backups]"
disable-model-invocation: true
---

# /mobile:update

## Purpose
Bring an initialised project in line with the installed framework version without losing project-specific documentation or customisations (ADR-0006).

## When to use
- Use: after upgrading the plugin (`claude plugin update` or `/plugin`), when `/mobile:status` reports that the project was initialised with an older framework version, or to roll back a previous update.
- Do not use: to initialise a project (`/mobile:project-init`) or to update app dependencies (`/mobile:maintain`).

## Inputs
- `$ARGUMENTS`: empty (dry run), `--apply`, `--list-backups`, or `--rollback <stamp>`.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`.
2. `${CLAUDE_PLUGIN_ROOT}/CHANGELOG.md`: sections between the project's version (`.mobile-framework/config` → `framework_version`) and the installed version (`${CLAUDE_PLUGIN_ROOT}/VERSION`).

## Workflow
1. **Detect versions.** Read the installed version and the project's recorded version. Summarise the relevant CHANGELOG entries, especially anything marked as affecting projects or templates.
2. **Dry run.** Run `"${CLAUDE_PLUGIN_ROOT}/scripts/update.sh" --target "<project root>"`. Explain each line:
   - `CURRENT`: nothing to do.
   - `UPDATE`: the file is unchanged since the framework wrote it, so it can be replaced safely.
   - `PROPOSE`: the project customised the file. A `.proposed` copy will be written. Nothing is overwritten.
   - `NEW`: a new scaffold file will be created (its path is free).
   - `MISSING` / `ORPHAN`: reported only.
   The 'seed' files (tracking, docs, specs, CLAUDE.md, CHANGELOG.md) are never updated.
3. **Approval.** Ask the user to approve applying. Without approval, stop.
4. **Apply.** Run with `--apply`. Report the backup stamp it prints.
5. **Merge proposals (optional).** For each `.proposed` file, show a diff against the current file and propose a merged version. Apply a merge only after approval. The backup already exists.
6. **Rollback (on request).** `--list-backups`, then `--rollback <stamp>`. Rollbacks go newest to oldest, and the script enforces this.

## Agent delegation
None required. `mobile:technical-writer` may help merge documentation proposals.

## Artifacts
- Updated managed files (currently `.claude/rules/mobile-framework.md`), `.mobile-framework/config` (`framework_version`), `.mobile-framework/managed-files.tsv`.
- `.mobile-framework/updates/<version>/*.proposed` for customised files.
- `.mobile-framework/backups/<stamp>/` (git-ignored via `.mobile-framework/.gitignore`).

## Validation
- The dry run was shown before applying, and the user approved.
- After `--apply`, re-running the dry run shows only `CURRENT` (and any accepted `PROPOSE`) lines.
- `git diff --stat` touches only managed files and `.mobile-framework/`.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Never delete or overwrite project-owned files. Never edit `managed-files.tsv` by hand. Never apply without approval.

## Documentation updates
- `tracking/PROJECT-STATUS.md` → "Framework" line with the new version, and a decision-log row for the approved update.
- Mention the update in the next session handoff.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`: versions (from → to), counts per action, backup stamp, proposals awaiting merge.
