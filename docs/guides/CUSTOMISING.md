# Customising the framework for a project or a company

Four levers, from smallest to largest. None of them can remove an approval gate, a safety rule or the evidence requirement. Decisions: [ADR-0009](../architecture/decisions/ADR-0009-team-mode-and-project-rules.md), [ADR-0010](../architecture/decisions/ADR-0010-quick-change-profiles-presets-status-json.md).

| Lever | Scope | Where | Effect |
|---|---|---|---|
| Quick change | One change | `/mobile:feature quick <text>` | One-file spec for a small, low-risk change |
| Project rules | One app | `.claude/rules/project.md` | Extra or stricter rules per area |
| Profile | One app | `scripts/profile.sh` → `.claude/settings.json` | Whole skill groups turned off |
| Preset | Many apps | A folder passed to `init.sh --preset` | Company templates and default rules |

## Quick change
For a copy change, a small UI tweak or a narrow behaviour change. The spec is one file from `templates/specification/QUICK-CHANGE.md`: change, eligibility table, capability delta, acceptance criteria, regression scope. `validate-specs.sh` rejects it if any eligibility row is "yes" (dependency, permissions or native config, store declarations, stored data, API contract, auth/payments/crypto/personal data, more than a day of work). Gate GS, code review, tests for every criterion and the archive step stay. Release gates do not change.

## Project rules
`.claude/rules/project.md` is created by `/mobile:project-init` and then belongs to the project; `/mobile:update` never touches it. Write one checkable rule per bullet under Context, Specs, Tasks, Code, Tests, Review, Release or Documentation. Claude Code loads the file every session; skills apply the matching section and name the rules they applied in their completion report. A rule that would loosen a gate, a safety rule or the evidence requirement is ignored, and Claude says so.

## Profiles
A profile turns off whole groups of `/mobile:*` skills for a project, using Claude Code permission deny rules (`Skill(mobile:<name>)`) in the shared `.claude/settings.json`.

| Profile | Turns off |
|---|---|
| `full` | nothing (default) |
| `no-store` | `deploy`, `app-store-preparation`, `ios-deployment`, `android-deployment` (release planning stays) |
| `no-discovery` | `idea`, `research`, `product-review` |
| `no-backend` | `api-design`, `database-design` |
| `lean` | `no-store` + `no-discovery` |

Combine with commas. Core skills (project-init, status, update, handoff, feature, bugfix, implementation, code-review, test, security, audit, architect, design, prd, migrate, release, monitor, maintain, performance-audit) are never turned off.

```bash
scripts/profile.sh --target . --set no-store,no-backend
```

Without `--apply` it only shows the change. With `--apply` it keeps every other setting and deny rule, replaces earlier `Skill(mobile:…)` rules and records `profile=` in `.mobile-framework/config`. Without `jq`, an existing `settings.json` is not edited: the script prints the rules to add (exit 3). Restart Claude Code sessions afterwards.

## Presets
A preset is a folder (ideally its own git repository, or a submodule in each app) whose `templates/` mirrors the framework's `templates/`. A file in the preset replaces the framework file with the same path:
- `templates/scaffold/…` and `templates/greenfield|brownfield/…`: files `init.sh` creates (for example `.claude/rules/project.md` with the company's default rules). Extra files are created too.
- `templates/specification/…`, `templates/release/…` and the other document templates: skills use the preset's version when `.mobile-framework/config` has `preset=`.
- Optional `preset.conf`: `name=` and `profile=` (a suggested profile; applied only after approval).

```bash
scripts/init.sh --target . --mode brownfield --preset ../mobile-standard
```

The path is stored in `.mobile-framework/config`, relative to the project when the preset lives inside it. On another machine, set `MOBILE_FW_PRESET` to the preset's path if it differs; `update.sh` stops with an error rather than silently falling back to the framework's templates. `managed-files.tsv` marks files that came from the preset with a `preset:` source. An example is in [examples/company-preset](../../examples/company-preset/README.md).

## Status for tools
`scripts/status.sh --json` prints the project state for CI, dashboards or other agents; `--dashboard` prints a one-screen summary with progress bars. Fields are listed in [COMMANDS.md](COMMANDS.md#scripts).
