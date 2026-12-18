# React Native: adapter

Verified: 2026-12-09 against the sources listed in each section.

Tier 1 adapter. Covers React Native **0.88** apps built either with **Expo (SDK 58)** or as bare / community CLI projects. Load this file first, then only the topic files the task needs (see "Topic files").

Fact labels follow `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`. Commands that change dependencies, signing material, native projects or users' devices follow `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md` and `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`.

## Detection

Run `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target <app dir>` or read `.mobile-framework/config` (`platforms=`). The script reports `react-native` when `package.json` at the target root declares `react-native` in `dependencies` or `devDependencies`, and adds an `expo` evidence line when `expo` is declared. Then refine by hand:

| Question | Signal | Label |
|---|---|---|
| Is it React Native? | `react-native` in `package.json` dependencies | Verified rule of the framework script |
| Is it Expo? | `expo` in dependencies, **and/or** `app.json` with a top-level `expo` key, or `app.config.js` / `app.config.ts` exporting an `expo` config | **Heuristic.** There is no official single rule (research doc §9). Report it as "Expo (heuristic: <signals found>)" |
| Bare project that uses Expo modules? | `expo` dependency present, committed `ios/` and `android/` with hand-edited native code, no reliance on prebuild | Heuristic. Treat as bare for native work, Expo for module APIs |
| CNG (Continuous Native Generation)? | `ios/` and `android/` absent, or listed in `.gitignore`; native changes live in app config and config plugins | Verified indicators (docs.expo.dev CNG page). Not a single definitive test |
| Prebuilt but committed? | `ios/` and `android/` committed to git in an Expo project | Native dirs are now source. `npx expo prebuild` would overwrite them: approval required |
| Navigation library | `expo-router` dependency and `"main": "expo-router/entry"` in `package.json` → Expo Router; `@react-navigation/*` dependencies → React Navigation | Verified for Expo Router entry point |
| TypeScript | `tsconfig.json`, `.ts`/`.tsx` sources, `typescript` dev dependency | Direct evidence |
| Package manager | `package-lock.json` → npm, `yarn.lock` → Yarn, `pnpm-lock.yaml` → pnpm, `bun.lock`/`bun.lockb` → Bun | Use the one the lockfile says. Never mix |
| Monorepo | Root `package.json` with `workspaces`, `pnpm-workspace.yaml`, or tools such as Nx/Turborepo; app under `apps/<name>/` | Run the detector with `--target <app dir>`; the script only reads the target root's `package.json` |

Record findings in the project's `docs/architecture/TECHNICAL-STACK.md` with the evidence file paths.

Also check the declared versions: `react-native`, `react`, `expo` in `package.json` (declared ranges, then the resolved versions in the lockfile or `node_modules/<pkg>/package.json`).

## Verified versions and requirements

| Fact | Source (verified 2026-12-09) |
|---|---|
| Current stable React Native **0.88** (19 Oct 2026), React **19.3.0**, aligned with Expo SDK 58. Hermes **260318099.0.4**, Metro **0.87** (min 0.87.1) | https://reactnative.dev/blog/2026/10/19/react-native-0.88 |
| 0.88 has no user-facing breaking changes from 0.87. Adds iOS `SceneDelegate` support, needed for apps built with the iOS 27 SDK / Xcode 27 (single scene only, keep `UIApplicationSupportsMultipleScenes` = `false`) | https://reactnative.dev/blog/2026/10/19/react-native-0.88 |
| iOS dependencies: **CocoaPods fully supported in 0.88**; SPM experimental (opt-in, `npx react-native spm`). Plan stated in the post: SPM becomes the default in 0.89 with a CocoaPods opt-out; CocoaPods to be removed in a later release | https://reactnative.dev/blog/2026/10/19/react-native-0.88 |
| New Architecture is the **only** architecture since 0.82. `newArchEnabled=false` / `RCT_NEW_ARCH_ENABLED=0` are ignored. 0.81 / Expo SDK 54 were the last to allow the Legacy Architecture. Interop layers remain | https://reactnative.dev/blog/2025/10/08/react-native-0.82 |
| Hermes is the default engine; Hermes V1 default since 0.84. JavaScriptCore is available only via the community package | https://reactnative.dev/docs/hermes |
| Environment: Node **22.11.0+**, **JDK 17**, Android SDK Platform 35, Build-Tools 36.0.0, "latest" Xcode | https://reactnative.dev/docs/set-up-your-environment |
| Expo SDK 58 (RN 0.88) minimums: **iOS 16.4+**, **Xcode 26.4+**, **Android 7+**, **compileSdk 37**, **targetSdk 36** | https://docs.expo.dev/versions/latest/ |
| Google Play: from 31 Aug 2026 new apps and updates must target **API 36** | https://developer.android.com/google/play/requirements/target-sdk |
| App Store Connect: since 28 Apr 2026 uploads must be built with **Xcode 26+ / iOS 26 SDK** | https://developer.apple.com/news/upcoming-requirements/ |
| reactnative.dev recommends starting new apps with a framework (Expo, `npx create-expo-app@latest`) | https://reactnative.dev/docs/environment-setup |

