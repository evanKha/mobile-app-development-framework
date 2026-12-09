# Native iOS: upgrades

Verified: 2026-12-09 against the sources listed in each section.

Upgrading Xcode/SDK, Swift language mode, dependencies and the deployment target. Each of these changes the build and can break users: plan it as a task with acceptance criteria, run it on a branch, and record decisions in an ADR. Dependency changes need explicit approval (safety rule 6); architecture changes need gate GM (safety rule 7).

## 1. Current reference points

| Fact | Source | Status |
|---|---|---|
| Current Xcode 27; Swift 6.4 (6.4.3 current patch) | https://developer.apple.com/xcode/, https://www.swift.org/blog/ | Verified 2026-12-09 |
| Uploads must use Xcode 26+ with the iOS 26 SDK since 28 Apr 2026; no Xcode 27 deadline announced as of 2026-12-09 | https://developer.apple.com/news/upcoming-requirements/ | Verified 2026-12-09 |
| Swift 6 language mode is opt-in; strict checking can be enabled in Swift 5 mode | https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/enabledataracesafety | Verified 2026-12-09 |

Check https://developer.apple.com/news/upcoming-requirements/ before planning: Apple announces SDK upload deadlines there, and they drive when an Xcode upgrade becomes mandatory.

## 2. Adopting a new Xcode / iOS SDK

1. **Record the baseline** with the current Xcode: `xcodebuild -version`, build and test results (command, exit code, warning count from `xcrun xcresulttool get build-results --path <bundle>`).
2. **Read the release notes** for the new Xcode and the iOS SDK (developer.apple.com/documentation/xcode-release-notes, ios-ipados-release-notes): behaviour changes, deprecations, new required keys.
3. **Install side by side** (the user installs Xcode; agents do not). Select per command with `DEVELOPER_DIR=/Applications/Xcode-<ver>.app/Contents/Developer xcodebuild ...` instead of changing the global `xcode-select` (which needs admin rights and affects the whole machine; ask first).
4. **Build and test** with the new Xcode. Compare warnings with the baseline; new deprecation warnings go into `docs/audit/TECHNICAL-DEBT.md` or tasks.
5. **Project format prompts**: opening a project in a new Xcode can offer "Update to recommended settings" and can raise `objectVersion` / project format in `project.pbxproj`. Accepting it is a project change: review the diff, keep it in its own commit, and confirm the team's older Xcode (CI) can still open it.
6. **CI**: update the Xcode version used by CI (Xcode Cloud workflow, GitHub runner image, `xcode-version` setting) in the same change and record it in `docs/architecture/TECHNICAL-STACK.md`.
7. **Simulator runtimes**: `xcodebuild -downloadPlatform iOS` downloads the matching runtime (large download; ask first).
8. **Cross-platform hosts**: check the framework's supported Xcode range first (Capacitor 9 requires Xcode 27+; Expo SDK 58 requires Xcode 26.4+; React Native 0.88 requires a SceneDelegate when building with the Xcode 27 / iOS 27 SDK; see `docs/research/mobile-platform-research.md`, verified 2026-12-09).

## 3. Swift 6 language mode migration

Follow the Swift migration guide's strategy (https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/migrationstrategy, verified 2026-12-09): one module at a time, starting from the outermost module that nothing depends on (usually the app target or a leaf feature module).

