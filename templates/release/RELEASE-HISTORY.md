# Release history

_Target path: `docs/release/RELEASE-HISTORY.md` · Append-only: add rows, never edit or delete earlier ones (correct with a new row that references the old one)._

<!--
This file is the project's record of every build number ever uploaded, so the next release can pick a higher one.
Never record secrets, credentials, API key contents or tester personal data. Artifact locations only.
-->

## Build numbers used
| Date | Platform | Version | Build number / versionCode | Commit | Uploaded to | Notes |
|---|---|---|---|---|---|---|
<!-- One row per upload attempt, including failed or rejected ones: a number that reached the store cannot be reused. -->

## Store actions
| Date (time, timezone) | Version | Platform | Build | Action | Track / channel | Result | Approval (gate, decision log date) | Command or console step |
|---|---|---|---|---|---|---|---|---|
<!-- Actions: upload, beta distribution, submit for review, review result, release, rollout % change, pause/halt, resume, complete. Result: PASSED / FAILED / pending, with the store's status text. -->

## OTA updates
| Date (time, timezone) | Platform | Target binary (version, build, runtime) | Channel | Update group | Commit | Action | Rollout % | Result | Approval (gate, decision log date) |
|---|---|---|---|---|---|---|---|---|---|
<!-- Only for React Native (EAS Update) or Capacitor live updates, written by /mobile:deploy ota. Actions: publish, rollout % change, rollback. -->

## Releases
### x.y.z — YYYY-MM-DD
- **Type:** regular | hotfix (BUG-NNN)
- **Release plan:** `docs/release/RELEASE-PLAN-x.y.z.md`
- **Tag:** `vx.y.z` at <sha>
- **Builds:** iOS <n>, Android versionCode <n>
- **Artifacts kept at:** <!-- archive / dSYM location, R8 mapping location, AAB checksum -->
- **Final state:** RELEASED | HALTED at <n>% | superseded by x.y.z
- **Incidents:** <!-- INC-NNN links, or none -->
