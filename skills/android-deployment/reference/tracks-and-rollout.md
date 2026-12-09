# Android deployment: tracks, staged rollout and halt

Verified: 2026-12-09 against the sources listed in each section.

Play Console actions are done by the user in the web UI, or by the project's existing automation (API, gradle-play-publisher, fastlane supply, EAS) after approval. The agent states the exact action, the versionCode, track and percentage, and what is reversible; then records what happened.

## Tracks
| Track | Purpose | Gate | Preconditions |
|---|---|---|---|
| internal | Fast distribution to a small internal tester list | G7 | Upload done; testers managed by the user |
| closed | Invited testers; also the track used to meet the closed-test requirement | G7 | Data safety form submitted (required for closed and open testing) |
| open | Public opt-in testing | G7 | Data safety, content rating, store listing ready |
| production | All users (optionally staged) | G7 and G8 | Production access granted (closed-test requirement for new personal accounts), G6 passed, rollback plan and monitoring in place |

Facts:
- Personal developer accounts created after 13 Nov 2023 must run a closed test with at least 12 opted-in testers for at least 14 consecutive days before applying for production access. https://support.google.com/googleplay/android-developer/answer/14151465 (verified 2026-12-09). Track the start date and tester count in `docs/release/ANDROID-CHECKLIST.md`; until met, production is a blocker in `tracking/BLOCKERS.md`.
- The Data safety form is required for all published apps including closed and open testing; apps only on internal testing are exempt. https://support.google.com/googleplay/android-developer/answer/10787469 (verified 2026-12-09). Owned by `/mobile:app-store-preparation`.
- Promote the tested build (same versionCode) instead of rebuilding.

## Staged rollout
From https://support.google.com/googleplay/android-developer/answer/6346149 (verified 2026-12-09):
- Staged rollouts work for production and testing tracks. Country targeting options exist only when updating a production release.
- "Staged rollouts can only be used for app updates, not when publishing an app for the first time." Plan the first production publication without a percentage limit (Assumption: risk is then limited by country selection and server-side flags; confirm with the user).
- The percentage does not rise on its own. It is raised manually (Manage rollout → Update rollout).
- Halt: Releases tab → Manage rollout → Halt rollout. Resume: Resume rollout or Update rollout with a percentage. People who already have the update stay on it.
- API equivalent: release `status` `inProgress` with `userFraction`, `halted`, `completed` (https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks, verified 2026-12-09).

Framework rules:
- Percentages and the minimum observation time between steps come from `docs/release/RELEASE-PLAN-<version>.md` and `docs/release/ROLLBACK-PLAN.md`. This skill does not invent them.
- Each start and each increase is its own G8 approval, asked with: current %, requested %, time since last step, `/mobile:monitor` result against the rollback-plan thresholds.
- Never configure tools to increase the percentage automatically (for example a CI job that bumps `userFraction` or fastlane `rollout` on a schedule). Setting fastlane `rollout` to 1 or `release_status` `completed` completes the rollout: that is a 100% G8 decision.

## Halt and resume
1. Trigger: a threshold in the rollback plan is breached (reported by `/mobile:monitor`) or the user decides.
2. Ask G8 in one short message: "Halt the production rollout of <versionName> (<versionCode>) at <n>%? Users who already updated keep this version. Reversible: yes, by resume." Do not wait for a full report when a threshold is clearly breached, but do wait for the user's yes.
3. The user halts in Play Console, or the approved automation sets `status: halted`. Record time; set `tracking/RELEASE-STATUS.md` stage `HALTED`.
4. Next: hotfix through `/mobile:release` (new AAB, higher versionCode) and `/mobile:bugfix`, or resume (separate G8) once the cause is understood.

## Unverified
- Tester-count limits per testing track, review durations for testing tracks and production, and whether managed publishing is enabled for the app: not read for this skill. Ask the user or read the current Play Console Help before relying on them.
- `eas.json` `rollout` option for Android submissions: not verified.

## Sources
- https://support.google.com/googleplay/android-developer/answer/14151465
- https://support.google.com/googleplay/android-developer/answer/10787469
- https://support.google.com/googleplay/android-developer/answer/6346149
- https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks
- https://docs.fastlane.tools/actions/upload_to_play_store/
