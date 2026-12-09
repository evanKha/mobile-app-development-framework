# Capacitor adapter

Verified: 2026-12-09 against the sources listed in each section.

Tier 1 adapter. Covers Capacitor **9.x** (current major) with notes for projects still on **8.x**. A Capacitor app is a web app (any framework) running in a native WebView shell, with native iOS and Android host projects that the team owns and may customise. Load this file first, then only the topic files the task needs.

## Detection

Run `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .` first, then confirm by reading files. Never assume the web framework or the Capacitor major from one signal.

| Signal | Where | Meaning |
|---|---|---|
| `capacitor.config.ts`, `capacitor.config.js` or `capacitor.config.json` | repo root (or the web app package in a monorepo) | Primary signal. Capacitor app. Source: https://capacitorjs.com/docs/config |
| `@capacitor/core`, `@capacitor/cli` in `package.json` | dependencies / devDependencies | Capacitor present. The declared range is not the installed version: read `package-lock.json` / `yarn.lock` / `pnpm-lock.yaml` or `node_modules/@capacitor/core/package.json`. (Detection by `@capacitor/core` is an inference, not an official rule.) |
| `@capacitor/ios`, `@capacitor/android` | `package.json` | Which native platforms were added. |
| `ios/App/App.xcodeproj` | `ios/` | iOS host project present. |
| `ios/App/CapApp-SPM/` | `ios/App/` | iOS dependencies via Swift Package Manager. |
| `ios/App/Podfile`, `ios/App/App.xcworkspace` | `ios/App/` | iOS dependencies via CocoaPods. |
| `android/app/build.gradle`, `android/settings.gradle` | `android/` | Android host project present. |
| Extra `.swift` / `.kt` / `.java` files in `ios/App/App/` or `android/app/src/main/java/...` besides the template files | host projects | **Hybrid app with custom native code.** Also load `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/ADAPTER.md` and/or `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/ADAPTER.md` for that code. |
| `cordova-plugin-*` dependencies | `package.json` | Cordova compatibility layer in use. |

**Web framework layer.** Detect from `package.json`, do not assume:

| Dependency | Framework | Typical build output (`webDir`) — confirm in config |
|---|---|---|
| `@angular/core` | Angular | per `angular.json` `outputPath` |
| `react`, `react-dom` (plus `vite`, `next`, `react-scripts`...) | React | per bundler config |
| `vue` | Vue | per bundler config |
| `@ionic/angular`, `@ionic/react`, `@ionic/vue` | Ionic Framework UI on top of the above | same as underlying framework |
| `svelte`, `solid-js`, others | other | per bundler config |

`webDir` in the Capacitor config **must** match the real build output directory. A mismatch is the most common reason native builds show stale or empty content.

**Capacitor major.** Read the resolved `@capacitor/core` version. 9.x uses the values in the next section. 8.x uses the "v8" column. Anything older than 8 is out of the verified range: report it and point to `/mobile:migrate`.

## Verified versions and requirements

| Item | Capacitor 9 | Capacitor 8 | Source |
|---|---|---|---|
| Current stable | 9.1.1 (7 Dec 2026); 9.0.0 released 30 Nov 2026 | — | https://github.com/ionic-team/capacitor/releases |
| Node.js | 24+ | 22+ | https://capacitorjs.com/docs/updating/9-0, https://capacitorjs.com/docs/updating/8-0 |
| Xcode | 27+ | 26.0+ | same |
| Android Studio | 2026.1.4+ | Otter 2025.2.1+ | same |
| iOS deployment target | 16.0 | 15.0 | same |
| Android minSdk | 26 | 24 | same |
| Android compileSdk / targetSdk | 37 / 37 (AGP 9 can infer targetSdk from compileSdk) | 36 / 36 | same |
| AGP / Gradle wrapper (as given in the upgrade guide) | 9.4.1 / 9.8.2 | 8.13.0 / 8.14.3 | same |
| iOS dependency manager default | SPM (builds Capacitor from source in `node_modules/@capacitor/ios`) | SPM for new projects | same |

All rows verified 2026-12-09. Store-side requirements (Google Play target API, App Store Connect Xcode/SDK minimum) are separate from Capacitor's minimums and are listed in `${CLAUDE_PLUGIN_ROOT}/docs/research/mobile-platform-research.md`. Re-verify every row before a real release.

