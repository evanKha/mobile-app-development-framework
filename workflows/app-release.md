# Workflow: app release

**Entry commands:** `/mobile:release` (scope, versioning, readiness, ends at G6; `hotfix` for the hotfix path), then `/mobile:deploy` (upload, beta, submission, release and rollout, G7/G8), then `/mobile:monitor`. Supporting skills: `app-store-preparation`, `ios-deployment`, `android-deployment`, [`/mobile:test`](../skills/test/SKILL.md), [`/mobile:security`](../skills/security/SKILL.md). Store binaries cannot be recalled: rollback means halting the rollout, server-side flags and a hotfix release.

## Entry criteria
- G4 recorded for the release scope; the release candidate commit is named.
- Platform adapters' `build-release.md` read for the detected platforms.
- Store accounts exist; credentials (App Store Connect API key, Play service-account JSON) are referenced by environment variable or keychain item name only, never in chat or repo.

## Steps
| # | Step | Command | Owner (agent) | Output |
|---|---|---|---|---|
| 1 | Release scope, version and build numbers, branch/tag proposal; stage PLANNING | `/mobile:release` | release-manager | `docs/release/RELEASE-PLAN-<version>.md`, RELEASE-STATUS |
| 2 | Release-candidate QA; **G5** evidence checked ([app-testing.md](app-testing.md)); stage QA | `/mobile:test` | qa-engineer | Test report |
| 3 | Pre-release security and privacy review | `/mobile:security release` | security-reviewer | `docs/audit/SECURITY.md` update |
| 4 | Store listing, screenshots checklist, App Privacy / Data safety worksheets, privacy manifest, content rating, review notes and demo-account instructions (no real credentials), compliance checks, export compliance | `app-store-preparation` | release-manager, technical-writer | `STORE-LISTING.md`, `PRIVACY-DECLARATIONS.md` |
| 5 | Readiness mode: signing readiness, version/build numbers, local archive or AAB build, symbol files; store rules re-verified at source with URL and date; stage BUILDING | `ios-deployment` / `android-deployment` (readiness) | ios-specialist, android-specialist | `IOS-CHECKLIST.md`, `ANDROID-CHECKLIST.md` |
| 6 | Release notes, CHANGELOG version section, rollback plan with monitoring thresholds | `/mobile:release` | release-manager | `ROLLBACK-PLAN.md`, CHANGELOG |
| 7 | **G6** release readiness; stage READY | `/mobile:release` | user | Decision-log row |
| 8 | **G7** per build and action: upload; TestFlight (internal, external with beta review) / Play testing tracks (internal, closed, open) | `/mobile:deploy` | release-manager | RELEASE-STATUS tracks, RELEASE-HISTORY |
| 9 | **G7**: submit for review; stage SUBMITTED → IN_REVIEW | `/mobile:deploy` | release-manager | RELEASE-HISTORY |
| 10 | **G8**: release; iOS phased release or Play staged rollout; each Play percentage increase, each pause/resume is its own G8; stage ROLLING_OUT | `/mobile:deploy` | release-manager | Rollout % per track |
| 11 | Monitor against the rollback plan's thresholds; recommend continue, halt or hotfix | `/mobile:monitor` | qa-engineer, release-manager | `docs/operations/monitoring/YYYY-MM-DD-<version>.md` |
| 12 | 100% reached and post-release check-in done → RELEASED; or halt (G8) → HALTED and hotfix | `/mobile:deploy`, `/mobile:release hotfix` | release-manager | RELEASE-STATUS, INCIDENT record if any |

Rollout facts for planning (re-verify at release time): Apple phased release 1% → 2% → 5% → 10% → 20% → 50% → 100% over 7 days for automatic-update users, pausable for up to 30 days in total ([source](https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/), verified 2026-12-09). Play staged rollouts do not increase automatically and can be halted and resumed ([source](https://support.google.com/googleplay/android-developer/answer/6346149), verified 2026-12-09). New personal Play accounts need a closed test with at least 12 opted-in testers for at least 14 consecutive days before production access ([source](https://support.google.com/googleplay/android-developer/answer/14151465), verified 2026-12-09).

## Rollout state machine
`tracking/RELEASE-STATUS.md` stage values:
```mermaid
stateDiagram-v2
  [*] --> PLANNING
  PLANNING --> BUILDING
  BUILDING --> QA
  QA --> BUILDING: G5 fails, fix and rebuild
  QA --> READY: G5 + G6
  READY --> SUBMITTED: G7 submit
  SUBMITTED --> IN_REVIEW
  IN_REVIEW --> READY: rejected, fix and resubmit
  IN_REVIEW --> ROLLING_OUT: approved + G8 release
  ROLLING_OUT --> ROLLING_OUT: G8 each increase
  ROLLING_OUT --> HALTED: G8 halt or pause
  HALTED --> ROLLING_OUT: G8 resume
  HALTED --> [*]: superseded by hotfix release
  ROLLING_OUT --> RELEASED: 100% + check-in
  RELEASED --> [*]
```
A hotfix starts a new release at PLANNING with a higher build number / versionCode.

## Approval gates
G5 (checked, not re-asked, by `release`), G6, G7 (each upload and each submission, per build), G8 (release, each rollout increase, halt, pause, resume). Earlier approvals never carry over to another build or action.

## Required artifacts
`docs/release/RELEASE-PLAN-<version>.md`, `ROLLBACK-PLAN.md`, `RELEASE-HISTORY.md`, `STORE-LISTING.md`, `PRIVACY-DECLARATIONS.md`, `IOS-CHECKLIST.md` / `ANDROID-CHECKLIST.md` (with store-rule URLs and dates), release-candidate test report, CHANGELOG version section, RELEASE-STATUS, monitoring reports.

## Exit criteria
- RELEASE-STATUS is RELEASED with every action in RELEASE-HISTORY, or HALTED with an incident record and a hotfix release planned.
- Ongoing monitoring continues per [app-maintenance.md](app-maintenance.md).

## Failure handling
| Situation | Action |
|---|---|
| G5 evidence missing or failed | Stop at QA; run [app-testing.md](app-testing.md) or [bug-fix.md](bug-fix.md) |
| Signing or provisioning not ready | Record in the checklist; key or profile creation only with explicit approval; never move secrets into the repo |
| Store rule changed since the research date | Update the checklist with the new source and date; re-ask G6 if readiness changed |
| Upload or processing fails | Record the error; do not retry with a different build without a new G7 |
| Review rejection | Record the guideline cited; fix via [bug-fix.md](bug-fix.md) or metadata change; new G7 to resubmit |
| Monitoring threshold breached | `/mobile:monitor` recommends halt; `/mobile:deploy` halts only after G8; incident `INC-NNN`; `/mobile:release hotfix` |
