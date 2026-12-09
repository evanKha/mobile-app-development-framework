# Rollback plan

_Target path: `docs/release/ROLLBACK-PLAN.md` (one section per release, newest first) · Owner: release-manager_

<!--
Store binaries cannot be recalled once users have installed them. "Rollback" in this plan means:
halting a rollout, switching features off server-side, and shipping a fixed build with a higher build number.
Every threshold below is agreed with the user and recorded with the date. Never invent a threshold or copy one from another app.
If no threshold is agreed, write "not agreed" — gate G8 cannot pass until it is.
-->

## Release x.y.z (iOS build <n>, Android versionCode <n>)
- **Agreed with user on:** YYYY-MM-DD (decision log row)
- **Monitoring source(s):** <!-- e.g. App Store Connect / Xcode Organizer, Play Console Android vitals, Crashlytics, Sentry (third-party: label as such) -->
- **Baseline:** previous release x.y.z values, measured YYYY-MM-DD from <source>

### 1. Thresholds
<!-- Read by /mobile:monitor. Every value is agreed with the user; "not agreed" blocks G8. Source = which platform metric / tool AND who agreed, with date. -->
| Metric | Halt threshold | Hotfix threshold | Source | Baseline (previous release) | Observation window |
|---|---|---|---|---|---|
| Crash-free users | | | <metric source>; agreed by user YYYY-MM-DD | | |
| Crash-free sessions | | | | | |
| ANR rate (Android) | | | | | |
| Key flow failure (e.g. login, checkout) | | | | | |
| Backend error rate for this app version | | | | | |
| Store reviews reporting a new defect | | | | | |

<!-- Leave a row "not monitored — <reason>" rather than deleting it. -->

### 2. Who decides
- Recommends a halt: `/mobile:monitor` (read-only).
- Executes a halt: `/mobile:deploy halt <platform>`, only with the user's explicit approval for that action (G8).
- Contacts: <!-- names or roles; no phone numbers or personal data unless the team wants them here -->

### 3. Mitigations, fastest first
| # | Action | Platform | Effect | Reversible? | Prerequisite |
|---|---|---|---|---|---|
| 1 | Pause phased release | iOS | Stops automatic updates to new users; users who already updated keep the build | Yes (resume) | Phased release was enabled |
| 2 | Halt staged rollout | Android | Stops the release reaching more users; installed users keep it | Yes (resume) | Staged rollout in progress |
| 3 | Disable feature by server-side flag / remote config | both | Hides the faulty path without a new build | Yes | Flag exists in this build: <name> |
| 4 | Backend compatibility fix | both | Fixes behaviour for installed builds | Depends | Backend owner available |
| 5 | Hotfix release (`/mobile:release hotfix BUG-NNN`) | both | Ships a fixed build with a higher build number | New release | Full gate path G4–G8 |

Flags available in this release (name, default, owner):
-

### 4. Data and backend
- Schema or API changes in this release: <!-- none | list; can old app builds still work after a backend rollback? -->
- Migration reversibility: <!-- link to PLAN-NNN if a migration is involved -->

### 5. Communication
- In-app message / status page / support macro: <!-- what exists; never send messages without the user's approval -->

### 6. Outcome log
| Date | Signal observed | Decision | Approved by | Recorded in |
|---|---|---|---|---|
