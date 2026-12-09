---
name: ios-deployment
description: iOS store deployment procedure for native iOS apps and the iOS host of Capacitor, React Native (bare and Expo/EAS) and Flutter apps. Modes - readiness (read-only checks plus a local release archive, results recorded in IOS-CHECKLIST), upload (Xcode Organizer, xcodebuild -exportArchive with destination=upload, Transporter, xcrun altool, eas submit, optional fastlane), testflight (internal and external groups, beta App Review), submit (App Review submission), release (manual or automatic release option) and phased (enable, pause, resume, release to all users). Every upload, submission, release and phased-release change requires the explicit G7 or G8 approval for that exact build. Use for "archive for App Store", "upload to TestFlight", "submit to App Review", "release iOS", "phased release", "pause phased release", "dSYM", "iOS release checklist". Usually called by /mobile:release (readiness) and /mobile:deploy (all other modes).
argument-hint: "<readiness | upload | testflight | submit | release | phased> [version] [build] [pause | resume | all-users]"
---

# /mobile:ios-deployment

## Purpose
Carry one iOS build from a verified release commit to App Store users, step by step, with evidence for every check and a separate explicit approval for every external action. Owns the iOS-specific procedure: archive, export, upload, TestFlight distribution, App Review submission, release option, phased release and dSYM retention. Release scope, version choice and the rollback plan belong to `/mobile:release`; orchestration of store actions and history belongs to `/mobile:deploy`.

## When to use
- Use: `readiness` from `/mobile:release` before gate G6; `upload`, `testflight`, `submit`, `release`, `phased` from `/mobile:deploy` after G6, or directly by the user for one action.
- Do not use: to choose the version or write release notes (`/mobile:release`); for store listing, screenshots, App Privacy answers or review notes (`/mobile:app-store-preparation`); for post-release crash and review monitoring (`/mobile:monitor`); to fix build errors (`mobile:ios-specialist` through `/mobile:bugfix`); for Android (`/mobile:android-deployment`).

## Inputs
`$ARGUMENTS`: mode first, then optional version and build number, then the phased sub-action.

| Mode | What it does | External effect | Gate |
|---|---|---|---|
| `readiness` | Read-only checks + local Release archive; fills `docs/release/IOS-CHECKLIST.md` | None | Feeds G6 |
| `upload` | Sends the approved build to App Store Connect | Build appears in App Store Connect / TestFlight | G7 |
| `testflight` | Adds the build to internal or external TestFlight groups; external may trigger beta App Review | Testers can install | G7 |
| `submit` | Submits the version with this build for App Review | Apple reviews it | G7 (plus G8 if an automatic release option is chosen) |
| `release` | Releases a version in Pending Developer Release, or confirms the automatic release option | Users can download | G8 |
| `phased` | Enables phased release before release, or `pause` / `resume` / `all-users` during it | Changes who receives the update | G8 for each change |

