# Versioning, release branches, tags and release notes

Used by `/mobile:release plan` and `hotfix`. Platform-specific commands for reading and setting versions are in the adapters; do not copy them here:
- iOS host: `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md` §2 (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`, `agvtool`, `manageAppVersionAndBuildNumber`).
- Android host: `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md` §1 (`versionName`, `versionCode`).
- Cross-platform: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/build-release.md` says where each framework keeps the values (for example Flutter `pubspec.yaml` `version: x.y.z+n`).

## 1. User-facing version (SemVer)
One version string for the release, used on both platforms unless the project documents otherwise (`CFBundleShortVersionString` / `MARKETING_VERSION` on iOS, `versionName` on Android). Format `MAJOR.MINOR.PATCH` (https://semver.org/).

| Change in this release | Bump | Example |
|---|---|---|
| Only fixes (including a hotfix) | PATCH | 2.4.0 → 2.4.1 |
| New user-visible features, backward compatible | MINOR | 2.4.1 → 2.5.0 |
| Breaking change for users: minimum OS raised, removed feature, incompatible data or backend contract, forced re-login | MAJOR | 2.5.0 → 3.0.0 |

Rules:
- Propose the bump with the reason from the scope table. The user decides; record it in the release plan.
- A user-facing version that already reached a store is never reused for different content.
- Pre-release identifiers (`-beta.1`) are not used in store version fields; use build numbers and testing tracks instead. (Framework convention.)

## 2. Build numbers (monotonic, never reused)
| Platform | Field | Rule | Source |
|---|---|---|---|
| iOS | `CFBundleVersion` (`CURRENT_PROJECT_VERSION`) | Must increase for each upload of the same version. Framework convention: a single integer that increases across all versions, never reused | ios-native adapter §2 |
| Android | `versionCode` | Positive integer, strictly increasing across every upload, maximum 2100000000, never reusable; all tracks and flavors sharing an `applicationId` use one sequence | https://developer.android.com/studio/publish/versioning (verified 2026-12-09) |

Procedure:
1. Read the current values from the project files (adapter commands, read-only).
2. Read the highest build number already **uploaded** from `docs/release/RELEASE-HISTORY.md` → "Build numbers used". A failed or rejected upload still consumed its number.
3. If the history is missing or may be incomplete (brownfield, uploads from CI or other machines), ask the user to read the latest build number in App Store Connect and Play Console. Do not guess and do not call store APIs for it.
4. Propose `max(uploaded, in repo) + 1` (or the project's documented scheme, for example CI build numbers). Extensions and app share the same iOS build number.
5. Apply the change only after the user agrees. Editing version files is a normal code change; it does not touch signing or identifiers. If the iOS export option `manageAppVersionAndBuildNumber` is YES, Xcode may change the number at upload: flag it (adapter §2).
6. Record the chosen numbers in the release plan and `tracking/RELEASE-STATUS.md`. `/mobile:deploy` adds them to RELEASE-HISTORY when the upload happens.

## 3. Release branch and tag (proposal only)
Use the project's documented convention if it has one (check `CONTRIBUTING.md`, CI config, existing branch and tag names via `git branch -a` and `git tag --list`). Otherwise propose:

| Item | Proposal | When |
|---|---|---|
| Release branch | `release/<version>` from the release commit | When the scope is frozen and more fixes may land during QA |
| Hotfix branch | `hotfix/<version>` from the tag of the version in production | Hotfix path |
| Tag | Annotated tag `v<version>` on the commit that produced the submitted builds | After G6, before or at upload |

- Creating a local branch or tag needs the user's agreement in chat (it changes repository state).
- Pushing a branch or tag, or creating a GitHub release, is safety rule 5: separate explicit approval, one action at a time. Never force-push or move an existing tag; if a tag is wrong, propose a new one.
- Fixes made on a release or hotfix branch must be merged back to the main line; list that as an open item until done.

## 4. Release notes and CHANGELOG
- Source: `CHANGELOG.md` → `## [Unreleased]` (Keep a Changelog, https://keepachangelog.com/en/1.1.0/). Move its entries into `## [<version>] - YYYY-MM-DD` and leave an empty `Unreleased` section.
- Cross-check every scope item (FEAT/BUG) against the changelog; missing entries are added from the spec, not invented.
- Store text is shorter and user-oriented: what changed for the user, no internal IDs, no promises about future features. Limits: Apple "What's New" up to 4000 characters and not available for the first version; Google Play release notes up to 500 Unicode characters per language (verified 2026-12-09: https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information, https://support.google.com/googleplay/android-developer/answer/9859348). Count before proposing.
- One block per locale the app supports. Translations are drafted only if the user asks; mark them "machine-drafted, needs review".
