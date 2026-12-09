# Capacitor: upgrades

Verified: 2026-12-09 against the sources listed in each section.

Upgrading Capacitor changes dependencies **and** the native host projects. Every upgrade is a dependency change (safety rule 6) and a major upgrade is a migration that needs an approved plan with rollback (gate GM) via `/mobile:migrate`. The plugin's guard hook asks before `npx cap migrate`, `npm install <pkg>` and `npm update`.

## Upgrade types

| Type | Example | Gate | Main risk |
|---|---|---|---|
| Patch/minor within a major | 9.0.x → 9.1.1 | Approval (rule 6) | Plugin/core mismatch, behaviour fixes |
| Major | 8.x → 9.x | GM + approval | Toolchain minimums, native template changes, removed APIs, config default changes |
| Dependency manager | CocoaPods → SPM | GM + approval | iOS project restructure, plugins without SPM support |
| Toolchain only | Xcode / Android Studio / AGP / Gradle bump | Approval (rule 6 for Gradle/AGP) | Build breakage unrelated to Capacitor |

Upgrade **one major at a time** (each `updating/<major>-0` guide assumes the previous major). Read every intermediate guide.

## Major upgrade procedure

1. **Inventory (read-only).** Record current resolved versions of `@capacitor/*`, every plugin (`npx cap ls`), Node, Xcode, Android Studio/AGP/Gradle, iOS deployment target, `minSdk`/`compileSdk`/`targetSdk`. Note custom native code and any edits to template files (`AppDelegate`, `MainActivity`, `Info.plist`, `build.gradle`, `Podfile`).
2. **Read the official guide** for the target major (https://capacitorjs.com/docs/updating/9-0 for 9.x) and each plugin's changelog. For every community plugin, confirm it supports the target major; a plugin with no compatible release is a blocker to raise before starting.
3. **Write the migration plan** (`plans/implementation/PLAN-NNN-capacitor-<major>.md`): steps, files expected to change, toolchain updates, risks, test plan, rollback. Get gate GM approval.
4. **Branch.** `git switch -c upgrade/capacitor-<major>` from a clean tree. This branch is the rollback mechanism.
5. **Toolchain.** Confirm Node/Xcode/Android Studio meet the minimums (installing tools is the user's action).
6. **Upgrade CLI and run the migrator** (approval already covered by GM; the guard still asks):
   ```bash
   npm i -D @capacitor/cli@latest
   npx cap migrate
   ```
   Manual alternative: update `@capacitor/core`, `@capacitor/ios`, `@capacitor/android` and each `@capacitor/*` plugin to the CLI's major (https://capacitorjs.com/docs/updating/9-0).
7. **Review the diff** of `ios/` and `android/` file by file. `npx cap migrate` applies template changes only where files match the template; custom code needs the manual steps from the guide.
8. **Apply manual steps** the migrator did not (see the v8 → v9 list below). Delegate iOS changes to `mobile:ios-specialist` and Gradle/manifest changes to `mobile:android-specialist`.
9. **Sync and build:** `npm install` (if the migrator did not), production web build, `npx cap sync`, debug and **release** builds on both platforms.
10. **Test** with the plan below. Record results with PASSED/FAILED/PARTIAL/NOT RUN.
11. **Document:** ADR for the upgrade, `docs/architecture/TECHNICAL-STACK.md` versions, `CHANGELOG.md`, `docs/audit/DEPENDENCIES.md`.
12. **Merge** only after QA evidence. Pushing and merging need approval (safety rule 5).

## Plugin version alignment

- All `@capacitor/*` packages share the same major as `@capacitor/core`/`@capacitor/cli`. The 9.0 guide moves all official plugins to 9.0.0 (https://capacitorjs.com/docs/updating/9-0).
- Check `npx cap ls` after sync, and the lockfile, for any plugin still on the old major.
- Community plugins: check each project's release notes for the target major and SPM support (`npx cap sync` warns about plugins without SPM packages: https://capacitorjs.com/docs/ios/spm). Do not guess compatibility from version numbers.
- Cordova plugins: in v9 the Cordova runtime is included only when a Cordova plugin is installed; `forceCordovaInclusion: true` keeps it regardless.
- With npm 12, blocked install scripts must be approved before `npx cap sync` (per the 9.0 guide). Approving scripts is a dependency-trust decision: ask the user.

## v8 → v9 changes

All items from https://capacitorjs.com/docs/updating/9-0, verified 2026-12-09.

**Requirements**
- Node 24+, Xcode 27+, Android Studio 2026.1.4+.
- iOS deployment target 16.0 (CocoaPods: `platform :ios, '16.0'` in `ios/App/Podfile`).
- Android `minSdkVersion` 26, `compileSdkVersion` 37, `targetSdkVersion` 37; AndroidX/test library updates.

**CLI**
- `cap run` live-reload flags `--live-reload`/`-l`, `--host`, `--port`, `--https` are replaced by `--url` (e.g. `npx cap run android --url http://192.168.1.181:5173`). Update scripts and docs.

**Cordova**
- Runtime optional; Android runtime moved to `capacitor-cordova-android`. Older projects may need Cordova plugin lines removed from `android/settings.gradle` and `android/app/build.gradle` (the migrator removes exact template matches only). Re-add `flatDir { dirs 'libs' }` if `.aar` files in `app/libs` are referenced by name.

**Android**
- `androidx.core:core` 1.19.0 absorbs `core-ktx`: remove old `core-ktx` pins.
- AGP 9 bundles the Kotlin Gradle Plugin: remove standalone `kotlin-android` applies and Kotlin dependencies.
- Gradle 9 removes `jcenter()`: use `mavenCentral()`.
- Remove AGP Upgrade Assistant flags named as breaking: `android.builtInKotlin=false`, `android.sdk.defaultTargetSdkToCompileSdkIfUnset=false`.
- Remove `targetSdkVersion` from `app/build.gradle` (AGP 9 infers it); declare the version variables `app/build.gradle` uses at the top of that file.
- `proguard-android.txt` → `proguard-android-optimize.txt`. **R8 on by default for release** (`minifyEnabled true`; `false` opts out).
- AGP 9.4.1, Gradle wrapper 9.8.2 (`./gradlew wrapper --gradle-version 9.8.2 --distribution-type all`), `google-services` 4.5.0. (Version bumps: approval.)
- Edge-to-edge enabled in `MainActivity` (`EdgeToEdge.enable(this)` Java / `enableEdgeToEdge()` Kotlin); the migrator attempts it.
- Android 17 local-network access needs `ACCESS_LOCAL_NETWORK` and a runtime request.
- Java APIs deprecated in earlier majors removed (affects local plugins).

**iOS**
- SwiftUI `App` entry point: new `App.swift` (`@main`, `@UIApplicationDelegateAdaptor`, `WindowGroup`) and `CapacitorView.swift`; `SceneDelegate.swift` emptied; `AppDelegate` becomes an `NSObject` without `@main`, `window` or URL handlers and gains `application(_:supportedInterfaceOrientationsFor:)`; `UIApplicationSceneManifest` reduced; `UIMainStoryboardFile` and `Main.storyboard` removed (`LaunchScreen.storyboard` stays).
- URL and universal links route through `.onOpenURL` / `.onContinueUserActivity`; do not implement `scene(_:openURLContexts:)` / `scene(_:continue:)`.
- Custom code in `AppDelegate` (push, SDK init, URL handling) and any custom bridge view controller must be moved deliberately — this is where most manual work lands.
- Recommended build settings set to `YES`; `ENABLE_USER_SCRIPT_SANDBOXING = YES` for SPM projects can break custom Run Script phases.
- SPM: Capacitor builds from `node_modules/@capacitor/ios`; run `npm install` and `npx cap sync ios` before building; first build slower. `ios/App/CapApp-SPM/.gitignore` ignores `Package.resolved`.
- SPM: `debug.xcconfig` and the `CAPACITOR_DEBUG` Info.plist key removed; code reading `CAPACITOR_DEBUG` gets no value — use the `DEBUG` compilation condition.
- Removed APIs include `tmpWindow`, `TmpViewController` and some `CAPBridgeViewController` items (see the guide's list).

**Config and plugin defaults**
- Added `forceCordovaInclusion`.
- `plugins.SystemBars.insetsHandling` (Android) default `'css'` → `'native'`; `'native'` no longer injects `--safe-area-inset-*` CSS variables. Set `'css'` to keep old behaviour.
- Splash Screen `launchFadeOutDuration` (Android) default 200 → 0.
- Push Notifications (iOS): `alert` presentation option removed; use `banner` and/or `list`.
- InAppBrowser (Android) no longer declares location permissions.
- Several official plugins raise Android library versions (`androidxMaterialVersion`, `kotlinxCoroutinesVersion`, `androidxBrowserVersion`, Google Maps/Play Services variables): check any overrides in `variables.gradle`/`build.gradle`.

## v7 → v8 (for projects still behind)

From https://capacitorjs.com/docs/updating/8-0 (verified 2026-12-09): Node 22+, Xcode 26+, iOS 15.0, Android Studio Otter 2025.2.1+, minSdk 24, compile/target 36, AGP 8.13.0, Gradle 8.14.3. New iOS projects use SPM by default (`npx cap add ios --packagemanager CocoaPods` keeps CocoaPods). `android.adjustMarginsForEdgeToEdge` removed (use the System Bars plugin and CSS `env()`); `bridge_layout_main.xml` → `capacitor_bridge_layout_main.xml`; add `density` to the activity's `configChanges`. Complete 8.x and verify before starting 9.x.

## CocoaPods → SPM

CocoaPods Trunk is expected to become read-only on 2 Dec 2026, and the 9.0 guide suggests migrating to SPM (https://capacitorjs.com/docs/updating/9-0). Procedure from https://capacitorjs.com/docs/ios/spm (verified 2026-12-09), run as its own GM-approved migration on a branch:

1. Confirm every iOS plugin has SPM support (plugins without it "fail to work properly"; Cordova plugins may or may not work).
2. Option A: remove `ios/` and run `npx cap add ios --packagemanager SPM`, then re-apply all custom native changes (deleting `ios/` is a destructive operation: approval; prefer Option B for customised projects).
3. Option B: `npx cap spm-migration-assistant` — runs `pod deintegrate`, removes `Podfile`, `App.xcworkspace`, `Podfile.lock`, creates `CapApp-SPM` and its `Package.swift`. Then in Xcode add `CapApp-SPM` as a local package dependency of the App target.
4. Build, reset package caches in Xcode if resolution fails, run the test plan, update CI to use `-project` instead of `-workspace`.

## Post-upgrade test plan

- [ ] Clean install (`npm ci`), web build, `npx cap sync` succeed with no plugin warnings.
- [ ] Debug and **release** builds on both platforms (R8 release on Android).
- [ ] App launches; splash hides; no white flash.
- [ ] Every plugin used by the app exercised on a device (permissions included).
- [ ] Deep links: cold and warm start, both platforms (v9 iOS routing changed).
- [ ] Push notifications: registration and tap routing (AppDelegate changes).
- [ ] Safe areas, edge-to-edge and keyboard on Android (insets default changed).
- [ ] Android back / predictive back.
- [ ] Live reload with `--url` works for the team's dev workflow.
- [ ] Existing unit/e2e suites pass; compare with the pre-upgrade baseline.
- [ ] Privacy manifest and store declarations still accurate.

## Rollback

- Before merge: abandon the branch (`git switch <previous-branch>`); deleting the branch needs approval.
- After merge but before release: revert the merge commit on a new branch (history rewrites are not allowed without approval).
- After release: ship a fix-forward or a rollback build with a **higher** build number / `versionCode` (versions cannot be reused). Store-side rollback options are handled by `/mobile:deploy`.
- Keep the pre-upgrade lockfile and toolchain versions in the plan so the old state can be rebuilt.

## Sources

- https://capacitorjs.com/docs/updating/9-0
- https://capacitorjs.com/docs/updating/8-0
- https://capacitorjs.com/docs/ios/spm
- https://capacitorjs.com/docs/cli
- https://capacitorjs.com/docs/cli/commands/run
