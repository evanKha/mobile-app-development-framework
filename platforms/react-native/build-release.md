# React Native: build and release

Verified: 2026-12-09 against the sources listed in each section.

Versioning, release builds, signing approach and crash-symbolication for React Native 0.88 apps (Expo and bare). Store submission, TestFlight/Play tracks and rollout are **not** done here: use `/mobile:release` (readiness, gate G6) and `/mobile:deploy` (submission and rollout, gates G7/G8), delegated to `mobile:release-manager`.

## 1. Decide the build path

| Project | Build path | Native config source of truth |
|---|---|---|
| Expo with CNG (no committed native dirs) | EAS Build (`eas build`) or local `npx expo prebuild` + native tools in a throwaway checkout | `app.json` / `app.config.*`, config plugins, `eas.json` |
| Expo with committed `ios/`/`android/` | EAS Build (does not run prebuild when native dirs exist) or local Xcode/Gradle | Native files; app config only for what Expo reads at runtime |
| Bare / community CLI | Local Xcode archive and Gradle, or CI | Native files |

EAS Build runs prebuild only when native directories are absent; when they exist it builds them as they are. Source: https://docs.expo.dev/workflow/continuous-native-generation/

## 2. Versioning

Two numbers per platform: a user-facing version and a strictly increasing build number.

| Field | Expo app config | Bare native file |
|---|---|---|
| User-facing version | `version` (maps to Android `versionName`, iOS `CFBundleShortVersionString`) | Android `versionName` in `android/app/build.gradle`; iOS `MARKETING_VERSION` / `CFBundleShortVersionString` |
| Android build number | `android.versionCode` | `versionCode` in `android/app/build.gradle` |
| iOS build number | `ios.buildNumber` | `CURRENT_PROJECT_VERSION` / `CFBundleVersion` |