Steps per module:
1. **Enable upcoming features in Swift 5 mode, one at a time**, fixing warnings as they appear. The guide lists `DisableOutwardActorInference` (SE-0401), `GlobalConcurrency` (SE-0412) and `InferSendableFromCaptures` (SE-0418).
   - SwiftPM: `swiftSettings: [.enableUpcomingFeature("GlobalConcurrency")]` on the target.
   - Xcode: the Swift compiler "Upcoming Features" build settings, or `OTHER_SWIFT_FLAGS` with `-enable-upcoming-feature <Name>` (confirm the exact build setting in the target's build settings editor).
2. **Enable complete checking** while still in Swift 5 mode: Xcode `SWIFT_STRICT_CONCURRENCY = complete` ("Strict Concurrency Checking" = Complete); command line `-strict-concurrency=complete`.
3. **Fix warnings with minimal changes.** Record state as it is (`@MainActor` on UI types, `Sendable` on value types, `actor` for shared mutable state). Unsafe opt-outs (`@unchecked Sendable`, `nonisolated(unsafe)`, `@preconcurrency import`) are allowed only with a comment and a follow-up task.
4. **Switch the language mode**: Xcode `SWIFT_VERSION = 6` ("Swift Language Version" = 6); SwiftPM `swiftLanguageModes: [.v6]` for the package or `.swiftLanguageMode(.v6)` per target in `swiftSettings`; command line `-swift-version 6`. Setting names from https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/enabledataracesafety (verified 2026-12-09).
5. **Test**, including Thread Sanitizer (`xcodebuild test ... -enableThreadSanitizer YES`) on concurrency-heavy code.
6. **Iterate**: zero warnings is not required before moving to the next module. Return to earlier modules as their dependencies gain annotations.

Notes:
- A module in Swift 6 mode can depend on modules still in Swift 5 mode.
- Third-party packages without concurrency annotations: `@preconcurrency import <Module>` as a temporary measure; check whether a newer version adds annotations (upgrading it is a dependency change).
- Do not combine the language-mode migration with unrelated refactors; reviewers need a diff of annotations only.

## 4. Deprecated API scanning

| Step | Command / place |
|---|---|
| Collect warnings | `xcodebuild build -scheme <S> -destination 'generic/platform=iOS Simulator' -resultBundlePath build/Build.xcresult` then `xcrun xcresulttool get build-results --path build/Build.xcresult` |
| Filter deprecations | `xcodebuild build ... 2>&1 \| grep -i 'deprecated'` |
| Known replacements to look for | `NavigationView` → `NavigationStack`/`NavigationSplitView`; `ObservableObject` → `@Observable` (iOS 17+ targets); completion-handler networking → async/await; `UIApplication.shared.windows` → scene-based APIs |
| Availability gaps | Uses of APIs newer than the deployment target appear as errors; uses wrapped in `if #available` are fine |

Record findings, do not fix during discovery (brownfield rule). Each replacement becomes a task.

## 5. Dependency updates (SPM, CocoaPods)

All of these change dependency versions and **need explicit approval** for the specific update (safety rule 6):

| Action | Command | Changes |
|---|---|---|
| Update SPM packages in an Xcode project | Xcode File → Packages → Update to Latest Package Versions, or `xcodebuild -resolvePackageDependencies` without `-onlyUsePackageVersionsFromResolvedFile` after changing version rules | `Package.resolved` |
| Update a Swift package's dependencies | `swift package update [<name>]` | `Package.resolved` |
| Change a version requirement | Edit `Package.swift` or the package reference in the project | Manifest, `Package.resolved` |
| CocoaPods | `pod update [<Pod>]`, `pod repo update` | `Podfile.lock`, `Pods/` |
| Switch CocoaPods → SPM | Project restructuring | Migration with gate GM; for Capacitor the guide offers `npx cap spm-migration-assistant` (https://capacitorjs.com/docs/ios/spm); React Native 0.88 SPM support is experimental |

Read-only inspection: `swift package show-dependencies` (packages), `cat Package.resolved`, `Podfile.lock`.

Procedure: list current and target versions with their release notes, note breaking changes, update one dependency (or one related group) per change, build and test, and record the result in `docs/audit/DEPENDENCIES.md`. Check that each updated SDK still ships a privacy manifest (and signature if binary) per https://developer.apple.com/support/third-party-SDK-requirements/ (verified 2026-12-09).

CocoaPods note: CocoaPods Trunk is expected to become read-only on 2 Dec 2026 (Capacitor 9 upgrade guide, https://capacitorjs.com/docs/updating/9-0, verified 2026-12-09). Pods that are not available through SPM are a planning risk; record them rather than migrating ad hoc.

## 6. Minimum deployment target changes

Raising `IPHONEOS_DEPLOYMENT_TARGET` drops users on older iOS versions. It is a **product decision** (product-manager + user approval, ADR), not a technical side effect of another change.

Inputs for the decision: share of active users per iOS version (from App Store Connect analytics or the app's own analytics, labelled Reported with date), APIs it unlocks (e.g. `@Observable` and SwiftData need iOS 17), framework requirements (Capacitor 9 uses iOS 16.0; Expo SDK 58 requires iOS 16.4+), and SDK minimums.

When approved:
1. Change the target in every target (app, extensions, tests) and every local `Package.swift` `platforms:` entry consistently.
2. Remove now-redundant `if #available` branches in a separate commit.
3. Build, test, and update `docs/architecture/TECHNICAL-STACK.md` and the App Store "minimum OS" note in release docs.

Lowering the target is also a product decision and may require replacing APIs.

## 7. Upgrade report

State: what changed (versions before/after), commands run with results (PASSED/FAILED/PARTIAL/NOT RUN), new warnings, behaviour changes observed, follow-up tasks, rollback (revert commit; for dependency changes, the previous `Package.resolved` / `Podfile.lock`).

## Sources

- https://developer.apple.com/news/upcoming-requirements/
- https://developer.apple.com/xcode/
- https://www.swift.org/blog/
- https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/migrationstrategy
- https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/enabledataracesafety
- https://developer.apple.com/support/third-party-SDK-requirements/
- https://capacitorjs.com/docs/updating/9-0
- https://developer.apple.com/documentation/xcode-release-notes
