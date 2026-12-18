# Hotfix path and rollback planning

## 1. Rollback plan: what "rollback" can mean for a store app
A store binary cannot be recalled from devices that installed it, and a build number cannot be reused. The plan therefore lists, fastest first:
1. **Stop further spread**: pause the iOS phased release (possible for up to 30 days in total; https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/) or halt the Play staged rollout (https://support.google.com/googleplay/android-developer/answer/6346149). Both verified 2026-12-09 in the framework research notes; re-verify on the day. Executed only by `/mobile:deploy halt` with G8 approval.
2. **Switch the faulty path off without a build**: server-side flags or remote configuration that exist *in this build*. List their names in the plan; a flag that is not in the shipped build does not help.
3. **OTA update** (React Native with EAS Update, or Capacitor with a live-update service already in this build): only when the fix has no native part and the OTA policy is recorded. Same gates G4–G5 on the fix, then G8 through `/mobile:deploy ota` (`${CLAUDE_PLUGIN_ROOT}/skills/deploy/reference/ota.md`). Not available for native iOS, native Android or Flutter in this framework.
4. **Backend compatibility**: if the release depends on backend changes, state whether old app builds keep working if the backend is rolled back, and the reverse.
5. **Hotfix release** with a higher version and build number (section 3).

If phased release / staged rollout is not used, mitigation 1 does not exist: say so in the plan so the user can decide with that knowledge.

## 2. Halt thresholds: agreed, never invented
- Ask the user for each halt threshold and each hotfix threshold in the ROLLBACK-PLAN table (columns Metric | Halt threshold | Hotfix threshold | Source; crash-free users and sessions, ANR rate, key-flow failure, backend error rate, reviews). Offer to show the previous release's measured values as a baseline (from `docs/operations/monitoring/` or the user's console), clearly labelled as measurements, not recommendations.
- Do not propose numbers from general knowledge or "industry standards". If the user asks for a suggestion, explain that the framework does not supply defaults and that store-side thresholds (for example Play Android vitals bad-behaviour thresholds) must be read on the official page that day before being cited.
- Record each agreed value with the date and "agreed by user, in session". Unset thresholds stay "not agreed", and G8 cannot pass (see `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`).
- `/mobile:monitor` compares live data with these thresholds and recommends; it does not halt.

## 3. Hotfix (`/mobile:release hotfix BUG-NNN`)
Entry conditions:
- `specs/bugs/BUG-NNN-*.md` exists, its status is `VERIFIED`, and the fix has a regression test that failed before and passes after (from `/mobile:bugfix`). If not, stop and hand to `/mobile:bugfix BUG-NNN`.
- The bug affects a version that is live or rolling out (check RELEASE-STATUS / RELEASE-HISTORY).

Steps:
1. **Scope**: the fix only, plus anything the user explicitly adds. Every extra item widens risk; list it in the plan.
2. **Version**: PATCH bump of the version in production (for example 2.4.0 → 2.4.1); new build numbers higher than any uploaded build (versioning reference §2).
3. **Branch proposal**: `hotfix/<version>` from the tag of the affected release (`git tag --list`); cherry-pick or merge the fix commit. If no tag exists, ask the user which commit is in production; never assume `main`.
4. **Plan**: `docs/release/RELEASE-PLAN-<version>.md` with Type = hotfix (BUG-NNN); RELEASE-STATUS stage PLANNING.
5. **Gates are not skipped**: G4 (the fix task DONE with evidence), G5 (`/mobile:test` on the hotfix commit: the regression test plus the critical suite from the approved strategy), G6 (readiness checklist; store rules re-verified today), then `/mobile:deploy` for G7/G8. Urgency changes the pace, not the gates.
6. **Rollback plan**: a new section for the hotfix version, with thresholds agreed again (they may equal the previous ones if the user says so).
7. **Merge back**: open item until the fix is on the main line.
8. **Ongoing rollout of the faulty version**: if it is still rolling out, recommend `/mobile:deploy halt` to the user first; do not halt from this skill.

Not verified by this framework (do not promise): Apple expedited review availability and timing, review durations on either store.
