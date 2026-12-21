---
name: project-init
description: Initialise the Mobile App Development Framework in an app repository. Detects greenfield (new app) or brownfield (existing app), creates the project knowledge structure without overwriting anything, then runs product discovery (greenfield) or the baseline audit (brownfield).
argument-hint: "[greenfield|brownfield] [project name]"
disable-model-invocation: true
---

# /mobile:project-init

## Purpose
Set up a mobile app repository so that every later session and command works from shared, git-tracked project knowledge. Two modes:
- **Greenfield:** a new app. Guides discovery → research → product definition → technology selection → design → architecture → planning, with phased approvals.
- **Brownfield:** an existing app. Understands the codebase first and records a reliable baseline. Changes no code, configuration or dependency.

## When to use
- Use: first time the framework is used in a repository, or to add missing framework files to a partially initialised repository (the script is create-only).
- Do not use: to update framework-managed files after a plugin upgrade (use `/mobile:update`), or to re-audit an initialised app (use `/mobile:audit`).

## Inputs
- Optional `$ARGUMENTS`: a mode (`greenfield` | `brownfield`) and/or a project name.
- The current working directory is the target repository unless the user names another path.
- Ask the user only for what detection cannot answer.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md` and `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`.
2. `${CLAUDE_PLUGIN_ROOT}/shared/project-layout.md` (what will be created).
3. After the mode is known, **only one** of:
   - `${CLAUDE_SKILL_DIR}/reference/greenfield.md`
   - `${CLAUDE_SKILL_DIR}/reference/brownfield.md`
4. Platform adapters are read later, only for detected or chosen platforms: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md`.

## Workflow
1. **Inspect the target (read-only).** Run:
   `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target "<target>"`
   Note `mode_suggestion`, `platforms`, `unsupported`, `monorepo`, versions, `existing_docs` and evidence.
   - `monorepo: yes` → stop and ask which app is in scope; re-run detection and init with `--target <app dir>` (the evidence line lists candidates).
   - `unsupported` not `none` → the repo holds a stack without an adapter (for example `cordova`, `dotnet-maui`, `xamarin`, `nativescript`, `kotlin-multiplatform`). It is an **existing app**: never propose greenfield. Tell the user which parts the framework cannot guide (stack-specific build, test and release steps), offer brownfield init for the process layer only, and for `cordova` point to `/mobile:migrate cordova-to-capacitor`. For `kotlin-multiplatform`, the native hosts use their adapters and the shared module is reviewed without one.
   Also run `git status --short` (if it is a git repo) and report uncommitted changes. Do not proceed with uncommitted changes in files init would touch without telling the user.
