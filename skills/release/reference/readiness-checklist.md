# Release readiness (gate G6) checklist

Used by `/mobile:release readiness`. Every item gets PASSED / FAILED / NOT RUN with evidence (command and exit code, file path, or URL with the date read). G6 passes only when every item is PASSED or the user explicitly accepts a listed exception, which is recorded in the decision log. A NOT RUN item is a blocker unless the user accepts it.

## A. Gate prerequisites
| # | Check | How | Fails when |
|---|---|---|---|
| A1 | G4 recorded for this release scope | `tracking/PROJECT-STATUS.md` decision log; every scope row in `tracking/BACKLOG.md` / `tasks.md` is `DONE` with completion evidence | Any scope item not DONE, or DONE without evidence |
| A2 | G5 recorded for this release candidate | Decision log row; test report in `docs/quality/test-reports/` names the release commit and build | Report is for another commit, critical tests not PASSED, or a `BLOCKED` item is open in scope |
| A3 | Release commit fixed | `git rev-parse HEAD` equals the commit in the test report; `git status --short` empty | Code changed after G5 (re-run `/mobile:test` on the new commit) |

## B. Versions and builds
| # | Check | How |
|---|---|---|
| B1 | User-facing version equal on all platforms and in the plan | Adapter read commands (read-only) |
| B2 | Build numbers higher than any uploaded build | RELEASE-HISTORY + user confirmation from the consoles |
| B3 | iOS app and extensions share version and build number | ios-native adapter §2 |
| B4 | Release builds produced from the release commit | `/mobile:ios-deployment readiness`, `/mobile:android-deployment readiness`: local archive / AAB build, command and exit code recorded, artifact path and SHA-256 (`shasum -a 256`) recorded for `/mobile:deploy` |
| B5 | Symbol files kept (dSYMs, R8 mapping) and their location recorded | Deployment skills' readiness output |

## C. Signing readiness (checks only, never secret content)
| # | Check | How |
|---|---|---|
| C1 | iOS distribution identity and profile present, team correct, expiry after the planned release date | Read-only checks in ios-native adapter §4; names and dates only |
| C2 | Android upload key configured from a git-ignored file or CI secret; keystore and properties not tracked | android-native adapter §3; `git ls-files` for `*.jks`, `*.keystore`, `key.properties` must be empty |
| C3 | Play App Signing state known (enrolled, or app predates Aug 2021) | User confirms from Play Console |

## D. Platform checklists
| # | Check | Where |
|---|---|---|
| D1 | iOS checklist complete | `docs/release/IOS-CHECKLIST.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/release/IOS-CHECKLIST.md`), filled by `/mobile:ios-deployment readiness` |
| D2 | Android checklist complete | `docs/release/ANDROID-CHECKLIST.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/release/ANDROID-CHECKLIST.md`), filled by `/mobile:android-deployment readiness` |

## E. Store presence and compliance
| # | Check | Where |
|---|---|---|
| E1 | Store listing text within limits, screenshots per required device class | `docs/release/STORE-LISTING.md` from `/mobile:app-store-preparation` |
| E2 | Privacy declarations match the data inventory (App Privacy, privacy manifest, Data safety) | `docs/release/PRIVACY-DECLARATIONS.md` |
| E3 | Account deletion (Apple 5.1.1(v), Google account deletion policy), login options (Apple 4.8) | PRIVACY-DECLARATIONS §6 |
| E4 | Review access: demo account exists, credentials held outside the repo, backend reachable | STORE-LISTING §3 |
| E5 | Age / content rating questionnaires prepared | STORE-LISTING §4 |
| E6 | Export compliance answer decided by the user | STORE-LISTING §5 |
| E7 | Pre-release security review, no open Critical item | `/mobile:security release` → `docs/audit/SECURITY.md` |

## F. Store rules re-verified today
Re-read each page on the day of the check. Record URL, date and what it says in the release plan §6. A rule that cannot be re-read is NOT RUN (blocks G6 unless the user accepts the risk).

| Rule | URL |
|---|---|
| iOS upload toolchain (Xcode / SDK) requirement | https://developer.apple.com/news/upcoming-requirements/ |
| App Review Guidelines items relied on (2.1, 4.8, 5.1.1(v)) | https://developer.apple.com/app-store/review/guidelines/ |
| App Privacy details | https://developer.apple.com/app-store/app-privacy-details/ |
| Third-party SDK privacy manifests and signatures | https://developer.apple.com/support/third-party-SDK-requirements/ |
| Play target API level | https://developer.android.com/google/play/requirements/target-sdk |
| Play Data safety | https://support.google.com/googleplay/android-developer/answer/10787469 |
| Play account deletion | https://support.google.com/googleplay/android-developer/answer/13327111 |
| Play testing requirement for new personal accounts (first production release only) | https://support.google.com/googleplay/android-developer/answer/14151465 |

## G. Release documents
| # | Check |
|---|---|
| G1 | `CHANGELOG.md` has the `[<version>]` section; store release notes within limits |
| G2 | `docs/release/ROLLBACK-PLAN.md` has a section for this release with thresholds **agreed with the user** (date recorded). "Not agreed" blocks G6 (and G8) |
| G3 | Monitoring access confirmed: the user can see crash and vitals data for this app (source names recorded) |
| G4 | Rollout plan written (release plan §8) |
| G5 | Branch / tag proposal agreed or declined |
