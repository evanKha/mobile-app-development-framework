---
name: release
description: Plans a mobile app release up to release readiness (gate G6). Sets release scope, the SemVer user-facing version and monotonic build numbers (iOS CFBundleVersion, Android versionCode, never reused), proposes the release branch and tag, writes release notes and the CHANGELOG version section, checks G4/G5 evidence, runs the G6 readiness checklist with store rules re-verified on the day, and writes a rollback plan with halt thresholds agreed with the user. Handles the hotfix path for a verified BUG-NNN. Never uploads or submits (that is /mobile:deploy). Use for "plan release 2.4.0", "bump version", "build number", "release notes", "changelog for release", "release checklist", "are we ready to ship", "rollback plan", "hotfix".
argument-hint: "plan <version> | readiness | notes | rollback | hotfix <BUG-NNN> | status"
---

# /mobile:release

## Purpose
Take a tested scope to a release candidate that is verified ready for store submission: versions and build numbers decided, documents written, store rules re-checked, rollback agreed, and gate G6 decided by the user. Everything after G6 (upload, review, rollout) belongs to `/mobile:deploy`.

## When to use
- Use: starting a release; bumping versions; writing release notes; checking readiness before submission; preparing a hotfix for a production bug.
- Do not use: uploading, submitting or rolling out (`/mobile:deploy`); fixing the bug itself (`/mobile:bugfix`); running the QA cycle (`/mobile:test`); store listing and privacy worksheets alone (`/mobile:app-store-preparation`).

## Inputs
`$ARGUMENTS`:
| Argument | Mode |
|---|---|
| `plan <version>` | Create the release plan; `<version>` optional (proposed from the scope if absent) |
| `readiness` | Run the G6 checklist for the current release and ask G6 |
| `notes` | Write release notes and the CHANGELOG version section |
| `rollback` | Write or update the rollback plan and agree thresholds |
| `hotfix <BUG-NNN>` | Hotfix path for a verified bug |
| `status` (default) | Read-only summary of the current release and its next gate |

