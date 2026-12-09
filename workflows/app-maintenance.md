# Workflow: app maintenance

**Entry commands:** `/mobile:maintain` (recurring maintenance review) and `/mobile:monitor` (ongoing production monitoring). Both are read-only; every change they find is routed to another workflow. Supporting skills: [`/mobile:audit`](../skills/audit/SKILL.md) (dependencies scope), [`/mobile:security`](../skills/security/SKILL.md), [`/mobile:migrate`](../skills/migrate/SKILL.md).

## Entry criteria
- The app is released or in active development, with a baseline (`docs/audit/*`) or TECHNICAL-STACK.
- A cadence agreed with the user (for example monthly maintenance, monitoring after each release and weekly afterwards), recorded in PROJECT-STATUS. The framework does not schedule runs on its own.

## Steps
```mermaid
flowchart TD
  C["Cadence: maintain run"] --> DH["Dependency health: outdated, advisories (read-only)"]
  DH --> OS["OS/SDK and store-policy changes, re-verified at source"]
  OS --> DP["Deprecations, cert/profile/key expiry dates"]
  DP --> TD["Framework doc freshness, technical debt"]
  TD --> RP["MAINTENANCE-REPORT"]
  RP --> RT{"Route each finding"}
  RT -->|upgrade or migration| MG["modernization workflow: GM"]
  RT -->|security finding| SC["security review"]
  RT -->|defect| BF["bug-fix workflow: GS"]
  RT -->|small change or feature| FT["new-feature workflow: GS"]
  RT -->|later| BL["BACKLOG task"]
  M["monitor: crashes, ANRs, performance, reviews, backend errors"] --> TH{"Threshold breached?"}
  TH -->|no| MR["MONITORING-REPORT"]
  TH -->|yes| IN["INC-NNN; recommend halt / hotfix"]
  IN --> BF
```

| # | Step | Command | Owner (agent) | Output |
|---|---|---|---|---|
| 1 | Dependency health with read-only commands (outdated, advisories, no fix flags) | `/mobile:maintain`, `/mobile:audit dependencies` | mobile-architect | Findings with exact versions |
| 2 | OS/SDK and store-policy changes (target API deadlines, Xcode/SDK upload requirements), each re-verified at the official source with URL and date | `/mobile:maintain` | ios-specialist, android-specialist | Findings with sources |
| 3 | Deprecations; certificate, provisioning profile and key expiry (dates only, never secrets) | `/mobile:maintain` | ios-specialist, android-specialist | Expiry table |
| 4 | Framework doc freshness (docs vs code), technical debt review | `/mobile:maintain` | technical-writer, mobile-architect | Findings |
| 5 | Write the report and create BACKLOG tasks with priority and due date where a deadline exists | `/mobile:maintain` | product-manager | `docs/operations/maintenance/YYYY-MM-<slug>.md`, BACKLOG rows |
| 6 | Route: upgrades → [modernization.md](modernization.md) (GM); security → `/mobile:security`; defects → [bug-fix.md](bug-fix.md); small changes → [new-feature.md](new-feature.md) | user decides | — | Plans, specs |
| 7 | Monitoring: crash-free users/sessions, ANRs, performance, reviews and ratings, backend errors, using the project's tools (third-party tools labelled) and store consoles | `/mobile:monitor` | qa-engineer, release-manager | `docs/operations/monitoring/YYYY-MM-DD-<version>.md` |
| 8 | Threshold breach (thresholds from the release's rollback plan, never invented): incident record, recommend halt or hotfix | `/mobile:monitor` | release-manager | `docs/operations/incidents/INC-NNN-<slug>.md` |

## Approval gates
None inside maintain or monitor (both read-only). Routed work carries its own gates: GM for upgrades, GS for fixes and features, G8 for a halt through `/mobile:deploy`, G5–G8 for a hotfix ([app-release.md](app-release.md)). Any command that modifies files (for example `npm audit fix`, a lockfile rewrite) needs approval and is not run by this workflow.

## Required artifacts
Maintenance report per run, BACKLOG rows for every actionable finding, monitoring reports, incident records, updated `docs/audit/DEPENDENCIES.md` when versions are re-read, PROJECT-STATUS entry with the date of the last run.

## Exit criteria
- Every finding is either routed (plan, spec, bug, task) or explicitly accepted by the user with a reason.
- Every external deadline has a source URL, verification date and a BACKLOG task with a due date.
- Monitoring reports exist for the period; open incidents have an owner and a next step.

## Failure handling
| Situation | Action |
|---|---|
| Advisory or outdated command unavailable offline | NOT RUN with reason; static read of lockfiles instead |
| Store or SDK policy cannot be verified at source | Label Unverified; do not set a deadline from memory |
| Certificate or key expires soon | High-priority BACKLOG task; renewal is a signing action needing explicit approval |
| Monitoring tool not configured | Record the gap; propose setup as a feature (dependency approval needed) |
| No rollback-plan thresholds | Report raw metrics only; ask the user to set thresholds; do not invent them |
| Critical regression in production | `INC-NNN`; recommend halt (`/mobile:deploy`, G8) and [bug-fix.md](bug-fix.md) hotfix path |