**CocoaPods.** CocoaPods is opt-in since v8. The 9.0 upgrade guide says CocoaPods Trunk is expected to become read-only on **2 Dec 2026** and suggests migrating to SPM (https://capacitorjs.com/docs/updating/9-0, verified 2026-12-09). See [upgrades.md](upgrades.md) for the migration procedure.

## Toolchain and commands

CLI syntax verified at https://capacitorjs.com/docs/cli and the per-command pages on 2026-12-09. Run commands from the directory that holds `capacitor.config.*`.

| Purpose | Command | Notes (approval needed? modifies files?) |
|---|---|---|
| Install exact locked deps | `npm ci` (or `yarn install --frozen-lockfile` / `pnpm install --frozen-lockfile`, matching the lockfile present) | No approval. Writes `node_modules/` only. Use the package manager whose lockfile exists. |
| Build web assets | the project's script, e.g. `npm run build` | No approval. Writes `webDir`. Read `package.json` scripts first. |
| Copy web build + config into native projects | `npx cap copy [ios\|android]` | No approval. Overwrites generated copies inside `ios/` and `android/`. |
| Copy + update native dependencies | `npx cap sync [ios\|android]` | No approval for an existing dependency set. Updates `CapApp-SPM/Package.swift` or runs CocoaPods, and Android Gradle plugin includes. Options: `--deployment` (CocoaPods), `--inline` (inline JS source maps). |
| Open native IDE | `npx cap open ios` / `npx cap open android` | No approval. |
| List run targets | `npx cap run ios --list` / `npx cap run android --list` | Read-only. |
| Build, sync and run on a device/simulator | `npx cap run <ios\|android> --target <id>` | No approval. `--no-sync` skips sync. Also `--target-name`, `--scheme`, `--configuration`, `--flavor`. |
| Live reload (v9) | `npx cap run <ios\|android> --url http://<LAN-IP>:<port>` | No approval. Overrides `server.url` for this run only. Replaces v8 `-l/--live-reload`, `--host`, `--port`, `--https`. See [performance.md](performance.md) and [troubleshooting.md](troubleshooting.md). |
| List installed plugins | `npx cap ls [ios\|android]` | Read-only. |
| Diagnose installation | `npx cap doctor` | Read-only. Listed in the CLI reference (no separate page): use its output, do not assume what it checks. |
| Build native release | `npx cap build <ios\|android> [options]` | **Approval required** when it signs (keystore / Xcode signing options). Never pass passwords on the command line or in committed config; see [build-release.md](build-release.md). |
| Add a native platform | `npx cap add ios` / `npx cap add android` | Creates a host project. **Approval required** if a folder already exists. `--packagemanager CocoaPods` keeps CocoaPods (v8+). |
| Add an official plugin | `npm install @capacitor/<plugin>` then `npx cap sync` | **Approval required** (dependency add, safety rule 6). Guard hook asks. |
| Upgrade Capacitor major | `npm i -D @capacitor/cli@latest`, `npx cap migrate`, `npx cap sync` | **Approval required** (gate GM, safety rule 6). See [upgrades.md](upgrades.md). |
| CocoaPods to SPM | `npx cap spm-migration-assistant` | **Approval required** (restructures the iOS project; GM). Back up on a branch first. |
| Android unit / instrumented tests | `cd android && ./gradlew test` / `./gradlew connectedAndroidTest` | No approval. Needs JDK and SDK. |
| iOS tests | `xcodebuild test -project ios/App/App.xcodeproj -scheme App -destination '<dest>'` (use `-workspace ios/App/App.xcworkspace` for CocoaPods) | No approval. |

## Project structure

Typical layout from the Capacitor templates. Confirm against the repo; teams customise host projects.

```
<repo>/
├── capacitor.config.ts|js|json   # appId, appName, webDir, server, plugins, ios, android
├── package.json, <lockfile>
├── src/                          # web app source (framework-specific)
├── <webDir>/                     # web build output (generated, usually git-ignored)
├── ios/App/
│   ├── App.xcodeproj             # (+ App.xcworkspace and Podfile when on CocoaPods)
│   ├── CapApp-SPM/               # SPM package managed by the CLI. Do not edit by hand.
│   └── App/
│       ├── Info.plist            # usage strings, URL types, config keys
│       ├── AppDelegate.swift     # v9: NSObject delegate; v8: @main UIKit delegate
│       ├── App.swift, CapacitorView.swift   # v9 SwiftUI entry point (from the 9.0 template)
│       ├── public/               # copied web assets (generated by cap copy/sync)
│       └── capacitor.config.json # copied config (generated)
└── android/
    ├── settings.gradle, build.gradle, gradle.properties
    ├── variables.gradle          # SDK and library versions in template projects (confirm)
    └── app/
        ├── build.gradle          # applicationId, versionCode, versionName, buildTypes, signing
        └── src/main/
            ├── AndroidManifest.xml
            ├── java/<package>/MainActivity.(java|kt)   # extends BridgeActivity
            ├── assets/public/    # copied web assets (generated)
            └── res/values/strings.xml   # app_name, custom_url_scheme
```

Sources: https://capacitorjs.com/docs/ios/configuration, https://capacitorjs.com/docs/android/configuration, https://capacitorjs.com/docs/ios/spm, https://capacitorjs.com/docs/updating/9-0 (verified 2026-12-09). The `public/` and copied-config locations are the template defaults (Assumption: confirm in the repo).

## Conventions

- **Source of truth.** Edit web code under the web source tree and native code in `ios/` and `android/`. Never edit generated copies (`ios/App/App/public`, `android/app/src/main/assets/public`, copied `capacitor.config.json`, `CapApp-SPM`): the next `cap copy`/`cap sync` overwrites them.
- **Build order.** Web build, then `npx cap sync` (after dependency changes) or `npx cap copy` (web-only changes), then native build. Do this in that order before any native test, archive or bundle.
- **Commit native host projects.** `ios/` and `android/` are source code in a Capacitor project, not build output. Review diffs to them like any other code.
- **Plugins.** Prefer official `@capacitor/*` plugins. Any other plugin is **community / third-party**: record the maintainer, licence, last release and platform support in `docs/audit/DEPENDENCIES.md` before proposing it, and do not cite versions you have not verified.
- **Platform checks in web code.** Use `Capacitor.isNativePlatform()` / `Capacitor.getPlatform()` from `@capacitor/core` and keep the check at a single adapter boundary, not scattered through UI code.
- **Config.** Prefer `capacitor.config.ts` for environment switching (see [build-release.md](build-release.md)). `server.url`, `server.cleartext`, `server.allowNavigation` and `android.allowMixedContent` are marked "not intended for use in production" in the config reference.
- **Secrets.** Never in web code, `capacitor.config.*` or committed env files. Never in `@capacitor/preferences` (unencrypted). See [security.md](security.md).
- **Delegation.** Web-layer work: `mobile:mobile-developer`. Swift/Xcode/entitlements/signing approach: `mobile:ios-specialist`. Gradle/manifest/Kotlin/Java: `mobile:android-specialist`. MASVS review: `mobile:security-reviewer`. Release builds: `mobile:release-manager` via `/mobile:release`.

## Topic files

| File | Read when |
|---|---|
| [architecture.md](architecture.md) | Designing or reviewing app structure, storage, navigation, deep links, lifecycle |
| [native-integration.md](native-integration.md) | Using official plugins, writing a local plugin, permissions |
| [testing.md](testing.md) | Writing or running tests, choosing what needs a real device |
| [security.md](security.md) | Security review, auth/token storage, WebView hardening, release hardening |
| [performance.md](performance.md) | Startup, bundle size, scrolling, memory, profiling |
| [build-release.md](build-release.md) | Versioning, release builds, signing approach, CI, environments |
| [upgrades.md](upgrades.md) | Major-version upgrades, v8 to v9, CocoaPods to SPM, plugin alignment |
| [troubleshooting.md](troubleshooting.md) | Build, sync, SPM, Gradle, WebView, CORS, live-reload failures |

## Known pitfalls

1. Native app shows old UI: the web build was not rebuilt or `cap copy`/`sync` was skipped, or `webDir` points at the wrong folder.
2. `server.url` left in a committed config ships a build that loads a dev server (blank screen in production, or worse, remote code). Never commit it; pass `--url` on the command line instead.
3. Tokens stored in `@capacitor/preferences` or `localStorage`. Both are unencrypted. Use Keychain/Keystore (see [security.md](security.md)).
4. v9 SPM projects must run `npm install` then `npx cap sync ios` before Xcode can resolve packages, because Capacitor now builds from `node_modules/@capacitor/ios`.
5. v9 Android release builds enable R8 by default. Test the **release** build on a device; a debug build does not exercise shrinking.
6. v9 Android: `plugins.SystemBars.insetsHandling` default changed to `'native'`, which no longer injects `--safe-area-inset-*` CSS variables. Layouts that relied on them break unless set to `'css'`.
7. v9 iOS: deep links route through SwiftUI `.onOpenURL` / `.onContinueUserActivity`. Implementing `scene(_:openURLContexts:)` or `scene(_:continue:)` in a scene delegate blocks them.
8. Android hardware back closes the app if no `backButton` handling exists (Ionic handles it; plain React/Vue/Angular apps must).
9. Custom native code inside host projects is lost or conflicts during `npx cap migrate` when it diverges from the template. Review the diff on a branch.
10. Apple requires a privacy manifest for apps using required-reason APIs; `@capacitor/preferences` and `@capacitor/filesystem` are named as plugins that may need one (https://capacitorjs.com/docs/ios/privacy-manifest).

## Unverified

- Exact checks performed by `npx cap doctor` (no command page in the current docs).
- Whether `android/variables.gradle` is still generated by the 9.x template. The 9.0 guide tells you to declare version variables at the top of `app/build.gradle`; read the repo instead of assuming.
- Where a v9 SwiftUI-entry project should substitute a custom `CAPBridgeViewController` subclass (for local plugin registration). Inferred: `CapacitorView.swift`. Confirm against the project and the docs before changing it.
- `@capacitor/core` as an official detection marker (inferred).
- Any Capacitor 10 timeline.
