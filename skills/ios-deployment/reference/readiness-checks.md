# iOS deployment: readiness checks

Verified: 2026-12-09 against the sources listed in each section.

Read-only checks for `readiness` mode. The only command here that writes anything is the local archive (into `build/`, not committed). Record every row in `docs/release/IOS-CHECKLIST.md` with PASSED / FAILED / PARTIAL / NOT RUN, the exact command and an output excerpt. Commands and their background are in `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md`; this file lists what to check and what "good" looks like.

## 1. Store rules to re-verify (every release)
Open each page, confirm the fact still holds, and record URL + date in the checklist. If a page changed, record the new fact and tell the user.

| Rule | Source |
|---|---|
| Upload toolchain: builds uploaded since 28 Apr 2026 must use Xcode 26+ with the iOS 26 SDK (check for a newer requirement) | https://developer.apple.com/news/upcoming-requirements/ |
| Privacy manifests and required-reason APIs; listed third-party SDKs need manifests and signatures | https://developer.apple.com/news/upcoming-requirements/, https://developer.apple.com/support/third-party-SDK-requirements/ |
| App Review Guidelines that apply (5.1.1(v) account deletion, 4.8 login) | https://developer.apple.com/app-store/review/guidelines/ |
| TestFlight limits and beta review (if TestFlight is planned) | https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/ |
| Phased release behaviour (if planned) | https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/ |
| Upload tools currently listed by Apple | https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds |

## 2. Build facts
| Check | Command / method | Good |
|---|---|---|
| Clean tree at the release commit | `git status --short`, `git rev-parse --short HEAD` | Empty status; commit matches the release plan |
| Xcode and SDK | `xcodebuild -version`, `xcodebuild -showsdks` | Meets the upload requirement re-verified above |
| Version and build | `xcodebuild -showBuildSettings -scheme <S> -configuration Release \| grep -E 'MARKETING_VERSION\|CURRENT_PROJECT_VERSION'` | Version equals the release plan; build number higher than the last uploaded build for this version (from `docs/release/RELEASE-HISTORY.md` or the user) |
| Extensions | Same command per extension target | Same version and build as the app |
| `manageAppVersionAndBuildNumber` in the project's ExportOptions (read only) | Read the file | `NO` when the repo controls build numbers, otherwise note that Xcode may change the build number |
| Release configuration | `-showBuildSettings` for Release | No `DEBUG` in `SWIFT_ACTIVE_COMPILATION_CONDITIONS`; `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym` |
| Cross-platform host | Per adapter: Capacitor production web build + `npx cap sync ios`; React Native pods per project; Flutter `pubspec.yaml` `version:` | Host prepared from the same commit; no dev server URL (Capacitor `server.url`) |

## 3. Local archive (the only write)
- Native / Capacitor / bare React Native: `xcodebuild archive -workspace|-project ... -scheme <S> -configuration Release -destination 'generic/platform=iOS' -archivePath build/<App>.xcarchive -resultBundlePath build/Archive.xcresult`.
- Flutter: `flutter build ipa` produces `build/ios/archive/` and an IPA in `build/ios/ipa/` using the project's signing. It does not upload.
- Expo with EAS Build: a cloud build is not a local build. Ask before running `eas build` (uses the user's Expo account, may incur cost, may prompt to create credentials). Never add `--auto-submit` in readiness: it submits the build (G7). Source: https://docs.expo.dev/submit/ios/ (verified 2026-12-09).
- Never in readiness: `-exportArchive` with `destination=upload`, `-allowProvisioningUpdates`, any altool / Transporter / `eas submit` / fastlane upload.
Record command, exit code, duration and archive path. If signing fails, record FAILED and hand the diagnosis to `mobile:ios-specialist`; do not change signing settings.

## 4. Signing readiness (names and dates only)
| Check | Command | Good |
|---|---|---|
| Distribution identity present | `security find-identity -v -p codesigning` | Expected team identity listed (record name only) |
| Profile name, team, expiry | `security cms -D -i <profile>` (read `Name`, `TeamIdentifier`, `ExpirationDate`) | Not expiring before the planned release end (phased release can last 7 days plus pauses) |
| Signed app entitlements | `codesign -d --entitlements - build/<App>.xcarchive/Products/Applications/<App>.app` | Match enabled capabilities; `aps-environment` = `production` if push is used |
| Cloud-managed signing / API key | Note env var or keychain item names used by CI | Names recorded; values never shown |

## 5. Privacy and compliance (inputs from other skills)
| Check | Owner | Good |
|---|---|---|
| `PrivacyInfo.xcprivacy` present for app, extensions, SDKs that need one | this skill (file presence), `/mobile:security` (content) | Present; required-reason APIs declared |
| App Privacy details in App Store Connect match collection | `/mobile:app-store-preparation` worksheet; user confirms in App Store Connect | Worksheet complete; user confirmed |
| Purpose strings for each permission requested | this skill reads Info.plist | Every used permission has a purpose string |
| Account deletion (5.1.1(v)), login options (4.8) | `/mobile:app-store-preparation` | Checked or N/A with reason |
| Export compliance answer | `/mobile:app-store-preparation` | Answer prepared |
| No ATS blanket exception, no test endpoints in Release | this skill reads Info.plist / config | None found |

## 6. Testing evidence
| Check | Source | Good |
|---|---|---|
| G5 QA passed for this commit | `docs/quality/test-reports/`, decision log | Report for this commit, G5 recorded |
| Release build smoke-tested on a real device | qa-engineer report | PASSED, device and iOS version named |
| Previous TestFlight round (if any) | TestFlight feedback reported by user | Open issues triaged |

## 7. dSYMs
- `dwarfdump --uuid` on the app binary and on `build/<App>.xcarchive/dSYMs/<App>.app.dSYM`; UUIDs must match (https://developer.apple.com/documentation/xcode/building-your-app-to-include-debugging-information, verified 2026-12-09 in the ios-native adapter).
- Record where the archive will be kept. Third-party crash-reporter dSYM uploads happen only in the approved release flow.

## Sources
- https://developer.apple.com/news/upcoming-requirements/
- https://developer.apple.com/support/third-party-SDK-requirements/
- https://developer.apple.com/app-store/review/guidelines/
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/
- https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/
- https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds
- https://developer.apple.com/documentation/xcode/building-your-app-to-include-debugging-information
- https://docs.expo.dev/submit/ios/
