# Technical decisions (index)

Summary of decisions taken in Phase 1 (2026-12-09). The full reasoning lives in the ADRs under [`docs/architecture/decisions/`](../architecture/decisions/).

| ID | Decision | Status |
|---|---|---|
| [ADR-0001](../architecture/decisions/ADR-0001-plugin-plus-project-templates.md) | One repository is the Claude Code plugin, its marketplace, and the source of project templates | Accepted |
| [ADR-0002](../architecture/decisions/ADR-0002-command-naming.md) | Plugin name `mobile`. Every command is a skill whose directory name equals the command | Accepted |
| [ADR-0003](../architecture/decisions/ADR-0003-project-instructions-injection.md) | Framework rules are injected via `.claude/rules/mobile-framework.md`. `CLAUDE.md`/`AGENTS.md` are never overwritten | Accepted |
| [ADR-0004](../architecture/decisions/ADR-0004-safety-enforcement.md) | Irreversible actions are guarded by approval gates in skills **and** `PreToolUse` hooks | Accepted |
| [ADR-0005](../architecture/decisions/ADR-0005-platform-adapters.md) | Platform knowledge lives in `platforms/<id>/`, loaded after detection. Capacitor, React Native and native iOS get full depth | Accepted |
| [ADR-0006](../architecture/decisions/ADR-0006-safe-project-updates.md) | Project-side files are updated through a checksum manifest with backup, proposal files and rollback | Accepted |
| [ADR-0007](../architecture/decisions/ADR-0007-script-portability.md) | Scripts target macOS bash 3.2 + POSIX tools. `jq` is optional and nothing else is required | Accepted |
| [ADR-0008](../architecture/decisions/ADR-0008-living-capability-specs.md) | Living capability specs in `specs/capabilities/`, changed only by archiving a feature or bug delta (ADDED / MODIFIED / REMOVED); project specs are validated by script | Accepted |
| [ADR-0009](../architecture/decisions/ADR-0009-team-mode-and-project-rules.md) | Team mode with per-person focus files and task owners; IDs from `next-id.sh` scanning every branch; project-owned `.claude/rules/project.md` that may tighten but never weaken framework rules | Accepted |
| [ADR-0010](../architecture/decisions/ADR-0010-quick-change-profiles-presets-status-json.md) | One-file quick changes with a checked eligibility table; skill profiles as Claude Code deny rules; company presets that override templates; `status.sh --json` and `--dashboard` | Accepted |

## Defaults chosen without asking (non-critical, reversible)

| Topic | Default | Reason |
|---|---|---|
| License | MIT | Permissive, common for tooling. Change before first public release if needed. |
| Marketplace name | `mobile-app-development-framework` | Matches the repository name. Not reserved. |
| Framework version | `0.1.0` (SemVer). `1.0.0` only after the acceptance criteria are met | Pre-1.0 signals the interface may still change. |
| Agent model | `model: inherit` | Model independence. No hardcoded model. |
| Project metadata folder | `.mobile-framework/` in the application repo | Keeps framework bookkeeping apart from the app's own docs. |

## Command map (final)

Invocation is `/mobile:<command>`. The left column is the skill directory under `skills/`.

| Command / skill dir | Replaces skill from the original structure | Purpose |
|---|---|---|
| `project-init` | project-init | Greenfield or brownfield initialisation |
| `idea` | idea-validation | Idea and problem validation |
| `research` | market-research | Market, competitor and technology research |
| `prd` | product-requirements | PRD, MVP, user stories, roadmap |
| `product-review` | *(new)* | Existing-feature review, competitor comparison, prioritised improvements |
| `design` | ui-ux-design | Flows, IA, UI specs, accessibility |
| `architect` | architecture-design | Tech selection, architecture, ADRs |
| `feature` | feature-specification | Requirement → spec → plan → implement → test → review → docs |
| `bugfix` | *(new)* | Reproduce → root cause → fix → regression test |
| `audit` | project-discovery | Brownfield baseline audit and feature inventory |
| `migrate` | *(modernization)* | Migration planning and incremental execution |
| `test` | testing | Test strategy, execution and reports |
| `security` | security-audit | MASVS-based review |
| `release` | release-management | Release scope, versioning, checklist, rollback plan |
| `deploy` | *(orchestrates the store skills)* | Store submission flow with explicit approval |
| `monitor` | crash-monitoring | Crash, error, performance and feedback analysis |
| `status` | *(new)* | Project status from tracking files |
| `handoff` | project-handoff | Session handoff |
| `maintain` | app-maintenance | Dependency, OS and policy maintenance |
| `update` | *(new)* | Safe update of framework-managed project files |

Capability skills keep their original names and can be called directly or by the commands above: `database-design`, `api-design`, `implementation`, `code-review`, `performance-audit`, `app-store-preparation`, `ios-deployment`, `android-deployment`.

All 22 skills of the original structure are covered, either under their own name or as the command that replaces them. Six skills are added (`bugfix`, `migrate`, `deploy`, `status`, `update`, `product-review`), for **28 skills** in total.
