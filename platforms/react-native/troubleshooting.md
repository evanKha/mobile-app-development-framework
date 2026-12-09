# React Native: troubleshooting

Verified: 2026-12-09 against the sources listed in each section.

Symptoms and diagnostic steps for common React Native 0.88 failures (Expo and bare). This file lists **what to check**, not invented error messages: quote the actual error text from the user's output when reporting. Fixes go through `/mobile:bugfix`: reproduce, isolate, record evidence, then fix under an approved bug analysis (gate GS).

General rules:
- Capture the full failing command, exit code and the first error (not only the last lines).
- Change one thing at a time; re-run the same command.
- Deleting caches and generated folders is fine; deleting committed files, `rm -rf` on anything outside known cache/build paths, `git clean -f` or `git reset --hard` need approval (safety rule 4; `guard.sh` asks for recursive deletes).
- Dependency reinstalls must use the lockfile (`npm ci` or equivalent); upgrading packages to "fix" a build is a dependency change (approval).

## 1. First triage

| Check | Command / place | What good looks like |
|---|---|---|
| Expo project health | `npx expo-doctor` | No errors; follow its reported mismatches |
| Node version | `node -v` | 22.11.0 or later (https://reactnative.dev/docs/set-up-your-environment) |
| JDK | `java -version` | JDK 17 (same source) |
| Xcode | `xcodebuild -version` | Recent enough for the project (Expo SDK 58: Xcode 26.4+; https://docs.expo.dev/versions/latest/) |
| Single package manager | Lockfiles present at the root | Exactly one lockfile |
| Duplicate React / RN | `npm ls react react-native` (or `yarn why`, `pnpm why`) | One copy of each |
| Resolved versions | `node_modules/react-native/package.json` `version` | Matches `package.json` and the Expo SDK |
| Git state of native dirs | `git status ios android` | Know whether native changes are uncommitted before regenerating anything |

## 2. Metro and the JS bundle

**Symptoms:** stale code after edits or after switching branches; "unable to resolve module" style errors for a module that exists; changes to Babel config or env vars not taking effect; red screen pointing at an old line.

**Steps:**
1. Restart Metro with a clean cache: `npx expo start --clear` (Expo) or `npm start -- --reset-cache` (bare). Source: https://docs.expo.dev/troubleshooting/clear-cache-macos-linux/
2. If still stale, the full sequence from the Expo cache guide (same source):
   - `rm -rf node_modules` then reinstall (`npm install` / `yarn`; prefer `npm ci` with a lockfile)
   - `npm cache clean --force` or `yarn cache clean`
   - `watchman watch-del-all`
   - `rm -fr $TMPDIR/haste-map-*` and `rm -rf $TMPDIR/metro-cache`
   - start Metro with `--clear` / `--reset-cache`
3. Monorepo: check `metro.config.js` (`watchFolders`, resolver settings) and that the app resolves a single React/React Native copy.
4. Env changes (`EXPO_PUBLIC_*`, `.env*`) are inlined at bundle time: restart Metro with cache cleared.
5. Device cannot reach Metro: same network, correct host, port not blocked; on Android emulators/devices check port forwarding (`adb reverse` for USB devices).

## 3. iOS: CocoaPods and Xcode

**Symptoms:** build fails after adding a native library or switching branches; missing generated headers or Codegen output; Pods out of sync with `Podfile.lock`; Xcode opens the `.xcodeproj` instead of the workspace.

**Steps:**
1. Open and build `ios/<App>.xcworkspace`, not the `.xcodeproj` (CocoaPods setups).
2. Reinstall pods with the locked versions: `cd ios && bundle install && bundle exec pod install` (bare; https://reactnative.dev/docs/getting-started-without-a-framework) or `npx pod-install` (Expo).
3. Codegen on iOS runs during `pod install`; read its log for spec errors. https://reactnative.dev/docs/turbo-native-modules-introduction
4. Clear Xcode DerivedData for the project (Xcode → Settings → Locations, or delete the project's folder under `~/Library/Developer/Xcode/DerivedData/`), then rebuild.
5. Delete `ios/Pods` and reinstall if pods are corrupted (generated folder; `Podfile.lock` stays).
6. Do **not** run `pod update` / `pod repo update` to fix a build without approval (dependency change; guarded).
7. Ruby/CocoaPods version: use the project's `Gemfile` via `bundle exec`.
8. SPM experiment (`npx react-native spm`, 0.88) is opt-in; if the project has adopted it, troubleshoot package resolution in Xcode instead. https://reactnative.dev/blog/2026/10/19/react-native-0.88
9. Xcode 27 / iOS 27 SDK: app fails to launch without UIScene lifecycle; adopt `SceneDelegate` (0.88). Same source.

Delegate persistent Xcode/signing failures to `mobile:ios-specialist` with the exact log.

## 4. Android: Gradle

**Symptoms:** Gradle sync or build failure after dependency changes; wrong JDK; out of memory during build; release build missing the JS bundle; R8 errors in release only.

**Steps:**
1. Confirm JDK 17 is the one Gradle uses (`./gradlew -version` from `android/`).
2. `cd android && ./gradlew clean`, then rebuild. Stop daemons with `./gradlew --stop` if they hold stale state.
3. Read the first `What went wrong` block and the failing task name; re-run with `--stacktrace` (or `--info`) for detail.
4. Release build has no JS: check `gradle.properties` does not set `org.gradle.configureondemand=true`. https://reactnative.dev/docs/signed-apk-android
5. Release-only crashes or missing classes: R8/Proguard removed classes a native library needs. Add the library's documented keep rules to `android/app/proguard-rules.pro`. Same source.
6. SDK levels: compare `compileSdk`/`targetSdk`/`minSdk` with library requirements (Expo SDK 58: compileSdk 37, targetSdk 36).
7. Do not bump AGP, Gradle wrapper or Kotlin versions to "fix" a build without approval (safety rule 6).

Delegate persistent Gradle failures to `mobile:android-specialist`.

## 5. Codegen

**Symptoms:** native module or component is `null`/undefined at runtime; `getEnforcing` throws; generated interface missing; native class does not compile against the generated spec.

**Steps:**
1. Spec naming: modules use a `Native*` spec file and `codegenConfig.type: "modules"`; components use `*NativeComponent.ts` and `type: "components"`. https://reactnative.dev/docs/turbo-native-modules-introduction, https://reactnative.dev/docs/fabric-native-components-introduction
2. `codegenConfig.jsSrcsDir` points at the specs folder; `android.javaPackageName` matches the Kotlin/Java package; iOS `modulesProvider` / `componentProvider` maps JS names to the right classes.
3. Regenerate: Android `cd android && ./gradlew generateCodegenArtifactsFromSchema`; iOS `bundle exec pod install`. Read generator output for type errors.
4. Name consistency: the string in `TurboModuleRegistry.getEnforcing('<Name>')` / `codegenNativeComponent('<Name>')` must equal the native module/component name; prop names match exactly (case-sensitive).
5. Android registration: package added in `MainApplication.getPackages()`; module info marks `isTurboModule = true`.
6. Expo modules: check `expo-module.config.json` and rebuild the native app; Expo Go cannot load custom native code.

## 6. Native / JS version mismatch

**Symptoms:** app crashes on launch or reports a native module missing after a JS-only change; an OTA update breaks a build; a library works in one platform build but not another.

**Steps:**
1. A JS change that requires new native code needs a **new binary**, not just Metro reload or an OTA update. Rebuild with `npx expo run:*` / `npm run ios|android`.
2. Dev client / installed build older than the JS: reinstall the current development build.
3. Expo: run `npx expo-doctor`; versions not matching the SDK are the usual cause. Fixing them with `npx expo install --fix` needs approval.
4. OTA: compare the update's `runtimeVersion` with the installed binary's. Mismatched native code must ship as a store build.
5. Bare: `node_modules/react-native` version vs. native project files (compare with the Upgrade Helper diff for that version; https://react-native-community.github.io/upgrade-helper/).
6. CNG projects with stale native dirs: regenerate (`npx expo prebuild --clean`) only after confirming native dirs hold no hand-made changes, or with approval if they are committed.

## 7. Runtime crashes in release only

1. Reproduce with a local release build (`npm run android -- --mode="release"`, `npm run ios -- --mode="Release"`).
2. Symbolicate the JS stack with the matching source map: `npx metro-symbolicate <map> < stacktrace.txt`. https://reactnative.dev/docs/debugging-release-builds
3. Native stack: Xcode Organizer / device logs with dSYMs; `adb logcat` with the R8 mapping.
4. Common causes to check: R8 rules, missing env values in release config, code paths behind `__DEV__`, removed `console` calls that had side effects.

## 8. Debugging tools

- React Native DevTools: Console, Sources/breakpoints, Network (fetch, XHR, Image), Performance, Memory, React Components, Profiler. For native layers use Xcode and Android Studio. https://reactnative.dev/docs/react-native-devtools
- Native logs: Xcode console / Console.app; `adb logcat`.

## 9. Recording

- Record the failing command, error excerpt, cause and fix in the bug record (`specs/bugs/BUG-NNN-*.md`) or task evidence.
- If an environment problem blocks work, add a `BLK-NNN` entry in `tracking/BLOCKERS.md`.

## Sources

- https://docs.expo.dev/troubleshooting/clear-cache-macos-linux/
- https://reactnative.dev/docs/set-up-your-environment
- https://reactnative.dev/docs/getting-started-without-a-framework
- https://reactnative.dev/docs/turbo-native-modules-introduction
- https://reactnative.dev/docs/fabric-native-components-introduction
- https://reactnative.dev/docs/signed-apk-android
- https://reactnative.dev/docs/debugging-release-builds
- https://reactnative.dev/docs/react-native-devtools
- https://reactnative.dev/docs/upgrading
- https://reactnative.dev/blog/2026/10/19/react-native-0.88
- https://react-native-community.github.io/upgrade-helper/
- https://docs.expo.dev/versions/latest/