Bare React Native 0.88 minimum iOS / Android versions are **Unverified** (see "Unverified"). Use the Expo SDK 58 figures only as a proxy and label them so.

## Toolchain and commands

Use the package manager from the lockfile. `npm` is shown; substitute `yarn` / `pnpm` / `bun` equivalents.

| Purpose | Command | Notes (approval needed? modifies files?) |
|---|---|---|
| Install locked dependencies | `npm ci` (npm) / `yarn install --frozen-lockfile` or `yarn install --immutable` (Yarn version dependent) / `pnpm install --frozen-lockfile` | No approval. Writes `node_modules/` only. A plain `npm install <pkg>` adds a dependency: **approval (safety rule 6)** |
| Start dev server (Expo) | `npx expo start` | No approval. Clear cache: `npx expo start --clear` |
| Start Metro (bare) | `npm start` (script runs the community CLI) | No approval. Reset cache: `npm start -- --reset-cache` |
| Run on device/simulator (Expo) | `npx expo run:ios`, `npx expo run:android` | Builds natively. If native dirs are missing it runs prebuild once for that platform (generates `ios/` / `android/`) |
| Run (bare) | `npm run ios`, `npm run android` | Scripts call the community CLI. Release mode: `npm run android -- --mode="release"`, `npm run ios -- --mode="Release"` |
| Generate native projects (Expo) | `npx expo prebuild` (`--platform ios|android`, `--clean`) | **Modifies `ios/`, `android/`, and `package.json` scripts/dependencies.** `--clean` deletes native dirs first. **Approval required when native dirs are committed** (safety rule 8) |
| Health check (Expo) | `npx expo-doctor` | Read-only diagnostics. Run before builds and after upgrades |
| Align Expo package versions | `npx expo install --fix` | **Approval (safety rule 6)**, guarded by `guard.sh` |
| Add an Expo-compatible package | `npx expo install <pkg>` | **Approval (safety rule 6)**, guarded |
| iOS pods (bare / prebuilt) | `cd ios && bundle install && bundle exec pod install` | Writes `Pods/`, may change `Podfile.lock`; also runs Codegen. Review the lockfile diff. `pod update` is guarded (approval) |
| Pods (Expo helper) | `npx pod-install` | Same effect as `pod install` in `ios/` |
| Android Codegen only | `cd android && ./gradlew generateCodegenArtifactsFromSchema` | No approval. Generated sources under build dirs |
| Android release bundle (bare) | `npx react-native build-android --mode=release` or `cd android && ./gradlew bundleRelease` | Needs signing config. Output `android/app/build/outputs/bundle/release/app-release.aab` |
| Cloud build (EAS) | `eas build --platform ios|android|all` (`--profile <name>`) | Uses Expo account and EAS credentials. Ask before first run (account, cost, credential creation are user decisions) |
| Store submission (EAS) | `eas submit` | **Gate G7.** Guarded. Only via `/mobile:deploy` |
| OTA update (EAS) | `eas update`, `eas update:edit`, `eas update:rollback` | **Gate G8** (ships JS to users). Guarded. Only via `/mobile:deploy ota` |
| Type check / lint / tests | `npx tsc --noEmit`, `npx eslint .`, `npx jest` (or the `package.json` scripts) | No approval. Prefer the project's own scripts |

Details: build commands in [build-release.md](build-release.md), test commands in [testing.md](testing.md), cache and native cleanup in [troubleshooting.md](troubleshooting.md).

## Project structure

Typical layouts (inspect, do not assume):

```
<app>/
├── package.json             # react-native, react, expo?, scripts, "main", codegenConfig?
├── app.json | app.config.ts # Expo app config (name, slug, version, ios.*, android.*, plugins, scheme)
├── eas.json                 # EAS build/submit/update profiles (Expo with EAS)
├── metro.config.js          # Metro bundler config (monorepo watchFolders, resolver)
├── babel.config.js          # Babel presets/plugins
├── index.js | index.ts      # bare entry (AppRegistry.registerComponent)
├── app/ | src/app/          # Expo Router file-based routes (_layout.tsx)
├── src/                     # app code (screens, components, state, services)
├── specs/                   # Codegen specs: Native*.ts (modules), *NativeComponent.ts (components)
├── modules/                 # local Expo modules (create-expo-module --local)
├── ios/                     # Xcode workspace, Podfile, AppDelegate / SceneDelegate, Info.plist, PrivacyInfo.xcprivacy
├── android/                 # Gradle project, app/build.gradle, gradle.properties, AndroidManifest.xml, proguard-rules.pro
└── __tests__/ | e2e/ | .maestro/  # unit and end-to-end tests
```

