# Native iOS: build and release

Verified: 2026-12-09 against the sources listed in each section.

Build artifacts, versioning, signing approach and release facts for native iOS apps **and the iOS host of Capacitor, React Native and Flutter apps**. Upload, TestFlight distribution and App Store submission are not done from this file: they belong to `/mobile:release` (readiness, gate G6) and `/mobile:deploy` (upload and submission, gates G7/G8), which use the Phase 4 `ios-deployment` and `app-store-preparation` skills.

## 1. Requirements to check before any release build

| Requirement | Source | Status |
|---|---|---|
| Uploads since 28 Apr 2026 must be built with Xcode 26+ and the iOS 26 SDK. No Xcode 27 deadline announced as of 2026-12-09 | https://developer.apple.com/news/upcoming-requirements/ | Verified 2026-12-09 |
| Required-reason APIs declared in privacy manifests (app and third-party SDKs); listed SDKs need manifests and signatures | https://developer.apple.com/news/upcoming-requirements/, https://developer.apple.com/support/third-party-SDK-requirements/ | Verified 2026-12-09 |
| App Privacy details in App Store Connect match actual collection, including SDKs | https://developer.apple.com/app-store/app-privacy-details/ | Verified 2026-12-09 |
| In-app account deletion if accounts can be created (5.1.1(v)); privacy-preserving login option when third-party login is primary (4.8) | https://developer.apple.com/app-store/review/guidelines/ | Verified 2026-12-09 |

Re-verify these on the source pages before each real release and record the date in `docs/release/IOS-CHECKLIST.md` (policies change several times a year).

Check the toolchain: `xcodebuild -version` and `xcodebuild -showsdks` (the iOS SDK version must meet the upload requirement).

## 2. Versioning

| Field | Build setting | Info.plist key | Rule |
|---|---|---|---|
| Version (user-facing) | `MARKETING_VERSION` | `CFBundleShortVersionString` = `$(MARKETING_VERSION)` | SemVer-style `major.minor.patch` agreed with release-manager |
| Build number | `CURRENT_PROJECT_VERSION` | `CFBundleVersion` = `$(CURRENT_PROJECT_VERSION)` | Must increase for each upload of the same version; integer is simplest |

