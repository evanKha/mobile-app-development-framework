# Release plan — <version>

_Target path: `docs/release/RELEASE-PLAN-<version>.md` · Created: YYYY-MM-DD · Owner: release-manager · Type: regular | hotfix (BUG-NNN)_

<!-- Filled by /mobile:release. Keep sections that do not apply, with "N/A — <reason>". Facts about store rules carry URL + "verified YYYY-MM-DD". -->

## 1. Summary
- **Version (user-facing, SemVer):** x.y.z <!-- MAJOR: breaking change for users or a minimum OS raise; MINOR: new features; PATCH: fixes only -->
- **Previous released version:** x.y.z (from `docs/release/RELEASE-HISTORY.md`)
- **Platforms:** iOS | Android | both
- **Target dates:** code freeze YYYY-MM-DD · submission YYYY-MM-DD · release YYYY-MM-DD <!-- proposals; store review time is not guaranteed -->
- **Stage:** PLANNING <!-- mirrors tracking/RELEASE-STATUS.md -->

## 2. Build numbers
| Platform | Field | Last uploaded (source) | This release | Rule |
|---|---|---|---|---|
| iOS | `CFBundleVersion` / `CURRENT_PROJECT_VERSION` | <n> (RELEASE-HISTORY / App Store Connect, read by user) | <n+1> | Higher than any earlier upload of this version; never reused |
| Android | `versionCode` | <n> (RELEASE-HISTORY / Play Console, read by user) | <n+1> | Strictly increasing, max 2100000000, never reused |
| Android | `versionName` | | x.y.z | Same as the user-facing version |
| iOS | `CFBundleShortVersionString` / `MARKETING_VERSION` | | x.y.z | Same as the user-facing version |

<!-- If the last uploaded build number is unknown, write "unknown — asked user" and block until answered. Never guess. -->

## 3. Scope
| ID | Title | Type (feature / fix / chore) | Status | Evidence |
|---|---|---|---|---|
| FEAT-NNN | | feature | DONE | test report link |
| BUG-NNN | | fix | DONE | regression test link |

Out of scope (deferred to a later release):
-

## 4. Source control (proposal)
- **Release commit:** <sha> on `<branch>`
- **Release branch:** `release/x.y.z` <!-- or the project's documented convention; created only after the user agrees -->
- **Tag:** `vx.y.z` <!-- annotated, on the commit that produced the submitted builds; local only until a push is approved -->
- **Push:** not pushed | pushed YYYY-MM-DD with approval (decision log row)

## 5. Gates
| Gate | Required evidence | Status | Decision log date |
|---|---|---|---|
| G4 Implementation complete | Every scope item DONE with evidence | ☐ | |
| G5 QA | Release test report at the release commit, critical tests PASSED, no BLOCKED items | ☐ | |
| G6 Release readiness | Readiness checklist below complete | ☐ | |
| G7 Store submission | One approval per upload / submission per build (recorded by /mobile:deploy) | ☐ | |
| G8 Production rollout | One approval per release / rollout step (recorded by /mobile:deploy) | ☐ | |

## 6. Readiness checklist (G6)
<!-- Each row: PASSED / FAILED / NOT RUN with evidence. Store rules are re-read on the official page on the day of the check. -->
| # | Item | Result | Evidence (command, file, URL + date) |
|---|---|---|---|
| 1 | Versions and build numbers set and consistent (app, extensions, both platforms) | | |
| 2 | Release builds produced from the release commit, clean tree | | |
| 3 | iOS checklist complete (`docs/release/IOS-CHECKLIST.md`) | | |
| 4 | Android checklist complete (`docs/release/ANDROID-CHECKLIST.md`) | | |
| 5 | Store listing ready (`docs/release/STORE-LISTING.md`) | | |
| 6 | Privacy declarations consistent with code and SDKs (`docs/release/PRIVACY-DECLARATIONS.md`) | | |
| 7 | Pre-release security review (`/mobile:security release`), no open Critical items | | |
| 8 | Release notes and `CHANGELOG.md` version section written | | |
| 9 | Rollback plan with user-agreed halt thresholds (`docs/release/ROLLBACK-PLAN.md`) | | |
| 10 | Monitoring access confirmed for crash and vitals data | | |
| 11 | Store rules re-verified today (table below) | | |

### Store rules re-verified for this release
| Rule | Source URL | Verified on | Result |
|---|---|---|---|
| iOS upload toolchain requirement | https://developer.apple.com/news/upcoming-requirements/ | | |
| App Review Guidelines items used (5.1.1(v), 4.8, 2.1) | https://developer.apple.com/app-store/review/guidelines/ | | |
| Play target API level | https://developer.android.com/google/play/requirements/target-sdk | | |
| Play account deletion requirement | https://support.google.com/googleplay/android-developer/answer/13327111 | | |

## 7. Release notes
### User-facing ("What's New" / Play release notes)
<!-- Apple "What's New": up to 4000 characters, not shown for a first version. Play release notes: up to 500 Unicode characters per language. Re-check limits in STORE-LISTING.md. -->
- en-US:

### Internal notes
-

## 8. Rollout plan (input for /mobile:deploy)
| Platform | Channel | Steps | Owner of each step |
|---|---|---|---|
| iOS | TestFlight internal → external (optional) → App Store, phased release yes / no | | user approves each step (G7/G8) |
| Android | internal → closed / open (optional) → production, staged % steps | | user approves each step (G7/G8) |

Rollback and halt thresholds: see `docs/release/ROLLBACK-PLAN.md`.

## 9. Risks and open items
| Risk / item | Impact | Mitigation | Owner |
|---|---|---|---|
