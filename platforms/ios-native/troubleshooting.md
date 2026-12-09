# Native iOS: troubleshooting

Verified: 2026-12-09 against the sources listed in each section.

Symptoms and diagnosis steps. This file tells an agent how to find the cause and what evidence to collect; it does not authorise fixes. Fixes that touch signing, bundle IDs, dependencies or project structure need the approvals in `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Record non-trivial blockers in `tracking/BLOCKERS.md`.

## 0. Collect first

| Evidence | Command |
|---|---|
| Toolchain | `xcodebuild -version`; `xcode-select -p`; `swift --version` |
| Project shape | `xcodebuild -list -json` (with `-project` or `-workspace`) |
| Effective settings | `xcodebuild -showBuildSettings -scheme <S> -configuration <C> -json` |
| Full failing log | Re-run the failing command with `-resultBundlePath build/Fail.xcresult`, then `xcrun xcresulttool get build-results --path build/Fail.xcresult` |
| Build timing (slow builds) | add `-showBuildTimingSummary` |
| Recent changes | `git status --short`; `git diff --stat` (look for `project.pbxproj`, `Package.resolved`, `Podfile.lock`, entitlements) |

Quote the first real error, not the last line: `xcodebuild` output often ends with a generic `** BUILD FAILED **` after the cause scrolled past. Search the log for `error:`.

## 1. Signing and provisioning

| Symptom (message text varies by Xcode version) | Likely causes | Diagnosis |
|---|---|---|
| "No signing certificate ... found" / "No profiles for '<bundle id>' were found" | Certificate not in this Mac's keychain; profile missing; automatic signing without an account in Xcode | `security find-identity -v -p codesigning` (names only); check `CODE_SIGN_STYLE`, `DEVELOPMENT_TEAM`, `PROVISIONING_PROFILE_SPECIFIER` in `-showBuildSettings` for the failing configuration |
| "Provisioning profile ... doesn't include the <X> entitlement" / "... doesn't support the <capability> capability" | Capability enabled in the project (entitlements file) but not on the App ID / in the profile, or the reverse | Compare `plutil -p <target>.entitlements` with `security cms -D -i <profile>` → `Entitlements`. Fixing means changing the App ID or profile: user/ios-specialist with approval |
| "Provisioning profile ... has expired" / certificate expired or revoked | Expiry | `security cms -D -i <profile>` → `ExpirationDate`; report date. Renewal is a signing action (approval) |
| Bundle identifier mismatch | Bundle ID changed in one configuration or an extension prefix does not match the app's | `PRODUCT_BUNDLE_IDENTIFIER` per target and configuration; extensions must be `<app id>.<suffix>`. Changing it needs approval (safety rule 3) |
| Works in Debug, fails at Archive | Release uses manual signing or a different team/profile | Compare Debug vs Release signing settings in `-showBuildSettings` |
| Device install fails: "device not registered" / profile does not include device | Development/ad hoc profile lacks the device UDID | Device registration is an account change: user action |
| Simulator builds fine, device fails on Keychain or App Groups | Access group entitlement / team prefix mismatch | `codesign -d --entitlements - <App>.app`; compare `keychain-access-groups` and `com.apple.security.application-groups` across app and extensions |
| CI fails, local works | Signing assets not on the runner; locked keychain; different Xcode | Check CI logs for identity listing; Xcode version in CI vs local. Do not print CI secrets |

Never "fix" signing by enabling `-allowProvisioningUpdates`, running `fastlane match`, or importing certificates without explicit approval for that action.

## 2. Swift Package Manager resolution

| Symptom | Likely causes | Diagnosis |
|---|---|---|
| "Missing package product '<X>'" / "No such module '<X>'" | Packages not resolved yet; resolution failed earlier; product not linked to the target | Run `xcodebuild -resolvePackageDependencies -scheme <S> -onlyUsePackageVersionsFromResolvedFile` and read its output; check the target's "Frameworks, Libraries" for the product |
| "Dependencies could not be resolved because ..." | Conflicting version requirements; `Package.resolved` out of sync with `Package.swift` | Compare requirements in `Package.swift` / project package references with pins in `Package.resolved`; fixing changes dependencies (approval) |
| Authentication or clone failures | Private package repo, missing credentials, network | Check the repository URL and whether the machine has access (`git ls-remote <url>`); credentials are a user action. `-packageAuthorizationProvider keychain|netrc` controls the credential store |
| Package plugin or macro "must be enabled" / validation errors | Xcode requires trust for build-tool plugins and macros | Ask the user to trust it in Xcode. `-skipPackagePluginValidation` / `-skipMacroValidation` exist but `xcodebuild -help` notes they "can be a security risk": use only with approval |
| Resolution slow or stale | Corrupt package cache | Package caches live under DerivedData `SourcePackages` and `~/Library/Caches/org.swift.swiftpm`. Clearing them is a delete: see §4 |
| Capacitor 9 SPM: package for `@capacitor/ios` not found | `npm install` / `npx cap sync ios` not run before Xcode resolves | Run them in order (Capacitor adapter) |
| `Package.resolved` changed unexpectedly | Xcode resolved to newer versions | `git diff Package.resolved`; restore the pinned file unless an update was approved |

## 3. CocoaPods

| Symptom | Diagnosis |
|---|---|
| "No such module" for a pod, or `Pods-<App>.xcconfig` not found | Building `-project` instead of `-workspace`; `pod install` not run; `Podfile.lock` and `Pods/Manifest.lock` differ ("The sandbox is not in sync with the Podfile.lock") |
| `pod install` fails on a missing spec | Spec repo or Trunk availability (Trunk is expected to be read-only from 2 Dec 2026, per the Capacitor 9 guide). Do not run `pod repo update` / `pod update` without approval |
| Ruby / CocoaPods version errors | Compare `COCOAPODS:` at the end of `Podfile.lock` with `pod --version`; projects with a `Gemfile` expect `bundle exec pod install` |

## 4. DerivedData and caches

Symptoms that point to stale build state: errors referencing files that no longer exist, "module compiled with Swift X cannot be imported", indexing errors that disappear on a clean build, SwiftUI previews failing while the build succeeds.

Diagnosis order (least destructive first):
1. `xcodebuild clean -scheme <S>` (removes that scheme's build products only).
2. Build with a fresh, project-local DerivedData: `-derivedDataPath build/DerivedData-fresh`. If that works, the shared DerivedData was stale.
3. Deleting `~/Library/Developer/Xcode/DerivedData/<Project>-*` or package caches is a recursive delete outside the repo: **ask the user first** (the plugin guard asks for `rm -rf`). Never delete the whole `~/Library/Developer` tree.

## 5. Simulator problems

| Symptom | Diagnosis |
|---|---|
| "Unable to find a destination matching the provided destination specifier" | Name/OS not installed: `xcrun simctl list devices available` and `xcodebuild -showdestinations -scheme <S>`; the runtime may be missing (`xcrun simctl list runtimes`). Installing a runtime (`xcodebuild -downloadPlatform iOS`) is a large download: ask first |
| Simulator hangs booting or tests time out at launch | `xcrun simctl shutdown all`, then boot one device; check disk space; `-destination-timeout` for slow CI machines |
| App state leaks between test runs | Uninstall the app (`xcrun simctl uninstall booted <bundle id>`) or erase that simulator (`xcrun simctl erase <udid>`, wipes its data: ask if it is the user's own simulator) |
| Permission prompt blocks UI tests | Pre-grant with `xcrun simctl privacy booted grant <service> <bundle id>` or handle with an interruption monitor |
| Universal Link opens Safari instead of the app | AASA not reachable or not yet on Apple's CDN; entitlement missing `applinks:`; test with `xcrun simctl openurl booted <url>` and check the entitlement in the built app |
| Unavailable devices clutter | `xcrun simctl delete unavailable` (deletes only simulators for runtimes no longer installed) |

Diagnostic bundle: `xcrun simctl diagnose` collects logs (large; contains device data, do not attach to public issues).

## 6. Archive and export problems

| Symptom | Diagnosis |
|---|---|
| Archive succeeds but no app in Organizer / "Generic Xcode Archive" | A static library or framework target has `SKIP_INSTALL = NO`, or headers are installed into the archive. Check `SKIP_INSTALL` for non-app targets and the archive's `Products/` contents |
| Archive builds Debug or wrong scheme | Scheme's Archive action configuration; pass `-configuration Release` explicitly |
| `-exportArchive` fails: "No profiles for ..." / method mismatch | `method` in ExportOptions.plist does not match available profiles (`app-store-connect` needs distribution profiles); `provisioningProfiles` keys must be the exact bundle IDs of app and extensions |
| Export rejects the `method` value | Deprecated or invalid value; valid values from `xcodebuild -help` include `app-store-connect`, `release-testing`, `enterprise`, `debugging` |
| Export unexpectedly uploads | `destination` = `upload` in ExportOptions.plist (gate G7 action). Stop and confirm with the user |
| Missing dSYMs in archive | `DEBUG_INFORMATION_FORMAT` not `dwarf-with-dsym` for Release; third-party binary frameworks without dSYMs |
| Upload validation errors (reported by Apple after upload) | Read the exact message from App Store Connect / email (Reported); common areas: SDK/Xcode version below requirement, missing purpose string, invalid entitlements, version/build number already used, missing privacy manifest for a listed SDK |
| Build number rejected as duplicate | `CURRENT_PROJECT_VERSION` not increased; or `manageAppVersionAndBuildNumber` behaviour; check `agvtool what-version` and the last uploaded build in release records |

## 7. Compile errors after upgrades

- Swift 6 concurrency errors ("sending '<x>' risks causing data races", "main actor-isolated ... can not be referenced from a nonisolated context"): follow [upgrades.md](upgrades.md#3-swift-6-language-mode-migration); fix isolation, do not suppress silently.
- "'<API>' is only available in iOS <n> or newer": the deployment target is lower than the API; wrap in `if #available` or escalate the target decision.
- Macro or plugin errors after Xcode update: check package versions' compatibility with the new Swift version (release notes) before updating anything.

## 8. Runtime crashes to recognise

| Crash signature | Typical cause |
|---|---|
| Crash on first use of camera/photos/location with a privacy message in the console | Missing `NS*UsageDescription` |
| `EXC_BREAKPOINT` / "Fatal error: Unexpectedly found nil" | Force unwrap; check the symbolicated stack |
| Main-thread checker or "Publishing changes from background threads" warnings | UI state mutated off the main actor |
| Watchdog termination at launch (termination reason commonly shows `0x8badf00d`) | Launch or main thread blocked too long; see [performance.md](performance.md). Watchdog events are not in the Organizer Crashes list; retrieve device logs from the device (Apple crash-report docs) |

Symbolicate with the archive's dSYMs ([build-release.md](build-release.md)).

## Sources

- `xcodebuild -help`, `xcrun simctl help`, `xcrun xcresulttool help` (Xcode 27.1, run locally 2026-12-09)
- https://developer.apple.com/documentation/xcode/building-your-app-to-include-debugging-information
- https://developer.apple.com/documentation/xcode/supporting-associated-domains
- https://developer.apple.com/documentation/xcode/diagnosing-issues-using-crash-reports-and-device-logs
- https://capacitorjs.com/docs/updating/9-0
- https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles
