# ADR-0009: Team mode, branch-safe IDs and project-owned rules

- **Status:** Accepted
- **Date:** 2026-12-18

## Context
The framework assumed one person per project: one `tracking/CURRENT-FOCUS.md`, and IDs picked as "highest in the project + 1". Two developers, or two branches, would pick the same `FEAT-NNN` or `TASK-NNN` and overwrite each other's focus file (use case E28 in `docs/validation/USE-CASE-COVERAGE.md`; gap 5 in `docs/research/openspec-comparison.md`). Projects also had no supported place for their own conventions: the framework rules file is managed and may be updated, and `CLAUDE.md` is meant for short facts (gap 6).

## Options considered for IDs
1. **Slug while drafting, number at gate GS** (OpenSpec uses kebab names only). Avoids collisions while drafting, but every script, template and validator keys on `FEAT-NNN`, links break on rename, and two branches can still reach GS at the same time.
2. **Suffix per person or branch** (`FEAT-012-kha`). No collisions, but IDs become long and inconsistent, and the suffix means nothing after merge.
3. **Keep `KIND-NNN`, allocate by scanning every branch** (chosen). `scripts/next-id.sh` reads the working tree and all local and remote-tracking branches. Collisions are then limited to work not yet pushed, which the validator detects and a documented renumbering fixes.

## Decision
- **IDs:** `scripts/next-id.sh --target <project> <KIND>` (FEAT, TASK, BUG, BLK, INC, L, M, ADR, REQ-<DOMAIN>) is the way skills pick new IDs. It is read-only and does not fetch; teams run `git fetch` first. `validate-specs.sh` reports duplicate FEAT folders, task IDs and BUG files; `shared/team-workflow.md` says how the branch merged later renumbers.
- **Team mode** is on when `tracking/focus/` exists. Each person keeps `tracking/focus/<handle>.md` (handle from `MOBILE_FW_USER` or `git config user.name`); the shared `CURRENT-FOCUS.md` holds team-level next actions. The SessionStart hook shows your focus file and teammates' current tasks; `status.sh` lists them. Tasks carry an Owner; in team mode `validate-specs.sh` warns about an active task without one.
- **Merge conflicts** in `tracking/`, knowledge files and `specs/capabilities/` follow the table in `shared/team-workflow.md`. Capability specs are never merged by hand: take the target branch's version and re-run `spec-archive.sh` for your change.
- **Project rules:** `.claude/rules/project.md` is created by init with policy "seed", so `/mobile:update` never touches it. It has a Context section and rule sections per area (Specs, Tasks, Code, Tests, Review, Release, Documentation). Claude Code loads it with the framework rules; skills apply the matching section and name it in the completion report. A project rule may add or tighten requirements; it never removes or weakens an approval gate, a safety rule or the evidence requirement.

## Consequences
- Solo projects see no change unless they create `tracking/focus/`.
- ID collisions remain possible for unpushed parallel work; they are detected, not prevented.
- Rules are Markdown, read by the model, not machine-enforced, except where a script checks them (none yet). A YAML form can follow if a script needs to read them.