Facts (https://docs.expo.dev/build-reference/app-versions/, verified 2026-12-09):
- `eas.json` `cli.appVersionSource`: `remote` (EAS servers store build numbers; recommended since EAS CLI 12.0.0; use `"autoIncrement": true` on the production profile) or `local` (EAS reads values from the project and does not write them; commit increments yourself).
- `eas build:version:set` syncs an existing version to EAS; `eas build:version:sync` pulls remote versions into the local project for Xcode/Android Studio builds.
- In bare projects, native values take precedence over app config; with `remote`, the native project is the source of truth and app config build numbers are ignored. `autoIncrement` does not change `version`.

Android `versionCode` must be a positive, strictly increasing integer, maximum 2100000000, never reused (https://developer.android.com/studio/publish/versioning). Use SemVer for the user-facing version and record it in `CHANGELOG.md`.

Before a release, confirm the same version string is used in app config, native files (if committed), `CHANGELOG.md` and `tracking/RELEASE-STATUS.md`.

## 3. Release builds — Expo / EAS

Source: https://docs.expo.dev/build/setup/ (verified 2026-12-09)

| Step | Command | Notes |
|---|---|---|
| CLI | `npx eas-cli@latest <command>` or global `eas-cli` | Installing globally is a tool install: ask first |
| Account | `eas login`, `eas whoami` | User signs in; never type their password |
| Configure | `eas build:configure` | Creates/updates `eas.json`. Review the diff |
| Build | `eas build --platform android|ios|all --profile <profile>` | Optional `--message "<note>"`. Profiles are defined in `eas.json` (names vary by project) |
| Health check first | `npx expo-doctor` | Fix reported issues before spending a cloud build |

Ask before the first EAS build in a project: it uses the user's Expo account, may incur cost, and may prompt to create credentials.

Unverified: local EAS builds (`--local`) were not covered on the page read; verify before use.

## 4. Release builds — bare (local)

**Android** (https://reactnative.dev/docs/signed-apk-android, verified 2026-12-09):
- Build AAB: `npx react-native build-android --mode=release` (runs Gradle `bundleRelease`) or `cd android && ./gradlew bundleRelease`.
- Output: `android/app/build/outputs/bundle/release/app-release.aab`.
- Test a release build on device: `npm run android -- --mode="release"` (requires release signing configured).
- `gradle.properties` must not contain `org.gradle.configureondemand=true`, or the release build skips bundling JS and assets.
- New Play apps publish as Android App Bundles (research doc §4).

**iOS** (https://reactnative.dev/docs/publishing-to-app-store, verified 2026-12-09):
- Release configuration disables the Dev Menu and bundles JS locally.
- Build: `npm run ios -- --mode="Release"` for a device/simulator release run.
- Archive in Xcode (Product → Archive, "Any iOS Device (arm64)") from `ios/<App>.xcworkspace`, or with `xcodebuild archive -workspace ios/<App>.xcworkspace -scheme <Scheme> -configuration Release -archivePath <path>.xcarchive` (delegate to `mobile:ios-specialist`). Exporting an IPA needs an `ExportOptions.plist` (guarded file; signing configuration).
- Uploads must be built with Xcode 26+ / iOS 26 SDK (since 28 Apr 2026; https://developer.apple.com/news/upcoming-requirements/). Apps built with Xcode 27 / iOS 27 SDK need the UIScene lifecycle (`SceneDelegate`, RN 0.88). https://reactnative.dev/blog/2026/10/19/react-native-0.88
- The upload/submit step itself belongs to `/mobile:deploy` (gate G7).

## 5. Signing approach

All signing operations are safety rule 2 (explicit approval for each action); `guard.sh` asks for `keytool`, keystore/`.p12`/`.p8` writes, `key.properties`, `ExportOptions.plist`.

- **Credentials stay outside the repo.** Keystores, `.p12`, `.p8`, provisioning profiles and passwords are never committed. reactnative.dev shows Gradle variables `MYAPP_UPLOAD_STORE_FILE`, `MYAPP_UPLOAD_KEY_ALIAS`, `MYAPP_UPLOAD_STORE_PASSWORD`, `MYAPP_UPLOAD_KEY_PASSWORD` and notes that putting them in `~/.gradle/gradle.properties` instead of `android/gradle.properties` keeps them out of git. The page places the keystore in `android/app/`; under this framework keep it outside the repository (or gitignored) and reference it by path. https://reactnative.dev/docs/signed-apk-android
- **Play App Signing:** Google Play signs the distributed app; the project holds an upload key. Configuring Play App Signing is required to distribute through Google Play, except for apps created before August 2021, which may continue distributing self-signed APKs; it must be configured before uploading an app bundle. https://developer.android.com/studio/publish/app-signing (verified 2026-12-09). Android signing details: [../android-native/build-release.md](../android-native/build-release.md).
- **EAS-managed credentials:** EAS CLI can generate an Android keystore ("stored securely on Expo servers") and create iOS distribution certificates and provisioning profiles after the user signs in to their Apple Developer account. Creating credentials is a signing action: ask first. https://docs.expo.dev/build/setup/
- **iOS:** automatic or manual signing in Xcode; team and bundle ID must match App Store Connect. Changing bundle ID / application ID is safety rule 3.
- **CI:** signing material comes from the CI secret store, referenced by name (e.g. "`ANDROID_UPLOAD_KEYSTORE` in CI secrets"). Never echo values in logs.

## 6. Hermes source maps and crash reporting

Release JS stacks from Hermes are minified (e.g. `p@1:13216107`) and need source maps to symbolicate. https://reactnative.dev/docs/debugging-release-builds (verified 2026-12-09):

- **Android:** source maps are enabled by default; to make sure, set `hermesFlags = ["-O", "-output-source-map"]` in the `react { }` block of `android/app/build.gradle`. Build output shows the map path (e.g. under `android/app/build/intermediates/sourcemaps/react/release/` or `android/app/build/generated/sourcemaps/react/release/`; check which exists).
- **iOS:** disabled by default; add `export SOURCEMAP_FILE="$(pwd)/../main.jsbundle.map"` to the "Bundle React Native code and images" build phase (above the other exports).
- **Symbolicate locally:** `npx metro-symbolicate <path-to-map> < stacktrace.txt`, or `adb logcat -d | npx metro-symbolicate <map>` on Android. Input must come from a pipe or file.
- The source map must come from the **exact commit** of the crashing build. Archive maps (and iOS dSYMs, Android native symbols / R8 mapping files) per build number in CI artifacts or upload them to the crash service.
- Crash SDKs (Sentry, Crashlytics, others) have their own upload steps; follow their current docs and do not upload maps containing secrets (there should be none; see [security.md](security.md)).
- For OTA updates, each update has its own bundle and source map; the crash service must receive maps per update.

## 7. Android shrinking

- `def enableProguardInReleaseBuilds = true` in `android/app/build.gradle` runs Proguard/R8 shrinking for release; native libraries may need rules in `android/app/proguard-rules.pro`; test thoroughly. https://reactnative.dev/docs/signed-apk-android
- Keep the R8 `mapping.txt` for each release to deobfuscate native Android crashes.

## 8. Release readiness checklist (input to `/mobile:release`, gate G6)

- [ ] Version and build numbers incremented and consistent.
- [ ] Release builds produced for both platforms; commands, exit codes and artifact paths recorded.
- [ ] Release build installed and smoke-tested on real devices; Dev Menu not reachable; Hermes in use.
- [ ] Source maps, dSYMs and R8 mapping archived for this build.
- [ ] Target SDK meets Play requirement (API 36 from 31 Aug 2026) and iOS build uses Xcode 26+ SDK.
- [ ] Privacy manifests, App Privacy and Data safety declarations reviewed (see [security.md](security.md)).
- [ ] `npx expo-doctor` clean (Expo).
- [ ] No signing material or secrets in the diff.
- [ ] OTA policy and `runtimeVersion` documented if `expo-updates` is used.
- [ ] `tracking/RELEASE-STATUS.md` updated.

## Sources

- https://docs.expo.dev/workflow/continuous-native-generation/
- https://docs.expo.dev/build-reference/app-versions/
- https://docs.expo.dev/build/setup/
- https://reactnative.dev/docs/signed-apk-android
- https://reactnative.dev/docs/publishing-to-app-store
- https://reactnative.dev/docs/debugging-release-builds
- https://reactnative.dev/blog/2026/10/19/react-native-0.88
- https://developer.android.com/studio/publish/versioning
- https://developer.android.com/studio/publish/app-signing
- https://developer.android.com/google/play/requirements/target-sdk
- https://developer.apple.com/news/upcoming-requirements/
