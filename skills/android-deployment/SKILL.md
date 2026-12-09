---
name: android-deployment
description: Google Play deployment procedure for native Android apps and the Android host of Capacitor, React Native (bare and Expo/EAS) and Flutter apps. Modes - readiness (read-only checks plus a local release AAB build, results recorded in ANDROID-CHECKLIST), upload (Play Console, Play Developer Publishing API, eas submit, optional gradle-play-publisher or fastlane supply), track (internal, closed, open, production release), rollout (start or increase a staged rollout) and halt (halt or resume). Covers AAB, Play App Signing, upload key outside the repo, versionCode, target API re-check, closed-test requirement, mapping and native symbols. Every upload, track release, rollout change and halt needs the explicit G7 or G8 approval for that exact build; rollout percentages are never increased automatically. Use for "upload to Play", "internal track", "promote to production", "staged rollout", "halt rollout", "Android release checklist". Called by /mobile:release (readiness) and /mobile:deploy.
argument-hint: "<readiness | upload | track | rollout | halt> [versionName] [versionCode] [internal | closed | open | production] [percent | resume]"
---

# /mobile:android-deployment

## Purpose
Carry one Android App Bundle from a verified release commit to Google Play users through the testing tracks and a staged production rollout, with evidence for every check and a separate explicit approval for every Play action. Owns the Android-specific procedure: AAB build, signing readiness, versionCode, tracks, staged rollout, halt, and mapping/symbol files. Release scope and the rollback plan belong to `/mobile:release`; orchestration and history belong to `/mobile:deploy`.

## When to use
- Use: `readiness` from `/mobile:release` before gate G6; `upload`, `track`, `rollout`, `halt` from `/mobile:deploy` after G6, or directly by the user for one action.
- Do not use: to choose versions or write release notes (`/mobile:release`); for the store listing, Data safety form, content rating or review notes (`/mobile:app-store-preparation`); for Android vitals and review monitoring (`/mobile:monitor`); to fix Gradle or R8 errors (`mobile:android-specialist` through `/mobile:bugfix`); for iOS (`/mobile:ios-deployment`).

## Inputs
`$ARGUMENTS`: mode first, then optional versionName, versionCode, track and percentage.

| Mode | What it does | External effect | Gate |
|---|---|---|---|
| `readiness` | Read-only checks + local release AAB; fills `docs/release/ANDROID-CHECKLIST.md` | None | Feeds G6 |
| `upload` | Uploads the approved AAB to Play (as a draft release, or to the internal track if that is the approved target) | Build stored by Play; versionCode consumed | G7 |
| `track` | Creates or promotes a release on `internal`, `closed`, `open` or `production` | Testers or users can install | G7; `production` also G8 |
| `rollout` | Starts a staged rollout or increases its percentage (production, open or closed) | More users receive the update | G8 for each start and each increase |
| `halt` | Halts a staged rollout, or resumes it (`resume`) | Stops or restarts delivery to new users | G8 for each |

