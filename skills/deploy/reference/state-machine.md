# Deploy state machine

`/mobile:deploy` moves a release through the RELEASE-STATUS stages after G6. Each platform has its own state (row in the "Store tracks" table of `tracking/RELEASE-STATUS.md`); the **Stage** line shows `HALTED` if any platform is halted, otherwise the least advanced platform state.

## 1. States
| Stage | Meaning | Entered by |
|---|---|---|
| READY | G6 passed for this version; nothing uploaded yet | `/mobile:release` |
| SUBMITTED | Build uploaded to the store (App Store Connect build, Play draft or testing-track release) | `upload`, `beta` |
| IN_REVIEW | Version submitted for store review (Apple App Review; Play review of a production release) | `submit` |
| ROLLING_OUT | Released to a share of users (iOS phased release in progress, Play staged rollout < 100%) | `release`, `rollout`, `resume` |
| RELEASED | Available to all users of the target track | `release` without phasing, `rollout 100`, phased release completed |
| HALTED | Phased release paused (iOS) or staged rollout halted (Android) | `pause`, `halt` |

## 2. Transitions (one approval per transition per build)
| From | Action | To | Gate | Delegated to |
|---|---|---|---|---|
| READY | `upload <platform>` | SUBMITTED | G7 | `/mobile:ios-deployment upload`, `/mobile:android-deployment upload` |
| SUBMITTED | `beta <platform> <group/track>` | SUBMITTED | G7 | `/mobile:ios-deployment testflight`, `/mobile:android-deployment track internal / closed / open` |
| SUBMITTED | `submit <platform>` | IN_REVIEW | G7 (+ G8 when the release follows review automatically, see §3) | `/mobile:ios-deployment submit`, `/mobile:android-deployment track production` |
| IN_REVIEW | review result recorded (`status`) | IN_REVIEW (approved, waiting for release) or back to SUBMITTED / READY on rejection | none (record only) | user reads the console |
| IN_REVIEW (approved) | `release <platform>` | ROLLING_OUT or RELEASED | G8 | `/mobile:ios-deployment release` (+ `phased` if chosen), `/mobile:android-deployment rollout <first %>` |
| ROLLING_OUT | `rollout android <percent>` | ROLLING_OUT, or RELEASED at 100 | G8 each increase | `/mobile:android-deployment rollout` |
| ROLLING_OUT | `rollout ios all-users` | RELEASED | G8 | `/mobile:ios-deployment phased all-users` |
| ROLLING_OUT | `pause ios` / `halt android` | HALTED | G8 | `/mobile:ios-deployment phased pause`, `/mobile:android-deployment halt` |
| HALTED | `resume <platform>` | ROLLING_OUT | G8 | `/mobile:ios-deployment phased resume`, `/mobile:android-deployment halt resume` |
| ROLLING_OUT / RELEASED | `checkin` | unchanged | none (read-only) | `/mobile:monitor release <version>` |

Rules:
- An action not in this table for the current state is refused with the reason (for example `rollout` from READY).
- Rejection: if only metadata or review notes must change, the build stays SUBMITTED and `submit` is asked again (new G7). If a new build is needed, the platform goes back to READY **only after** `/mobile:release` has prepared a new build number and re-run the affected readiness items; the old build number is never reused.
- A halted Android rollout or paused iOS phased release is not undone by a new build. The fix path is a hotfix release (`/mobile:release hotfix <BUG-NNN>`), whose new version starts again at READY.
- iOS phased release follows Apple's fixed schedule (1% → 2% → 5% → 10% → 20% → 50% → 100% over 7 days, automatic-update users only, pausable for up to 30 days in total; https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/, verified 2026-12-09 in the research notes). There are no per-step iOS increases to approve; the G8 decisions are: release with phasing, pause, resume, release to all users.
- Play staged rollout percentages never increase automatically (https://support.google.com/googleplay/android-developer/answer/6346149). Each increase is a separate G8 decision. A rollout percentage is not available for an app's first release (https://support.google.com/googleplay/android-developer/answer/9859348, verified 2026-12-09).

## 3. When review and release collapse into one step
Ask about these settings **before** the `submit` approval, and state the consequence in the G7 question:

| Store | Setting | Effect | Verified source (2026-12-09) |
|---|---|---|---|
| Apple | Version release option: Manual / Automatic / Automatic, no earlier than <date> | Manual: after approval the version waits in Pending Developer Release until released. Automatic: goes live as soon as App Review approves | https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information |
| Google Play | Managed publishing on / off | On: approved changes wait in "Changes ready to publish" until published. Off: changes publish automatically once reviewed and approved. Some changes are not held back by managed publishing, including increasing a staged rollout to 100%, release notes updates, price changes and unpublishing. Internal test tracks are not covered | https://support.google.com/googleplay/android-developer/answer/9859654 |

Framework recommendation: Apple **Manual** release and Play **managed publishing on**, so G8 stays a separate decision. If the user keeps an automatic option, the `submit` approval is also the G8 decision: the request must say so, and G8 preconditions (monitoring source and rollback plan with agreed thresholds) must be met before asking.

## 4. OTA updates
OTA actions (`ota publish | rollout | rollback`) run beside the store stages and never change them. They are allowed only while the target binary is ROLLING_OUT or RELEASED on its platform, and are refused while that platform is HALTED unless the OTA action is the rollback or the fix the halt is waiting for (the G8 question must say which). Details: `ota.md` in this folder.

## 5. Unverified (do not rely on without checking the console or official page that day)
- Review durations on either store; Apple expedited review availability.
- Whether Play reviews releases on closed and open testing tracks, and how long they take.
- Exact Play Console wording of statuses.
