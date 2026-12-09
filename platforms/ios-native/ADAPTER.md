# Native iOS (Swift / SwiftUI / UIKit): adapter

Verified: 2026-12-09 against the sources listed in each section.

Platform id: `ios-native`. Tier 1 (full topic set, ADR-0005). This adapter also covers the **iOS host project** of Capacitor, React Native and Flutter apps: load `build-release.md` and `security.md` from here when working on those hosts, together with the cross-platform adapter.

Read this file first. Open a topic file only when the task needs it (see [Topic files](#topic-files)).

## Detection

`"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .` reports `ios-native` when it finds a `*.xcodeproj` or `Package.swift` and no cross-platform marker. When a cross-platform marker exists, it reports `ios-host-project` as evidence instead. Confirm and refine by hand:

| Signal | How to check | Meaning |
|---|---|---|
| Xcode project | `find . -name '*.xcodeproj' -not -path '*/Pods/*' -not -path '*/node_modules/*'` | App or framework project. Several projects are common (app + local libraries) |
| Workspace | `find . -name '*.xcworkspace' -not -path '*.xcodeproj/*'` | A workspace outside a `.xcodeproj` usually means CocoaPods or a multi-project setup. Build with `-workspace`, not `-project` |
| Swift package | `Package.swift` at the root or in a subfolder | Root package = library or package-based app; nested `Packages/*/Package.swift` = local feature modules |
| SwiftUI entry point | `grep -rnE '@main' --include='*.swift' .` then check for `struct <Name>: App` | SwiftUI `App` lifecycle |
| UIKit entry point | `grep -rnE 'UIApplicationDelegate|UIWindowSceneDelegate|UIApplicationMain' --include='*.swift' --include='*.m' .` | UIKit lifecycle, or SwiftUI app with a `@UIApplicationDelegateAdaptor` |
| UIKit inside SwiftUI | `grep -rnE 'UIViewRepresentable|UIViewControllerRepresentable|UIHostingController' --include='*.swift' .` | Mixed UI stack |
| Storyboards / XIBs | `find . -name '*.storyboard' -o -name '*.xib'` | UIKit UI, or only a launch screen |
| Objective-C | `find . -name '*.m' -o -name '*-Bridging-Header.h'` | Mixed-language target |
| SPM dependencies | `Package.resolved` (inside `*.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/` or `*.xcworkspace/xcshareddata/swiftpm/` or next to `Package.swift`); `XCRemoteSwiftPackageReference` in `project.pbxproj` | Remote packages and pinned versions |
| CocoaPods | `Podfile`, `Podfile.lock`, `Pods/` | CocoaPods. See the Capacitor note on CocoaPods Trunk below |
| Carthage (legacy) | `Cartfile`, `Cartfile.resolved` | Record it; do not migrate without approval (safety rule 7) |
| Targets, schemes, configurations | `xcodebuild -list -project <P>.xcodeproj` or `-workspace <W>.xcworkspace` (add `-json` for machine output) | App, test, UI-test and extension targets; Debug/Release and custom configurations |
| Extensions | `find . -name 'Info.plist' -path '*Extension*'`; `NSExtension` key in an Info.plist; `com.apple.product-type.app-extension` in `project.pbxproj` | Widgets, notification service, share extensions, App Clips (`com.apple.product-type.application.on-demand-install-capable`) |
| Entitlements | `find . -name '*.entitlements'`; `CODE_SIGN_ENTITLEMENTS` in build settings | Capabilities in use (push, associated domains, App Groups, Keychain sharing, Sign in with Apple) |
| Info.plist | `INFOPLIST_FILE` build setting; `GENERATE_INFOPLIST_FILE = YES` means keys live in build settings as `INFOPLIST_KEY_*` | Purpose strings, URL schemes, background modes, ATS |
| Privacy manifest | `find . -name 'PrivacyInfo.xcprivacy' -not -path '*/Pods/*'` | Required-reason API and data-collection declarations |
| Test plans | `find . -name '*.xctestplan'`; `xcodebuild -showTestPlans -scheme <S>` | Test configurations used by CI |
| xcconfig files | `find . -name '*.xcconfig' -not -path '*/Pods/*'` | Build settings kept outside `project.pbxproj` |
| Project generators | `project.yml` (XcodeGen), `Project.swift` (Tuist) | The `.xcodeproj` is generated. Edit the generator input, not the `.pbxproj` |
| fastlane | `fastlane/Fastfile`, `Appfile`, `Matchfile` | Automation exists. Lanes that upload or touch signing are gated |

Record in `docs/architecture/TECHNICAL-STACK.md`: UI stack (SwiftUI / UIKit / mixed), dependency manager(s), deployment target per target (from build settings, never assumed), Swift language mode, targets and schemes.

## Verified versions and requirements

| Fact | Source | Status |
|---|---|---|
| Current Xcode: **27** (command flags in this adapter were checked against Xcode 27.1, build 27A9275) | https://developer.apple.com/xcode/ | Verified 2026-12-09 |
| App Store Connect uploads since **28 Apr 2026** must be built with **Xcode 26 or later and the iOS 26 SDK**. No Xcode 27 deadline announced as of 2026-12-09 | https://developer.apple.com/news/upcoming-requirements/ | Verified 2026-12-09 |
| Swift: **6.4** (15 Sep 2026; 6.4.3 current patch). Xcode 27.1 reports `Apple Swift version 6.4` | https://www.swift.org/blog/ | Verified 2026-12-09 |
| Swift 6 language mode is opt-in per module (`SWIFT_VERSION = 6`, or `swiftLanguageModes` / `swiftLanguageMode` in `Package.swift`) | https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/enabledataracesafety | Verified 2026-12-09 |
| Observation framework (`@Observable`) and SwiftData: available from **iOS 17.0** | https://developer.apple.com/documentation/observation, https://developer.apple.com/documentation/swiftdata | Verified 2026-12-09 |
| Required-reason APIs must be declared in privacy manifests for new apps and updates (since 1 May 2024), including third-party SDKs | https://developer.apple.com/news/upcoming-requirements/ | Verified 2026-12-09 |
| Listed third-party SDKs need a privacy manifest, and a signature when shipped as binaries | https://developer.apple.com/support/third-party-SDK-requirements/ | Verified 2026-12-09 |
| Privacy manifest file `PrivacyInfo.xcprivacy`, top-level keys `NSPrivacyTracking`, `NSPrivacyTrackingDomains`, `NSPrivacyCollectedDataTypes`, `NSPrivacyAccessedAPITypes` | https://developer.apple.com/documentation/bundleresources/privacy-manifest-files (read through the page's JSON data endpoint) | Verified 2026-12-09 |
| TestFlight: 100 internal / 10,000 external testers, beta review for the first external build, 90-day build expiry | https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/ | Verified 2026-12-09 |
| Guidelines 5.1.1(v) (in-app account deletion) and 4.8 (privacy-preserving login option) | https://developer.apple.com/app-store/review/guidelines/ | Verified 2026-12-09 |

**Deployment target is a project decision.** Read `IPHONEOS_DEPLOYMENT_TARGET` per target (`xcodebuild -showBuildSettings`) and `platforms:` in each `Package.swift`. Do not assume a value. APIs newer than the target need `if #available` / `@available`. Raising the target is a product decision (see [upgrades.md](upgrades.md)).

Capacitor 9 hosts use iOS deployment target 16.0 and require Xcode 27+; Expo SDK 58 requires iOS 16.4+ and Xcode 26.4+ (see `docs/research/mobile-platform-research.md`, verified 2026-12-09). Capacitor uses SPM by default since v8; CocoaPods Trunk is expected to become read-only on 2 Dec 2026 (https://capacitorjs.com/docs/updating/9-0, verified 2026-12-09).

## Toolchain and commands

Run commands from the directory that holds the project or workspace. Replace `<S>` (scheme), `<P>` (project), `<W>` (workspace). Check flags against `xcodebuild -help` on the installed Xcode; the flags below were checked against Xcode 27.1 on 2026-12-09.

| Purpose | Command | Notes (approval needed? modifies files?) |
|---|---|---|
| Toolchain versions | `xcodebuild -version`; `swift --version`; `xcode-select -p` | Read-only |
| Installed SDKs | `xcodebuild -showsdks` | Read-only |
| Targets, schemes, configurations | `xcodebuild -list -project <P>.xcodeproj` (or `-workspace <W>.xcworkspace`) `-json` | Read-only |
| Build settings | `xcodebuild -showBuildSettings -scheme <S> -configuration Release` (add `-json`) | Read-only. Source of truth for deployment target, bundle ID, versions, signing style |
| Valid destinations | `xcodebuild -showdestinations -scheme <S>` | Read-only |
| Simulators | `xcrun simctl list devices available` (`-j` for JSON) | Read-only |
| Resolve SPM packages | `xcodebuild -resolvePackageDependencies -scheme <S> -onlyUsePackageVersionsFromResolvedFile` | Downloads packages. With the flag, versions stay as pinned in `Package.resolved`. Without it, `Package.resolved` can change: that is a dependency change (safety rule 6, approval) |
| Build for simulator | `xcodebuild build -scheme <S> -destination 'generic/platform=iOS Simulator'` | Writes to DerivedData only. Add `-derivedDataPath build/DerivedData` to keep CI output local |
| Run tests | `xcodebuild test -scheme <S> -destination 'platform=iOS Simulator,name=<device from simctl list>' -resultBundlePath build/Test.xcresult` | Add `-testPlan <name>`, `-only-testing:<Target>/<Class>/<method>`, `-enableCodeCoverage YES` as needed |
| List tests without running | `xcodebuild test -scheme <S> -destination '<dest>' -enumerate-tests -test-enumeration-format json` | Read-only |
| Inspect test results | `xcrun xcresulttool get test-results summary --path build/Test.xcresult` | Read-only. See [testing.md](testing.md) |
| Swift package build/test | `swift build`; `swift test` | macOS host only. iOS-only packages (UIKit imports) need `xcodebuild -scheme <package> -destination ...` instead |
| Archive | `xcodebuild archive -scheme <S> -configuration Release -destination 'generic/platform=iOS' -archivePath build/<App>.xcarchive` | Needs valid signing on the machine. Uses existing signing; never add `-allowProvisioningUpdates` without approval (it can create certificates and profiles: safety rule 2) |
| Export IPA | `xcodebuild -exportArchive -archivePath build/<App>.xcarchive -exportPath build/export -exportOptionsPlist <path>/ExportOptions.plist` | **Gated.** Writing `ExportOptions.plist` is guarded (safety rule 2). If the plist has `destination` = `upload`, export uploads to Apple: gate G7 |
| Version numbers | `agvtool what-version`; `agvtool what-marketing-version` | Read-only. `agvtool new-version` / `next-version` / `new-marketing-version` modify project files. See [build-release.md](build-release.md) |
| Upload | `xcrun altool ...`, Transporter, `fastlane pilot/deliver` | **Gate G7.** Never run from adapter guidance. Handled by `/mobile:deploy` |
| Signing identities (read-only) | `security find-identity -v -p codesigning` | Lists identity names and hashes only. Never export or import (safety rule 2) |
| CocoaPods install | `pod install` | Uses `Podfile.lock`. Modifies `Pods/` and the workspace. `pod update` / `pod repo update` are dependency upgrades (safety rule 6) |

## Project structure

Typical layouts (inspect the real one; do not reorganise without approval, safety rule 7):

```
<App>.xcodeproj/                 # project.pbxproj, shared schemes in xcshareddata/xcschemes
<App>.xcworkspace/               # present with CocoaPods or multi-project setups
<App>/                           # app target sources
  <App>App.swift                 # @main struct <App>App: App   (SwiftUI)
  AppDelegate.swift              # UIKit, or adaptor for push/URL handling
  Info.plist                     # may be absent if GENERATE_INFOPLIST_FILE = YES
  <App>.entitlements
  PrivacyInfo.xcprivacy
  Assets.xcassets, Localizable.xcstrings
Packages/<Feature>/Package.swift # local SPM feature modules (optional)
<App>Tests/                      # unit tests (Swift Testing and/or XCTest)
<App>UITests/                    # XCUITest
<Widget>Extension/, NotificationService/  # app extensions
Configs/*.xcconfig               # optional build setting files
<App>.xctestplan
```

Cross-platform hosts: Capacitor `ios/App/`, React Native `ios/`, Flutter `ios/Runner/`. Treat generated folders (`Pods/`, Capacitor `ios/App/App/public`, Flutter `ios/Flutter/Generated.xcconfig`) as build output.

## Conventions

- **Swift and concurrency**: follow the module's current language mode. New code in Swift 6 mode must compile without data-race errors; do not silence with `@unchecked Sendable` or `nonisolated(unsafe)` without a written justification. See [architecture.md](architecture.md).
- **UI**: SwiftUI for new screens unless the project is UIKit-first; bridge with `UIViewRepresentable` / `UIHostingController`. Follow the existing architecture pattern found in the code.
- **State**: `@Observable` when the deployment target is iOS 17+, else `ObservableObject`. Do not mix both for one model.
- **Secrets and tokens**: Keychain only. Never `UserDefaults`, plist files or source code (safety rules). See [security.md](security.md).
- **Info.plist**: every permission API used has a specific `NS*UsageDescription` string. Every entitlement matches an enabled capability.
- **Build settings**: prefer xcconfig or target-level settings over hard-coded values; never commit `DEVELOPMENT_TEAM` changes, bundle identifier changes or signing style changes without approval (safety rule 3).
- **Project file edits**: prefer Xcode-compatible edits (or the generator input for XcodeGen/Tuist). After editing `project.pbxproj`, run `xcodebuild -list` to prove the project still parses.
- **Logging**: `Logger` (OSLog) with privacy annotations; no `print` of user data.
- **Evidence**: every build or test claim cites the command, exit code and key output lines, or says NOT RUN (`${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`).

## Topic files

| File | Use when |
|---|---|
| [architecture.md](architecture.md) | Designing or changing app structure, state, navigation, concurrency, persistence, networking, deep links, background work |
| [native-integration.md](native-integration.md) | Capabilities, entitlements, permissions, push, Sign in with Apple, StoreKit, extensions, UIKit interop |
| [testing.md](testing.md) | Writing or running unit/UI tests, accessibility audits, coverage, reading `.xcresult` |
| [security.md](security.md) | Keychain, Data Protection, ATS, auth, logging, privacy manifests, review guidelines (MASVS mapping) |
| [performance.md](performance.md) | Launch time, hangs, memory, SwiftUI updates, MetricKit, app size |
| [build-release.md](build-release.md) | Versioning, configurations, signing approach, archive/export, dSYMs, TestFlight and phased release facts |
| [upgrades.md](upgrades.md) | New Xcode/SDK, Swift 6 migration, deprecations, dependency updates, deployment target changes |
| [troubleshooting.md](troubleshooting.md) | Signing, package resolution, simulator, DerivedData, archive/export failures |

## Known pitfalls

- Building with `-project` when a `.xcworkspace` exists (CocoaPods): missing modules. Use `-workspace`.
- Simulator destination names differ per machine. Pick one from `xcrun simctl list devices available` instead of hard-coding a device model.
- `swift build` on an iOS-only package fails on macOS (`no such module 'UIKit'`); use `xcodebuild` with an iOS destination.
- `GENERATE_INFOPLIST_FILE = YES`: purpose strings live in build settings (`INFOPLIST_KEY_NSCameraUsageDescription` and similar). Searching only `Info.plist` misses them.
- Entitlements file present but capability not enabled for the App ID (or the reverse) causes signing failures at archive time, not in simulator builds.
- `Package.resolved` changes silently when Xcode resolves packages without the pinned-versions flag. Check `git diff` after any build.
- `-allowProvisioningUpdates` lets Xcode create or change certificates and profiles. Never add it on your own.
- Simulator-only success says nothing about push, Keychain access groups, background tasks or performance on hardware. Record device checks as NOT RUN when no device is available.
- App Store Connect rejects builds made with an Xcode/SDK older than the current requirement; check the upload requirement before a release, not after.

## Unverified

- Exact required-reason API category names (for example `NSPrivacyAccessedAPICategoryUserDefaults`) and reason codes. The privacy manifest key names above are verified; the category values were not in the fetched content. Read https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api before writing them.
- Any Xcode 27 / iOS 27 SDK upload deadline (none announced as of 2026-12-09).
- Whether guideline 4.8 names Sign in with Apple explicitly.
- Exact `-destination` key set accepted for every platform variant beyond `platform`, `name`, `OS`, `id` and `generic/platform=`; confirm with `xcodebuild -showdestinations`.