2. **Select the mode.** If the arguments name a mode, use it. Otherwise propose the suggested mode with its evidence, and ask the user to confirm "new application" or "existing application". If detection and the user disagree, follow the user and record the discrepancy.
3. **Plan the scaffold.** Run the dry run:
   `"${CLAUDE_PLUGIN_ROOT}/scripts/init.sh" --target "<target>" --mode <mode> --name "<name>" --platforms "<platforms>"`
   If the user or their company has a preset (a folder whose `templates/` overrides the framework's templates), add `--preset "<dir>"`; a preset inside the repository is recorded with a relative path so the team shares it. Show which files come from the preset (`preset:` source in `.mobile-framework/managed-files.tsv` after apply).
   Show the user the CREATE / SKIP / KEEP / PROPOSE lines. Explain that nothing existing is overwritten, that an existing `CLAUDE.md` stays as it is, and that framework rules go to `.claude/rules/mobile-framework.md`.
4. **Gate GI.** Ask for approval to apply the plan. Without approval, stop with outcome `NEEDS APPROVAL (GI)`.
5. **Apply.** Re-run the same command with `--apply`. Capture the output as evidence. If any `PROPOSE` lines appear, list the `.proposed` files and offer to help merge them. Never merge without approval.
6. **Profile (optional).** Ask whether the team will skip whole areas: store publishing, product discovery, backend design. If yes, run `"${CLAUDE_PLUGIN_ROOT}/scripts/profile.sh" --target "<target>" --set <profile>` (dry run; `--list` shows profiles; a preset's `preset.conf` may suggest one), show the deny rules it adds to `.claude/settings.json`, and apply with `--apply` only after the user approves that settings change. Never turn off a profile-protected core skill; the script does not allow it.
7. **Issue tracker (optional).** If the team uses GitHub Issues, Jira or OpenProject, offer `"${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh" --target "<target>" --setup <tracker> [--repo OWNER/NAME | --project KEY]` (dry run, then `--apply` after approval). Every event starts in `suggest` mode. See `${CLAUDE_PLUGIN_ROOT}/shared/tracker-sync.md`.
8. **Continue by mode.** Follow the reference file loaded in step 3:
   - Greenfield → `reference/greenfield.md` (discovery to development planning, phased approvals G1–G3).
   - Brownfield → `reference/brownfield.md` (discovery, technology detection, baseline audit, feature inventory, baseline validation).
   The user may stop after any phase. Record where you stopped in `tracking/CURRENT-FOCUS.md`.
9. **Report** using the completion report format.

## Agent delegation
| Step | Agent |
|---|---|
| Greenfield discovery, PRD, MVP, roadmap | `mobile:product-manager` |
| Greenfield competitor and technology research | `mobile:market-researcher` (returns findings; this skill writes the docs) |
| Greenfield flows and UI specs | `mobile:ui-ux-designer` |
| Technology selection, architecture, ADRs, brownfield architecture analysis | `mobile:mobile-architect` |
| Brownfield security observations | `mobile:security-reviewer` |
| Brownfield native project inspection | `mobile:ios-specialist`, `mobile:android-specialist` |
| Status, handoff, formatting | `mobile:technical-writer` |

Delegate only the steps that are actually needed. A small existing app may not need every agent.

## Artifacts
- Always: the scaffold listed by `init.sh` (tracking files, docs index, specs/plans READMEs, `.claude/rules/mobile-framework.md`, `.mobile-framework/config` and `managed-files.tsv`, `CLAUDE.md` only if absent, `CHANGELOG.md` only if absent).
- Greenfield: `docs/product/*`, `plans/roadmap/ROADMAP.md`, `docs/architecture/*`, `docs/design/*`, `docs/decisions/ADR-*`, first feature specs and tasks, as far as the user takes it.
- Brownfield: `docs/audit/BASELINE.md`, `DEPENDENCIES.md`, `TECHNICAL-DEBT.md`, `SECURITY.md`, `docs/architecture/OVERVIEW.md`, `TECHNICAL-STACK.md`, `CODEBASE-MAP.md`, `docs/features/FEATURE-INVENTORY.md`.

## Validation
- `init.sh --apply` exited 0 and its output shows no unexpected `PROPOSE`/`KEEP` lines that were not explained to the user.
- No pre-existing file changed: compare `git status` before and after. Only new files appear, plus any edits the user approved.
- If `AGENTS.md` existed and `CLAUDE.md` did not, the new `CLAUDE.md` starts with `@AGENTS.md`.
- `"${CLAUDE_PLUGIN_ROOT}/scripts/status.sh" --target "<target>"` runs and shows the current focus.
- Mode-specific criteria in the reference file are met for every phase marked complete.

## Safety
- Follow `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. In particular: never overwrite, delete or reformat existing files; never fix pre-existing problems during brownfield discovery; never install or upgrade dependencies; never touch signing.
- Running existing builds and tests during brownfield validation is allowed only if it does not modify tracked files. If a command would (e.g. generates lockfile changes), ask first.

## Documentation updates
- `tracking/CURRENT-FOCUS.md`: current phase of initialisation and next actions.
- `tracking/PROJECT-STATUS.md`: phase, platforms, decision log rows for GI and any G1–G3 approvals.
- `tracking/BACKLOG.md`: follow-up tasks created during init (e.g. technical debt items worth scheduling).
- A session file in `tracking/sessions/` at the end (`/mobile:handoff`).

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include the `init.sh` summary line (created / skipped / kept / proposed), the mode, detected platforms with evidence, phases completed, gates passed, and the single next step.
