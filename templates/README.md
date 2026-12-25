# Templates

| Folder | Used by | How |
|---|---|---|
| `scaffold/` | `scripts/init.sh` | Copied into the app repo for both modes (create-only) |
| `greenfield/`, `brownfield/` | `scripts/init.sh` | Mode overlays. A file here replaces the `scaffold/` file at the same path, or adds a new one |
| `product/`, `specification/`, `architecture/`, `design/`, `audit/`, `quality/`, `release/`, `operations/`, `tracking/` | Skills | Document structures that Claude fills in. Never copied blindly |

## Document templates by skill

| Template | Filled by | Target in the app repo |
|---|---|---|
| `product/IDEA-BRIEF.md` | `/mobile:idea` | `docs/product/IDEA-BRIEF.md` |
| `product/MARKET-RESEARCH.md` | `/mobile:research` | `docs/product/MARKET-RESEARCH.md` |
| `product/PRODUCT-REVIEW.md` | `/mobile:product-review` | `docs/product/reviews/YYYY-MM-DD-<scope>.md` |
| `product/VISION.md`, `PRD.md`, `ROADMAP.md` | `/mobile:prd` | `docs/product/`, `plans/roadmap/ROADMAP.md` |
| `design/USER-FLOWS.md`, `NAVIGATION.md`, `DESIGN-SYSTEM.md`, `UI-SPEC.md` | `/mobile:design` | `docs/design/` (UI specs: `ui-specifications/FEAT-NNN-<screen>.md`) |
| `architecture/TECH-SELECTION.md`, `OVERVIEW.md`, `TECHNICAL-STACK.md`, `DATA-FLOW.md`, `ADR.md` | `/mobile:architect` | `docs/architecture/`, `docs/decisions/` |
| `architecture/CODEBASE-MAP.md` | `/mobile:audit` | `docs/architecture/CODEBASE-MAP.md` |
| `architecture/DATABASE.md` | `/mobile:database-design` | `docs/architecture/DATABASE.md` |
| `architecture/API-CONTRACTS.md` | `/mobile:api-design` | `docs/architecture/API-CONTRACTS.md` |
| `specification/feature/*` | `/mobile:feature` | `specs/features/FEAT-NNN-<slug>/` |
| `specification/BUG.md` | `/mobile:bugfix` | `specs/bugs/BUG-NNN-<slug>.md` |
| `specification/IMPLEMENTATION-PLAN.md`, `TECHNICAL-SPEC.md` | `/mobile:feature`, `/mobile:architect` | `plans/implementation/`, `specs/technical/` |
| `specification/MIGRATION-PLAN.md` | `/mobile:migrate` | `plans/implementation/PLAN-NNN-migrate-<slug>.md` |
| `audit/*` | `/mobile:audit`, `/mobile:security` | `docs/audit/`, `docs/features/FEATURE-INVENTORY.md` |
| `quality/TEST-STRATEGY.md`, `TEST-REPORT.md` | `/mobile:test` | `docs/quality/` |
| `quality/CODE-REVIEW.md` | `/mobile:code-review` | `docs/quality/code-reviews/` |
| `quality/PERFORMANCE-REPORT.md` | `/mobile:performance-audit` | `docs/quality/performance/` |
| `release/RELEASE-PLAN.md`, `ROLLBACK-PLAN.md` | `/mobile:release` | `docs/release/RELEASE-PLAN-<version>.md`, `docs/release/ROLLBACK-PLAN.md` |
| `release/RELEASE-HISTORY.md` | `/mobile:release`, `/mobile:deploy` | `docs/release/RELEASE-HISTORY.md` |
| `release/STORE-LISTING.md`, `PRIVACY-DECLARATIONS.md` | `/mobile:app-store-preparation` | `docs/release/` |
| `release/IOS-CHECKLIST.md` | `/mobile:ios-deployment` (readiness) | `docs/release/IOS-CHECKLIST.md` |
| `release/ANDROID-CHECKLIST.md` | `/mobile:android-deployment` (readiness) | `docs/release/ANDROID-CHECKLIST.md` |
| `operations/MONITORING-REPORT.md`, `INCIDENT.md` | `/mobile:monitor` | `docs/operations/monitoring/`, `docs/operations/incidents/INC-NNN-<slug>.md` |
| `operations/MAINTENANCE-REPORT.md` | `/mobile:maintain` | `docs/operations/maintenance/` |
| `tracking/SESSION.md` | `/mobile:handoff` | `tracking/sessions/` |

Placeholders that `init.sh` substitutes: `{{PROJECT_NAME}}`, `{{DATE}}`, `{{MODE}}`, `{{PLATFORMS}}`, `{{FRAMEWORK_VERSION}}`.

Guidance comments (`<!-- … -->`) are instructions to the author. Remove them once the section is filled.
