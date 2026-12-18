# ADR-0010: Quick changes, skill profiles, company presets and machine-readable status

- **Status:** Accepted
- **Date:** 2026-12-18

## Context
Every feature went through the full nine-step flow with four spec files, so small changes cost as much as large ones and users were tempted to bypass the framework. Every project got all 27 skills, even teams that never publish to the stores or design the backend. Companies with several apps had no way to share their own templates and default rules. `status.sh` printed text only, so CI, dashboards and other agents could not read project state (gaps 7, 8 and 9 in `docs/research/openspec-comparison.md`).

## Decision
- **Quick change.** `/mobile:feature quick` writes one file, `templates/specification/QUICK-CHANGE.md`, as `requirements.md` (status line `Size: quick`), next to `tasks.md`. It has an eligibility table; `validate-specs.sh` rejects the quick form when any row is "yes" (dependency, permissions or native config, store declarations, stored data, API contract, auth/payments/crypto/personal data, more than a day). The acceptance criteria live in the same file. Gate GS, review, tests and the archive step are unchanged; release gates G4–G8 are never part of the trade-off. A quick change keeps the `FEAT-NNN` folder so `status.sh` and `spec-archive.sh` need no special case.
- **Profiles.** `scripts/profile.sh` turns off whole skill groups (`no-store`, `no-discovery`, `no-backend`, `lean`) by writing Claude Code permission deny rules `Skill(mobile:<name>)` and `Skill(mobile:<name> *)` to the project's shared `.claude/settings.json`, and records `profile=` in `.mobile-framework/config`. This uses Claude Code's own enforcement instead of asking the model to ignore skills. Core skills cannot be turned off. The script is a dry run by default, keeps other settings, and needs `jq` to edit an existing settings file.
- **Presets.** A preset is a folder whose `templates/` mirrors the framework's. `init.sh --preset DIR` records it in `.mobile-framework/config` (relative when inside the project; `MOBILE_FW_PRESET` overrides). `init.sh` and `update.sh` take a template from the preset first (`preset:` source in `managed-files.tsv`); skills do the same for document templates. `update.sh` stops if a recorded preset is missing rather than falling back silently. `preset.conf` may name a suggested profile, applied only after approval.
- **Machine-readable status.** `status.sh --json` emits project, framework (version, profile, preset), focus, team, tasks by state, drift, milestones with percentages, blockers, learnings, knowledge gaps and a validate-specs summary; `--dashboard` prints one screen with progress bars. The text output is unchanged except for profile and preset lines.

## Consequences
- Small changes are cheaper without weakening release safety; the eligibility table moves the "is this small?" judgement into a checked artefact.
- Profiles depend on Claude Code's `Skill(...)` permission rules; a user can still re-enable a skill locally (`.claude/settings.local.json` cannot override a deny, but editing the shared file can).
- Presets add a second template source; the recorded path must exist on every machine that runs `update.sh`.
- JSON output is a contract: changing a key is a breaking change and must be noted in the CHANGELOG.