- Read current values: `xcodebuild -showBuildSettings -scheme <S> -configuration Release | grep -E 'MARKETING_VERSION|CURRENT_PROJECT_VERSION'`, or `agvtool what-marketing-version` / `agvtool what-version`.
- Extensions must carry the **same** version and build number as the app; set them per target or through a shared xcconfig.
- `agvtool` (Apple QA1827, https://developer.apple.com/library/archive/qa/qa1827/_index.html, verified 2026-12-09) needs `VERSIONING_SYSTEM = apple-generic` ("Apple Generic") and `CURRENT_PROJECT_VERSION` set. `agvtool next-version -all` increments the build number; `agvtool new-version -all <n>` sets it; `agvtool new-marketing-version <x.y.z>` updates `CFBundleShortVersionString` in Info.plist files. All three **modify project files**. When Info.plist uses `$(MARKETING_VERSION)`, `new-marketing-version` may overwrite the variable reference with a literal: prefer editing `MARKETING_VERSION` in build settings or xcconfig, then confirm with `-showBuildSettings`.
- CI can pass the build number on the command line: `xcodebuild archive ... CURRENT_PROJECT_VERSION=<n>` (does not modify files).
- Export option `manageAppVersionAndBuildNumber` defaults to YES for App Store Connect uploads, meaning Xcode may change the build number during upload (`xcodebuild -help`, Xcode 27.1). Set it to NO when the project controls build numbers, so the uploaded build matches the repo.
- Cross-platform hosts: Capacitor and Flutter keep iOS versions in the Xcode project (Flutter derives them from `pubspec.yaml` `version:` through `FLUTTER_BUILD_NAME`/`FLUTTER_BUILD_NUMBER`); React Native keeps them in the Xcode project. Check the platform adapter.

## 3. Configurations, schemes and xcconfig

- `xcodebuild -list` shows configurations (`Debug`, `Release`, custom such as `Staging`) and schemes. Release builds use the configuration selected by the scheme's Archive action.
- Shared schemes must be committed (`*.xcodeproj/xcshareddata/xcschemes/*.xcscheme`) or CI cannot see them. User schemes (`xcuserdata/`) are not shared.
- Environment differences (API base URL, bundle ID suffix, app icon) belong in per-configuration build settings or `*.xcconfig` files, surfaced to code through Info.plist entries. Never put secret values in xcconfig files that are committed.
- `xcodebuild -xcconfig <file>` applies an override file for one invocation.
- Check Release vs Debug differences before a release: `SWIFT_ACTIVE_COMPILATION_CONDITIONS` (no `DEBUG`), `SWIFT_OPTIMIZATION_LEVEL`, ATS exceptions, `aps-environment`, logging level, test switches.

## 4. Signing approach

Signing material is never created, exported, modified or committed by an agent without explicit approval for that action (safety rule 2). Bundle identifiers, team and release signing settings are not changed without approval (safety rule 3).

| Topic | Guidance |
|---|---|
| Automatic signing (`CODE_SIGN_STYLE = Automatic`) | Xcode manages profiles for the team in `DEVELOPMENT_TEAM`. Fine for development and for small teams archiving from Xcode |
| Manual signing (`CODE_SIGN_STYLE = Manual`) | `PROVISIONING_PROFILE_SPECIFIER` and `CODE_SIGN_IDENTITY` per configuration; common on CI |
| Cloud-managed / API-key signing | `xcodebuild -allowProvisioningUpdates` with `-authenticationKeyPath/-authenticationKeyID/-authenticationKeyIssuerID` lets Xcode create and update certificates and profiles. **Requires approval** for each use; the `.p8` key is a secret referenced by CI secret name only |
| fastlane match | Stores encrypted certificates/profiles in a repo or bucket. Running `match` (any mode) is **guarded** (safety rule 2); `MATCH_PASSWORD` is referred to by name only |
| What is never committed | `.p12`, `.cer` private keys, `.mobileprovision`, `.p8` keys, `ExportOptions.plist` containing team-specific profile maps unless the team chose to version it, keychain passwords |

Read-only checks an agent can do: `security find-identity -v -p codesigning` (lists valid signing identity names and hashes; never export or import), `security cms -D -i <profile>` to read a profile's name, team, entitlements and `ExpirationDate`, `codesign -dv --verbose=4 <App>.app` on a built app. Report names and dates only.

## 5. Archive and export

1. **Prepare the host** (cross-platform only): Capacitor `npx cap sync ios` (for v9 SPM, after `npm install`); React Native install pods as the project documents (commonly `bundle exec pod install` in `ios/`); Flutter `flutter build ios --release --no-codesign` or `flutter build ipa` per the Flutter adapter. These may modify generated files; they do not change dependency versions when lockfiles are respected.
2. **Resolve packages without changing pins**: `xcodebuild -resolvePackageDependencies -scheme <S> -onlyUsePackageVersionsFromResolvedFile`.
3. **Archive** (uses existing signing):
   ```bash
   xcodebuild archive \
     -workspace <W>.xcworkspace -scheme <S> -configuration Release \
     -destination 'generic/platform=iOS' \
     -archivePath build/<App>.xcarchive \
     -resultBundlePath build/Archive.xcresult
   ```
   Use `-project` instead of `-workspace` when there is no workspace. Output: `build/<App>.xcarchive` with `Products/Applications/<App>.app`, `dSYMs/`, `Info.plist`.
4. **Export** (gated):
   ```bash
   xcodebuild -exportArchive -archivePath build/<App>.xcarchive \
     -exportPath build/export -exportOptionsPlist <path>/ExportOptions.plist
   ```
   Output: `.ipa`, `DistributionSummary.plist`, `ExportOptions.plist`, `Packaging.log` (file set may vary by Xcode version).

**ExportOptions.plist** keys (from `xcodebuild -help`, Xcode 27.1, checked 2026-12-09):

| Key | Values / meaning |
|---|---|
| `method` | `app-store-connect`, `release-testing`, `enterprise`, `debugging`, `developer-id`, `mac-application`, `validation`. Deprecated aliases: `app-store`, `ad-hoc`, `development` |
| `destination` | `export` (default) or `upload`. **`upload` sends the build to Apple: gate G7** |
| `signingStyle` | `manual` or `automatic`. Automatic during export can create profiles and cloud signing certificates (approval) |
| `teamID`, `provisioningProfiles`, `signingCertificate` | Team and per-bundle-ID profile mapping for manual signing |
| `uploadSymbols` | Include symbols for App Store exports (default YES) |
| `stripSwiftSymbols` | Default YES |
| `manageAppVersionAndBuildNumber` | Default YES (see Versioning) |
| `testFlightInternalTestingOnly` | Build cannot go to external TestFlight or the App Store; recommended for PR and development builds |
| `thinning` | e.g. `<thin-for-all-variants>` for an app size report ([performance.md](performance.md)) |

Writing or editing `ExportOptions.plist` triggers the plugin guard (safety rule 2). Show the intended content (with placeholders for team and profile names) and get approval first.

## 6. dSYMs and crash symbolication

- Release configuration: "Debug Information Format" = "DWARF with dSYM File" (build setting `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym`; confirm with `-showBuildSettings`). Xcode stores binaries and dSYMs in the archive; **keep the archive for every distributed build**, otherwise crashes may not be diagnosable. A dSYM matches a binary only when their build UUIDs are identical (https://developer.apple.com/documentation/xcode/building-your-app-to-include-debugging-information, verified 2026-12-09).
- Check UUIDs: `dwarfdump --uuid build/<App>.xcarchive/Products/Applications/<App>.app/<App>` and `dwarfdump --uuid build/<App>.xcarchive/dSYMs/<App>.app.dSYM` (read-only).
- Third-party crash reporters (Firebase Crashlytics, Sentry, etc.) need dSYMs uploaded by their own script or CLI. That upload sends build data to a third party: it runs only in the approved release flow, with credentials from the CI secret store.
- Store archives (or at least dSYMs) with the release record in `docs/release/RELEASE-HISTORY.md` (location, not contents).

## 7. TestFlight and release facts (for planning)

| Fact | Source |
|---|---|
| Up to **100 internal** testers (App Store Connect users) and **10,000 external** testers. The first build for external testers needs beta App Review. Builds expire after **90 days** | https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/ (verified 2026-12-09) |
| Phased release for automatic-update users: 1% → 2% → 5% → 10% → 20% → 50% → 100% over **7 days**; can be paused for up to 30 days in total | https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/ (verified 2026-12-09) |

Uploading (Xcode Organizer, `xcrun altool`, Transporter, `fastlane pilot/deliver`, export with `destination` = `upload`), adding external testers, submitting for review and releasing are **gate G7/G8 actions** handled by `/mobile:deploy` and `/mobile:ios-deployment` with the user's explicit confirmation for *that* build. Apple lists Xcode, Transporter, `altool`, the App Store Connect API and Xcode Cloud as supported upload paths (verified 2026-12-09, https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds). The plugin guard asks for `altool`, `iTMSTransporter` and fastlane upload actions; it does not inspect `ExportOptions.plist` contents, so the agent must check `destination` itself.

## 8. Release readiness checklist (input to gate G6)

- [ ] Xcode/SDK meet the current upload requirement (source checked today).
- [ ] `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` set and consistent across app and extensions; build number higher than the last upload.
- [ ] Release configuration archived successfully (command, exit code, archive path recorded).
- [ ] Signing: correct team and distribution profile, not expiring before the planned release (dates only).
- [ ] Entitlements in the signed app match enabled capabilities (`codesign -d --entitlements - <App>.app`); `aps-environment` = `production` if push is used.
- [ ] Purpose strings for every permission; no unused background modes.
- [ ] Privacy manifests present for app, extensions and SDKs; App Privacy details reviewed (user/release-manager).
- [ ] No ATS blanket exception, no debug switches or test endpoints in Release.
- [ ] dSYMs present in the archive; archive stored.
- [ ] Account deletion (5.1.1(v)) and login options (4.8) checked if applicable.
- [ ] Tests PASSED on the release candidate commit (see [testing.md](testing.md)).
Record results in `docs/release/IOS-CHECKLIST.md` and `tracking/RELEASE-STATUS.md`.

## Sources

- https://developer.apple.com/news/upcoming-requirements/
- https://developer.apple.com/support/third-party-SDK-requirements/
- https://developer.apple.com/app-store/app-privacy-details/
- https://developer.apple.com/app-store/review/guidelines/
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/
- https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/
- https://developer.apple.com/library/archive/qa/qa1827/_index.html
- https://developer.apple.com/documentation/xcode/building-your-app-to-include-debugging-information
- https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases
- `xcodebuild -help` (Xcode 27.1, run locally 2026-12-09)