Also needed: the approval record for the exact action and build (see Safety), the AAB path, the Play app the user confirms (package name), and which upload path the project uses.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `tracking/RELEASE-STATUS.md`, `docs/release/RELEASE-PLAN-<version>.md`, `docs/release/ROLLBACK-PLAN.md`, `docs/release/ANDROID-CHECKLIST.md`, `docs/release/RELEASE-HISTORY.md` (highest versionCode uploaded), the decision log in `tracking/PROJECT-STATUS.md`.
3. Platforms from `.mobile-framework/config` (`platforms=`) or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`.
4. Always `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md`. For a cross-platform app also `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/build-release.md` for the detected platform (capacitor, react-native or flutter) for host preparation and where versionCode is set.
5. Mode references: `${CLAUDE_SKILL_DIR}/reference/readiness-checks.md` (readiness), `${CLAUDE_SKILL_DIR}/reference/upload-paths.md` (upload), `${CLAUDE_SKILL_DIR}/reference/tracks-and-rollout.md` (track, rollout, halt).
6. Checklist template: `${CLAUDE_PLUGIN_ROOT}/templates/release/ANDROID-CHECKLIST.md`.

## Workflow
1. **Identify the build.** Record commit, `git status --short`, `applicationId`, `versionName`, `versionCode`, `targetSdk` (from the Gradle files or the host's version source per adapter) and the AAB path. All later steps refer to this exact versionCode.
2. **Re-verify Play rules** used in this run on their source pages (target API level, App Bundle, Play App Signing, closed-test requirement, staged rollout behaviour, deobfuscation files). Record URL, date and fact in the "Store rules re-verified" table of `docs/release/ANDROID-CHECKLIST.md`. A rule that cannot be re-verified is marked Unverified and blocks G6.
3. **Mode `readiness`** (read-only, except the local build):
   1. Run the checks in `${CLAUDE_SKILL_DIR}/reference/readiness-checks.md`: versionCode above every uploaded build, target API, AAB build, signing readiness (upload key outside the repo, Play App Signing state reported by the user), R8 and mapping file, native debug symbols, manifest review, closed-test status for new personal accounts.
   2. Prepare the host if cross-platform (per adapter) and build with `./gradlew bundleRelease` (or the flavor task, `flutter build appbundle`). Do not create keystores or edit signing files.
   3. Record each item as PASSED / FAILED / PARTIAL / NOT RUN with command and output excerpt. Play Console facts (Play App Signing enrolled, closed-test days, Data safety submitted) are "Reported by user".
   4. Write `docs/release/ANDROID-CHECKLIST.md` and return the result to `/mobile:release`. Readiness never sets G6 itself.
4. **Mode `upload`**: check the approval record and that G6 is recorded. Choose the path in `${CLAUDE_SKILL_DIR}/reference/upload-paths.md` that the project already uses. Always state the target track and release status explicitly (some tools default to production or to a completed release). Run or hand to the user; record the result.
5. **Mode `track`**: follow `${CLAUDE_SKILL_DIR}/reference/tracks-and-rollout.md`. Promote the already-tested build; do not rebuild. Production needs the closed-test requirement met (new personal accounts), Data safety and content rating done (`/mobile:app-store-preparation`), and a rollback plan.
6. **Mode `rollout`**: one percentage per approval. State current and requested percentage, the monitoring evidence since the last step (`/mobile:monitor` report) and the thresholds from `docs/release/ROLLBACK-PLAN.md`. Never schedule or script automatic increases.
7. **Mode `halt`**: halt is the fast mitigation when a threshold is breached; still ask G8 with the evidence, in one short message. Users who already have the update keep it. Resume is a separate G8 decision. A fix ships as a new AAB with a higher versionCode.
8. **Record.** Update `tracking/RELEASE-STATUS.md` (track, versionCode, status, rollout %, stage: BUILDING, READY, SUBMITTED, IN_REVIEW, ROLLING_OUT, RELEASED, HALTED) and the "Gate and action log" of `docs/release/ANDROID-CHECKLIST.md`. `/mobile:deploy` writes `docs/release/RELEASE-HISTORY.md`; when called directly, append there yourself. Store the AAB, mapping file and symbol file locations (not contents) with the release record.

## Agent delegation
- `mobile:release-manager`: drives every mode, prepares gate questions, records results.
- `mobile:android-specialist`: Gradle, R8 and signing-configuration diagnosis (read-only unless an approved task), manifest review, symbol file setup.
- `mobile:qa-engineer`: smoke test of the minified release build, testing-track evidence.
- `mobile:security-reviewer`: pre-release review evidence when `/mobile:release` has not produced it yet.

## Artifacts
| File | Written by mode |
|---|---|
| `docs/release/ANDROID-CHECKLIST.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/release/ANDROID-CHECKLIST.md`) | `readiness`; gate and action log rows in every mode |
| `tracking/RELEASE-STATUS.md` (Play rows: track, versionCode, status, rollout %) | all |
| `docs/release/RELEASE-HISTORY.md` entry | external-action modes, when not called by `/mobile:deploy` |
| Local AAB, R8 mapping file, native debug symbols (not committed) | `readiness`, `upload` |

## Validation
- Readiness: every checklist row has a result word and evidence or a reason; every store rule row has URL and today's date; build command, exit code and AAB path recorded; versionCode compared with the highest uploaded value (or marked unknown and asked).
- External modes: an approval record matching gate, action, versionCode, track and percentage exists before the action; the outcome (Play Console state reported by the user, or API/tool output) is recorded with time.
- No keystore, `key.properties` or service-account JSON in the repo or the diff; secrets appear only by variable or file-location name.
- No rollout percentage changed without its own approval; no automation that increases it.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`.
- **Approval record.** `upload`, `track`, `rollout` and `halt` run only with an approval for that action and that build: gate (G7/G8), action, package name, versionName, versionCode, AAB path and SHA-256 (upload), track, release status, rollout percentage, date, recorded in the decision log. It comes from `/mobile:deploy` or is asked directly per `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`. If it is missing, from an earlier session, or names another build, track or percentage: refuse, report `NEEDS APPROVAL (<gate>)` and end with the exact question.
- Readiness is read-only except the local build. It never uploads, never runs `keytool`, never writes `key.properties`/`keystore.properties` or `signingConfigs`, never changes `applicationId`.
- The upload keystore and its passwords stay outside the repository (developer machine secure location or CI secret store). The Play service-account JSON key is referenced by environment variable or file-location name only; the agent never prints, copies or commits it, and never creates service accounts or keys.
- Third-party tools (gradle-play-publisher, fastlane supply, EAS) are labelled third-party and used only when the project already uses them; every upload or release they perform is G7/G8. The guard hook asks for `fastlane supply`/`upload_to_play_store` and `eas submit`; it does not catch Gradle publish tasks or direct API calls, so the agent checks the approval itself.
- Binaries cannot be recalled and versionCodes cannot be reused. Mitigation is halting the rollout, server-side flags and a hotfix build per `docs/release/ROLLBACK-PLAN.md`.

## Documentation updates
- `docs/release/ANDROID-CHECKLIST.md`, `tracking/RELEASE-STATUS.md` (every mode).
- Decision log in `tracking/PROJECT-STATUS.md` for each approval asked here.
- `docs/release/RELEASE-HISTORY.md` for external actions when not orchestrated by `/mobile:deploy`.
- `tracking/BLOCKERS.md` for failed readiness items that block G6 (for example the closed-test period not yet complete), `tracking/CURRENT-FOCUS.md` next actions.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include mode, versionName and versionCode, commit, the checklist result table (readiness) or the action taken with its approval reference, track, status and rollout percentage (other modes), Play rules re-verified with dates, and the next gate question if one is pending.