Also needed: the approval record for the exact action and build (see Safety), the archive or IPA path, the App Store Connect app identity the user confirms (never credentials), and which upload path the project uses.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `tracking/RELEASE-STATUS.md`, `docs/release/RELEASE-PLAN-<version>.md`, `docs/release/ROLLBACK-PLAN.md`, `docs/release/IOS-CHECKLIST.md`, the decision log in `tracking/PROJECT-STATUS.md`.
3. Platforms from `.mobile-framework/config` (`platforms=`) or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`.
4. Always `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md`. For a cross-platform app also `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/build-release.md` for the detected platform (capacitor, react-native or flutter) for host preparation and versioning.
5. Mode references: `${CLAUDE_SKILL_DIR}/reference/readiness-checks.md` (readiness), `${CLAUDE_SKILL_DIR}/reference/upload-paths.md` (upload), `${CLAUDE_SKILL_DIR}/reference/app-store-connect.md` (testflight, submit, release, phased).
6. Checklist template: `${CLAUDE_PLUGIN_ROOT}/templates/release/IOS-CHECKLIST.md`.

## Workflow
1. **Identify the build.** Record commit (`git rev-parse --short HEAD`), `git status --short`, `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` from `xcodebuild -showBuildSettings` (or the host's version source per adapter), and the artifact path. All later steps refer to this exact version + build.
2. **Re-verify store rules** used in this run on their source pages (upload toolchain requirement, TestFlight limits, phased release behaviour, review guidelines that apply). Record URL, date and the fact in the "Store rules re-verified" table of `docs/release/IOS-CHECKLIST.md`. A rule that cannot be re-verified is marked Unverified and blocks G6.
3. **Mode `readiness`** (read-only, except the local archive):
   1. Run the checks in `${CLAUDE_SKILL_DIR}/reference/readiness-checks.md`: toolchain and SDK, versions, signing names and expiry dates, entitlements, privacy manifests, Release configuration, dSYMs.
   2. Prepare the host if cross-platform (per adapter) and archive with `xcodebuild archive` (or `flutter build ipa` / Xcode Product → Archive as the project does). Do not export, upload or pass `-allowProvisioningUpdates`.
   3. Record each item as PASSED / FAILED / PARTIAL / NOT RUN with command and output excerpt. Items needing App Store Connect (App Privacy, agreements, app record) are "user confirms"; record what the user reported, labelled "Reported by user".
   4. Write `docs/release/IOS-CHECKLIST.md` (from the template) and return the result to `/mobile:release`. Readiness never sets G6 itself.
4. **Mode `upload`**: check the approval record (Safety). Check G6 is recorded as passed. Choose the path in `${CLAUDE_SKILL_DIR}/reference/upload-paths.md` that the project already uses; show the exact command or UI steps, the artifact, version and build, and what is irreversible (a build number cannot be uploaded twice). Run or hand to the user. Then confirm in App Store Connect (user) that processing finished.
5. **Mode `testflight`**: follow `${CLAUDE_SKILL_DIR}/reference/app-store-connect.md` §TestFlight. Internal groups first; external groups only with test information and export compliance answered. These are App Store Connect web actions: give the user the steps and record what they report.
6. **Mode `submit`**: confirm G6 evidence, metadata and App Privacy from `/mobile:app-store-preparation`, and the chosen release option. Default to "Manually release this version" unless the user approved an automatic option under G8. The user submits in App Store Connect (or `fastlane deliver` with `submit_for_review` when the project uses it and the user approved that command).
7. **Mode `release`**: only when the version is Pending Developer Release (or the user is choosing the automatic option). Confirm monitoring and rollback plan exist (`docs/release/ROLLBACK-PLAN.md`, `/mobile:monitor` thresholds). The user clicks Release This Version; record the time.
8. **Mode `phased`**: enabling phased release is chosen before release. `pause`, `resume`, `all-users` are each a separate G8 decision, normally recommended by `/mobile:monitor` thresholds. Phased release limits automatic updates only (see reference).
9. **Record.** Update `tracking/RELEASE-STATUS.md` (stage: BUILDING, READY, SUBMITTED, IN_REVIEW, ROLLING_OUT, RELEASED, HALTED as applicable) and the "Gate and action log" of `docs/release/IOS-CHECKLIST.md`. `/mobile:deploy` writes `docs/release/RELEASE-HISTORY.md`; when called directly, append there yourself. Store the archive and dSYM location (not contents) with the release record.

## Agent delegation
- `mobile:release-manager`: drives every mode, prepares gate questions, records results.
- `mobile:ios-specialist`: archive/export failures, signing configuration diagnosis (read-only unless an approved task), entitlement and privacy-manifest checks.
- `mobile:qa-engineer`: TestFlight test round evidence and release-build smoke test.
- `mobile:security-reviewer`: pre-release review evidence when `/mobile:release` has not produced it yet.

## Artifacts
| File | Written by mode |
|---|---|
| `docs/release/IOS-CHECKLIST.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/release/IOS-CHECKLIST.md`) | `readiness`; gate and action log rows in every mode |
| `tracking/RELEASE-STATUS.md` (iOS row, stage) | all |
| `docs/release/RELEASE-HISTORY.md` entry | external-action modes, when not called by `/mobile:deploy` |
| Local `build/<App>.xcarchive` with dSYMs (not committed) | `readiness`, `upload` |

## Validation
- Readiness: every checklist row has a result word and evidence or a reason; every store rule row has URL and today's date; the archive command, exit code and archive path are recorded.
- External modes: an approval record matching gate, action, version and build exists before the action; the outcome (as seen in App Store Connect or tool output) is recorded with time.
- No secret value in any file or chat output; keys appear only by environment-variable or keychain-item name.
- `git status` shows no change to signing files, `ExportOptions.plist` or project settings unless an approved task covers it.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`.
- **Approval record.** `upload`, `testflight`, `submit`, `release` and `phased` run only with an approval for that action and that build: gate (G7/G8), action, app version, build number, artifact (path and SHA-256 for upload), target (group, release option, phased sub-action), date, recorded in the decision log. It comes from `/mobile:deploy` or is asked directly with the format in `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`. If it is missing, older than this session, or names another build or action: refuse, report `NEEDS APPROVAL (<gate>)` and end with the exact question.
- Readiness is read-only except the local archive. It never exports with `destination=upload`, never uploads, never edits signing settings, `ExportOptions.plist`, Matchfile or Appfile.
- App Store Connect API keys (`.p8`), Apple ID passwords and app-specific passwords are never read, printed, stored or typed by the agent. Refer to them by environment variable or keychain item name (for example `ASC_KEY_ID` in the CI secret store, `-p @keychain:<item>` for altool). The user signs in to App Store Connect and Xcode.
- Third-party tools (fastlane, EAS) are labelled third-party and used only when the project already uses them; their upload and submit actions are G7 and are guarded by `scripts/hooks/guard.sh`.
- Binaries cannot be recalled. Mitigation is phased-release pause, server-side flags and a hotfix build (higher build number) per `docs/release/ROLLBACK-PLAN.md`.

## Documentation updates
- `docs/release/IOS-CHECKLIST.md`, `tracking/RELEASE-STATUS.md` (every mode).
- Decision log in `tracking/PROJECT-STATUS.md` for each approval asked here.
- `docs/release/RELEASE-HISTORY.md` for external actions when not orchestrated by `/mobile:deploy`.
- `tracking/BLOCKERS.md` for failed readiness items that block G6, `tracking/CURRENT-FOCUS.md` next actions.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include mode, version and build, commit, the checklist result table (readiness) or the action taken with its approval reference and App Store Connect status (other modes), store rules re-verified with dates, and the next gate question if one is pending.