Also needed: platforms in scope, the last uploaded build numbers if `docs/release/RELEASE-HISTORY.md` does not have them, and target dates. Ask only for what files cannot answer. Never ask for credentials.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, `${CLAUDE_PLUGIN_ROOT}/shared/documentation-duties.md`.
2. `tracking/RELEASE-STATUS.md`, `tracking/PROJECT-STATUS.md` (decision log), `tracking/BACKLOG.md`, `tracking/BLOCKERS.md`, `tracking/MILESTONES.md`, `CHANGELOG.md`, `docs/release/*`, latest report in `docs/quality/test-reports/`.
3. References: `${CLAUDE_SKILL_DIR}/reference/versioning-and-branches.md`, `${CLAUDE_SKILL_DIR}/reference/readiness-checklist.md`, `${CLAUDE_SKILL_DIR}/reference/hotfix-and-rollback.md`.
4. Platforms (`.mobile-framework/config` `platforms=` or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`), then `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/build-release.md` for each. Cross-platform apps also need `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md` and `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md`.
5. Templates: `${CLAUDE_PLUGIN_ROOT}/templates/release/RELEASE-PLAN.md`, `ROLLBACK-PLAN.md`, `RELEASE-HISTORY.md` (same folder).
6. Store rules: the official pages listed in the readiness checklist §F, fetched on the day. `${CLAUDE_PLUGIN_ROOT}/docs/research/mobile-platform-research.md` is a starting point only.

## Workflow
Resume: read `tracking/RELEASE-STATUS.md`. Its stage and gate boxes decide the next step. This skill moves the stage only through `PLANNING → BUILDING → QA → READY`; later stages belong to `/mobile:deploy`.

1. **Plan (`plan`).** Collect scope from MILESTONES and BACKLOG (DONE items since the last release tag, plus what the user names). Propose the version bump with its reason and the build numbers per the versioning reference (read the last uploaded numbers from RELEASE-HISTORY; if unknown, ask the user to read them in the consoles). Propose branch and tag per the project's convention. Write `docs/release/RELEASE-PLAN-<version>.md`; stage `PLANNING`. Apply version-file edits only after the user agrees; stage `BUILDING`.
2. **Check G4/G5 evidence.** Readiness checklist §A. G4: every scope item `DONE` with evidence; if complete but unrecorded, ask G4. G5: a test report at the release commit with critical tests PASSED and no `BLOCKED` item; if missing or stale, hand to `/mobile:test` (it asks G5; stage `QA`). Never pass G5 here.
3. **Pre-release security.** Delegate `/mobile:security release`; open Critical items block G6.
4. **Store preparation.** Run `/mobile:app-store-preparation` for listing, screenshots checklist, privacy worksheets and compliance items, unless current for this version.
5. **Platform readiness.** Run `/mobile:ios-deployment readiness` and `/mobile:android-deployment readiness` for the platforms in scope (read-only checks plus local release builds; no upload). They fill `docs/release/IOS-CHECKLIST.md` / `ANDROID-CHECKLIST.md`.
6. **Notes (`notes`).** Move CHANGELOG `Unreleased` into `[<version>] - <date>`; draft store release notes within the verified limits; show the user before writing the CHANGELOG section.
7. **Rollback (`rollback`).** Fill the release section of `docs/release/ROLLBACK-PLAN.md` per the hotfix-and-rollback reference §1–2. Ask the user for every halt threshold; never propose invented numbers. Unagreed thresholds stay "not agreed".
8. **Readiness (`readiness`).** Walk the whole checklist; re-read each store rule page today and record URL and date in the plan §6. Summarise PASSED / FAILED / NOT RUN with evidence.
9. **Gate G6.** Ask per `approval-gates.md`: what passing means (the build may be submitted via `/mobile:deploy`, each upload still needs G7), the evidence, the open exceptions. On approval: decision log, RELEASE-STATUS G6 ☑, stage `READY`. Propose creating the local tag; pushing it is a separate approval.
10. **Hotfix (`hotfix <BUG-NNN>`).** Follow the hotfix-and-rollback reference §3: verify the bug is `VERIFIED`, PATCH bump, hotfix branch from the production tag, then steps 1–9 on the reduced scope. No gate is skipped.

## Agent delegation
- `mobile:release-manager`: plan, version proposal, readiness walk, notes, rollback plan, G6 request.
- `mobile:qa-engineer` through `/mobile:test`: G5 evidence on the release commit.
- `mobile:security-reviewer` through `/mobile:security release`.
- `mobile:ios-specialist` / `mobile:android-specialist` through the deployment skills' `readiness` mode: local builds, signing presence and expiry checks.
- `mobile:technical-writer`: user-facing release notes wording on request.

## Artifacts
| Mode | Files |
|---|---|
| plan / hotfix | `docs/release/RELEASE-PLAN-<version>.md`, version files in the native projects (after agreement), `tracking/RELEASE-STATUS.md` |
| notes | `CHANGELOG.md` version section, release plan §7 |
| rollback | `docs/release/ROLLBACK-PLAN.md` |
| readiness | Release plan §5–6, `docs/release/IOS-CHECKLIST.md`, `ANDROID-CHECKLIST.md` (via deployment skills), `STORE-LISTING.md`, `PRIVACY-DECLARATIONS.md` (via app-store-preparation) |

## Validation
- Version is SemVer; build numbers exceed every number in RELEASE-HISTORY and the user-confirmed console values; app and extensions match.
- G4 and G5 have decision-log rows and evidence for this release commit; no code change after the G5 commit.
- Every readiness item has a result word and evidence; every store rule has URL and today's date.
- Every halt threshold is agreed with a date, or marked "not agreed" and listed as a G8 blocker.
- No secret, password or key content in any file; `git diff` shows only version files and documentation.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. This skill never uploads, submits, distributes, releases or changes rollout. It never creates, reads or changes signing material (presence and expiry checks only), never changes bundle IDs or application IDs, and never pushes branches or tags or creates GitHub releases without a separate explicit approval. Store rules come from official pages read today; a rule that cannot be re-read is NOT RUN, not assumed. Urgency (hotfix) never removes a gate.

## Documentation updates
- `tracking/RELEASE-STATUS.md`: version, build numbers, stage, gate boxes, store track rows (planned).
- `tracking/PROJECT-STATUS.md` decision log: version decision, G4, G6, branch/tag decisions.
- `CHANGELOG.md` version section; `docs/release/*` as listed in Artifacts.
- `tracking/BLOCKERS.md` for G6 blockers; `tracking/CURRENT-FOCUS.md` with the next action.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`: version and build numbers, stage reached, gate table (G4–G6), readiness results (PASSED / FAILED / NOT RUN counts with blockers), store rules re-verified (URL, date), rollback thresholds status, and the next step (`/mobile:deploy` after G6, or the pending question).
