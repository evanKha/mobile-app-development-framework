# Android release checklist — <versionName> (versionCode <n>)

_Date: YYYY-MM-DD · Commit: <sha> (working tree clean | dirty) · Package: <applicationId> · Platform: native Android | Capacitor | React Native (bare | Expo) | Flutter · Prepared by: /mobile:android-deployment readiness_

**Overall readiness:** PASSED | FAILED | PARTIAL | NOT RUN
<!-- PASSED only if every row below is PASSED or N/A with a reason. Result words: shared/evidence-and-verification.md. Never write keystore passwords, key contents or service-account JSON here; name them by variable or file location only. -->

## 1. Store rules re-verified on <YYYY-MM-DD>
<!-- Re-read each page at release time. Record the fact as it reads today. A rule that could not be re-verified is "Unverified" and blocks G6. -->
| Rule | Fact as read today | URL | Verified on | Status |
|---|---|---|---|---|
| Target API level requirement | | https://developer.android.com/google/play/requirements/target-sdk | | Verified / Unverified |
| Android App Bundle required for new apps | | https://developer.android.com/guide/app-bundle | | |
| Play App Signing | | https://developer.android.com/studio/publish/app-signing | | |
| versionCode rules | | https://developer.android.com/studio/publish/versioning | | |
| Closed-test requirement for new personal accounts | | https://support.google.com/googleplay/android-developer/answer/14151465 | | |
| Data safety form | | https://support.google.com/googleplay/android-developer/answer/10787469 | | |
| Content rating (IARC) | | https://support.google.com/googleplay/android-developer/answer/9898843 | | |
| Staged rollout, halt, resume | | https://support.google.com/googleplay/android-developer/answer/6346149 | | |
| Deobfuscation / native debug symbols | | https://support.google.com/googleplay/android-developer/answer/9848633 | | |

## 2. Build facts
| # | Item | Command / method | Value | Result | Evidence |
|---|---|---|---|---|---|
| B1 | versionName = release version | build file / host config | | | |
| B2 | versionCode higher than highest uploaded (any track), ≤ 2100000000 | build file; highest uploaded from RELEASE-HISTORY or user | | | |
| B3 | targetSdk meets current rule; compileSdk ≥ targetSdk | build file | | | |
| B4 | Host prepared from this commit (cross-platform) | per adapter | | | N/A for native |
| B5 | AAB built | `./gradlew bundleRelease` / `flutter build appbundle` | AAB path, SHA-256 | | exit code, duration |
| B6 | Release not debuggable; no debug flags | build file / config | | | |
| B7 | R8 enabled; full-mode override noted | build file, gradle.properties | | | |
| B8 | R8 mapping file present | build output path | | | |
| B9 | Native debug symbols (`ndk.debugSymbolLevel`) if native code | build file | | | |
| B10 | Minified build smoke-tested on device (model, Android version) | qa-engineer | | | |

## 3. Signing readiness (no secret values)
| # | Item | Command / method | Value | Result | Evidence |
|---|---|---|---|---|---|
| S1 | No keystore tracked in git | `git ls-files` filter | | | |
| S2 | `key.properties` / `keystore.properties` ignored | `git check-ignore -v` | | | |
| S3 | Signing values from ignored file or CI secrets | `signingConfigs` (names only) | variable names | | |
| S4 | Upload certificate fingerprint matches Play Console | `./gradlew signingReport`; user compares | | | Reported by user |
| S5 | Play App Signing enrolled | Play Console (user) | | | Reported by user |
| S6 | Service-account key for automation referenced by name only | CI config | variable / file-location name | | |

## 4. Privacy and policy
| # | Item | Owner | Result | Evidence |
|---|---|---|---|---|
| P1 | Data safety form submitted and matches app + SDKs | app-store-preparation; user submits | | Reported by user |
| P2 | Privacy policy URL | app-store-preparation | | |
| P3 | Content rating (IARC) | app-store-preparation | | |
| P4 | Account deletion policy compliance | app-store-preparation | | |
| P5 | Merged manifest reviewed (exported components, permissions, cleartext, backup) | android-deployment / security | | |

## 5. Metadata
| # | Item | Source | Result |
|---|---|---|---|
| M1 | Store listing, release notes per language | docs/release/STORE-LISTING.md | |
| M2 | Screenshots and graphics per device class | docs/release/STORE-LISTING.md | |
| M3 | Countries / regions | RELEASE-PLAN | |
| M4 | Track plan and rollout percentages | RELEASE-PLAN, ROLLBACK-PLAN | |

## 6. Testing evidence
| # | Item | Link | Result |
|---|---|---|---|
| T1 | G5 QA report for this commit | docs/quality/test-reports/… | |
| T2 | Security pre-release review | | |
| T3 | Testing-track rounds (internal / closed / open): versionCode, feedback triaged | | |
| T4 | Closed-test requirement (new personal accounts): testers opted in, start date, days completed | | N/A if not applicable (reason) |

## 7. Gate and action log
<!-- One row per gate decision or external action. Approval must name this exact versionCode, track and percentage. Earlier approvals never carry over. Never automate percentage increases. -->
| Date / time | Gate | Action | versionName (versionCode) | Track | Release status / rollout % | Approved by | Decision-log ref | Outcome |
|---|---|---|---|---|---|---|---|---|
| | G6 | Release readiness | | — | — | user, in session | | |
| | G7 | upload | | | draft | | | |
| | G7 | track release | | internal / closed / open | | | | |
| | G7 + G8 | production release | | production | | | | |
| | G8 | rollout increase | | | from % to % | | | |
| | G8 | halt / resume | | | | | | |

## 8. Open items
| ID | Item | Blocks | Owner |
|---|---|---|---|
