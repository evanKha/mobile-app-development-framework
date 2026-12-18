# Commands and skills

All 27 skills are invoked as `/mobile:<name>`. Arguments in `[ ]` are optional. The authoritative argument list is the `argument-hint` in each `skills/<name>/SKILL.md`.

## Set up and track
| Command | Purpose |
|---|---|
| `/mobile:project-init [greenfield\|brownfield] [name]` | Initialise the framework in an app repository (dry run, then approval) |
| `/mobile:audit [full\|stack\|dependencies\|security\|features\|validation]` | Read-only baseline audit of an existing app |
| `/mobile:status [brief\|full]` | Project state from the tracking files |
| `/mobile:handoff [topic]` | Write a session handoff |
| `/mobile:update [--apply\|--rollback <stamp>\|--list-backups]` | Update framework-managed files after a plugin upgrade |

## Define and design
| Command | Purpose |
|---|---|
| `/mobile:idea [description\|update]` | Validate an idea or problem |
| `/mobile:research [market\|competitors\|technology\|feasibility]` | Evidence-based research |
| `/mobile:prd [full\|mvp\|stories\|nfr\|roadmap\|FEAT-NNN]` | Product definition (gate G1) |
| `/mobile:design [full\|flows\|navigation\|system\|screens FEAT-NNN\|review]` | UX and UI specification (gate G2) |
| `/mobile:architect [select\|design\|adr <title>\|review]` | Technology selection and architecture (gate G3) |
| `/mobile:database-design [design\|review\|migration <change>\|FEAT-NNN]` | Local and backend data model |
| `/mobile:api-design [design\|review\|FEAT-NNN\|auth\|versioning]` | App-to-backend contracts |

## Build and verify
| Command | Purpose |
|---|---|
| `/mobile:feature <requirement>` | Requirement to specified, tested code (gate GS) |
| `/mobile:bugfix <description\|BUG-NNN>` | Reproduce, root-cause, fix with a regression test (gate GS) |
| `/mobile:implementation TASK-NNN` | Implement one READY task |
| `/mobile:code-review [TASK-NNN\|branch\|PR <n>\|diff]` | Review a change |
| `/mobile:migrate <migration>\|PLAN-NNN` | Incremental, reversible migration (gate GM) |
| `/mobile:test [strategy\|run\|report\|<id>]` | Test strategy and execution (gates G4, G5) |
| `/mobile:security [full\|<MASVS group>\|FEAT-NNN\|diff\|release]` | MASVS-based security review |
| `/mobile:performance-audit [full\|startup\|rendering\|memory\|network\|battery\|size]` | Measured performance analysis |

## Release and operate
| Command | Purpose |
|---|---|
| `/mobile:release plan <version>\|readiness\|notes\|rollback\|hotfix <BUG-NNN>\|status` | Plan a release up to readiness (gate G6) |
| `/mobile:app-store-preparation [all\|listing\|screenshots\|privacy\|rating\|review-access\|compliance] [ios\|android]` | Store listing and declarations |
| `/mobile:ios-deployment <readiness\|upload\|testflight\|submit\|release\|phased>` | iOS procedure |
| `/mobile:android-deployment <readiness\|upload\|track\|rollout\|halt>` | Google Play procedure |
| `/mobile:deploy status\|upload\|beta\|submit\|release\|rollout\|pause\|halt\|resume\|ota\|checkin` | Orchestrate submission, rollout and OTA updates (gates G7, G8). One approval per action |
| `/mobile:monitor [release <version>\|crashes\|vitals\|reviews\|incident]` | Read-only post-release monitoring |
| `/mobile:maintain [check\|dependencies\|platform-policy\|expiry\|debt]` | Recurring read-only maintenance review |

## Workflows
Order and gates for common journeys: [workflows/README.md](../../workflows/README.md).
