# iOS release checklist — <version> (build <build number>)

_Date: YYYY-MM-DD · Commit: <sha> (working tree clean | dirty) · App: <bundle identifier> · Platform: native iOS | Capacitor | React Native (bare | Expo) | Flutter · Prepared by: /mobile:ios-deployment readiness_

**Overall readiness:** PASSED | FAILED | PARTIAL | NOT RUN
<!-- PASSED only if every row below is PASSED or N/A with a reason. Result words: shared/evidence-and-verification.md. Never write secret values in this file; name secrets by variable or keychain item only. -->

## 1. Store rules re-verified on <YYYY-MM-DD>
<!-- Re-read each page at release time. Record the fact as it reads today. A rule that could not be re-verified is "Unverified" and blocks G6. -->
| Rule | Fact as read today | URL | Verified on | Status |
|---|---|---|---|---|
| Upload toolchain requirement (Xcode / SDK) | | https://developer.apple.com/news/upcoming-requirements/ | | Verified / Unverified |
| Privacy manifests, required-reason APIs, third-party SDK requirements | | https://developer.apple.com/support/third-party-SDK-requirements/ | | |
| App Review Guidelines in scope (5.1.1(v), 4.8, others) | | https://developer.apple.com/app-store/review/guidelines/ | | |
| Upload tools supported | | https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds | | |
| TestFlight limits and beta review | | https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/ | | |
| Phased release behaviour | | https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/ | | |

## 2. Build facts
| # | Item | Command / method | Value | Result | Evidence |
|---|---|---|---|---|---|
| B1 | Xcode version / iOS SDK | `xcodebuild -version`, `xcodebuild -showsdks` | | | |
| B2 | `MARKETING_VERSION` = release version | `xcodebuild -showBuildSettings …` | | | |
| B3 | `CURRENT_PROJECT_VERSION` higher than last upload of this version | same; last upload from RELEASE-HISTORY | | | |
| B4 | Extensions share version and build | per target | | | |
| B5 | Release configuration (no DEBUG flags, dSYM format) | `-showBuildSettings -configuration Release` | | | |
| B6 | Host prepared from this commit (cross-platform) | per adapter | | | N/A for native |
| B7 | Local archive | `xcodebuild archive …` / `flutter build ipa` | archive path | | exit code, duration |
| B8 | dSYM UUIDs match binary | `dwarfdump --uuid` | | | |
| B9 | Archive storage location | — | | | |

## 3. Signing readiness (names and dates only)
| # | Item | Command / method | Value | Result | Evidence |
|---|---|---|---|---|---|
| S1 | Signing style and team | build settings | Automatic / Manual, team ID | | |
| S2 | Distribution identity present | `security find-identity -v -p codesigning` | identity name | | |
| S3 | Profile name and expiry | `security cms -D -i <profile>` | name, ExpirationDate | | |
| S4 | Entitlements match capabilities; `aps-environment` | `codesign -d --entitlements - <App>.app` | | | |
| S5 | CI / API key references | CI config | variable or keychain item names | | |
| S6 | ExportOptions.plist reviewed (`method`, `destination`, `manageAppVersionAndBuildNumber`) | read file | | | |

## 4. Privacy and compliance
| # | Item | Owner | Result | Evidence |
|---|---|---|---|---|
| P1 | `PrivacyInfo.xcprivacy` for app, extensions, SDKs | ios-deployment / security | | |
| P2 | App Privacy details in App Store Connect match collection | app-store-preparation; user confirms | | Reported by user |
| P3 | Purpose strings for every permission | ios-deployment | | |
| P4 | Account deletion (5.1.1(v)) / login options (4.8) | app-store-preparation | | |
| P5 | Export compliance answer | app-store-preparation | | |
| P6 | No ATS blanket exception, no test endpoints | ios-deployment | | |

## 5. Metadata
| # | Item | Source | Result |
|---|---|---|---|
| M1 | Store listing, keywords, what's new | docs/release/STORE-LISTING.md | |
| M2 | Screenshots per required device class | docs/release/STORE-LISTING.md | |
| M3 | Age rating | app-store-preparation | |
| M4 | Review notes and demo account instructions (no credentials in repo) | app-store-preparation | |
| M5 | Release option chosen (manual / automatic / dated) and phased release decision | RELEASE-PLAN | |

## 6. Testing evidence
| # | Item | Link | Result |
|---|---|---|---|
| T1 | G5 QA report for this commit | docs/quality/test-reports/… | |
| T2 | Release build smoke test on real device (model, iOS version) | | |
| T3 | Security pre-release review | | |
| T4 | TestFlight round(s): groups, build, feedback triaged | | |

## 7. Gate and action log
<!-- One row per gate decision or external action. Approval must name this exact build. Earlier approvals never carry over. -->
| Date / time | Gate | Action | Version (build) | Target (group / release option / phased sub-action) | Approved by | Decision-log ref | Outcome |
|---|---|---|---|---|---|---|---|
| | G6 | Release readiness | | — | user, in session | | |
| | G7 | upload | | | | | |
| | G7 | testflight | | | | | |
| | G7 | submit | | | | | |
| | G8 | release | | | | | |
| | G8 | phased pause / resume / all-users | | | | | |

## 8. Open items
| ID | Item | Blocks | Owner |
|---|---|---|---|