In CNG projects `ios/` and `android/` are generated output. Changes go into app config and config plugins, never into the generated files.

## Conventions

- **Source of truth for native config:** CNG → `app.json`/`app.config.*` and config plugins. Bare or committed native dirs → the native files themselves. State which one applies before any native change.
- **One package manager**, matching the lockfile. Commit lockfiles.
- **Expo packages are installed with `npx expo install`** so versions match the SDK (approval needed as a dependency change).
- **TypeScript strict mode** where the project already uses TS. Type Codegen specs; Codegen reads them.
- **No secrets in JS.** `EXPO_PUBLIC_*` and `react-native-config` / `react-native-dotenv` values are inlined into the bundle. See [security.md](security.md).
- **Tokens only in secure storage** (`expo-secure-store` or `react-native-keychain`), never in AsyncStorage.
- **New Architecture only:** new native code is a Turbo Native Module, Fabric component, or Expo module. See [native-integration.md](native-integration.md).
- **Release testing on release builds.** Dev mode is slower and has the dev menu.
- Delegate iOS host project work to `mobile:ios-specialist`, Android host work to `mobile:android-specialist`, security review to `mobile:security-reviewer`, releases to `mobile:release-manager`.

## Topic files

| File | Load when |
|---|---|
| [architecture.md](architecture.md) | Designing or reviewing app structure: navigation, state, data, storage, offline, deep links, config |
| [native-integration.md](native-integration.md) | Adding or changing native code, Codegen, Expo modules, permissions, config plugins |
| [testing.md](testing.md) | Writing or running unit, component, e2e, native tests; planning a device matrix |
| [security.md](security.md) | Security review or any code touching storage, network, auth, deep links, WebViews, OTA |
| [performance.md](performance.md) | Startup, lists, re-renders, animations, profiling |
| [build-release.md](build-release.md) | Versioning, release builds, signing, source maps, EAS |
| [upgrades.md](upgrades.md) | React Native or Expo SDK upgrades, library compatibility |
| [troubleshooting.md](troubleshooting.md) | Build, Metro, pods, Gradle, Codegen or version-mismatch failures |

## Known pitfalls

- Running `npx expo prebuild --clean` in a project whose `ios/`/`android/` hold hand-written changes deletes them. Check git status of native dirs first.
- Treating "Expo" as "managed, no native code". Many Expo projects have committed native dirs, custom config plugins and local modules.
- Expo Go cannot load custom native code. Custom native modules need a development build (`expo-dev-client`).
- Editing generated native files in a CNG project. Lost on next prebuild.
- `org.gradle.configureondemand=true` in `gradle.properties` makes release builds skip bundling JS and assets (reactnative.dev signed-apk page).
- iOS source maps are off by default; without them Hermes crash stacks cannot be symbolicated. See [build-release.md](build-release.md).
- Libraries that still depend on Legacy Architecture internals may only work through the interop layer, or not at all. Check before adding or upgrading. See [upgrades.md](upgrades.md).
- Apps built with Xcode 27 / iOS 27 SDK need the UIScene lifecycle (`SceneDelegate`, RN 0.88) or fail to launch.
- `react-native-config` and `EXPO_PUBLIC_*` values are plain text in the shipped app.
- Mixing package managers creates duplicate React / React Native copies and hard-to-read Metro errors.

## Unverified

- Bare React Native 0.88 minimum iOS deployment target and Android `minSdk`. Read `ios/Podfile` (`platform :ios`) and `android/build.gradle` / `gradle.properties` in the project and report what is declared.
- Official rule for distinguishing Expo from bare React Native (heuristics only).
- Gradle / Podfile keys for switching JS engines (`hermesEnabled`, `:hermes_enabled`) in 0.88; the Hermes doc points to the community JavaScriptCore repo instead.
- `eas build --local` behaviour and flags (not on the page read). Check https://docs.expo.dev before using.
- Detox and Maestro CLI command syntax (their overview pages did not show it). Check their current docs before writing commands into the project.
- Exact package name of Async Storage (`@react-native-async-storage/async-storage` is the commonly used community package; verify in its docs before adding).
