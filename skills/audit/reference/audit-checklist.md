# Audit checklist

Read in order. For each item, record **evidence** (path, `file:line`, or command plus result). "Not present" is a valid finding.

## 1. Structure and stack
- Top-level tree (depth 2–3), monorepo or not, workspace tool (npm/yarn/pnpm workspaces, Nx, Turborepo, Melos).
- Package manifests and lockfiles: `package.json` + `package-lock.json`/`yarn.lock`/`pnpm-lock.yaml`; `Podfile` + `Podfile.lock`; `Package.swift`/`Package.resolved`; `build.gradle(.kts)`, `settings.gradle(.kts)`, `gradle/libs.versions.toml`, `gradle-wrapper.properties`; `pubspec.yaml` + `pubspec.lock`.
- Toolchain pins: `.nvmrc`, `.node-version`, `engines` in package.json, `.tool-versions`, `.xcode-version`, Gradle wrapper version, JDK in CI.

## 2. Platform-specific locations
| Platform | Look at |
|---|---|
| Capacitor | `capacitor.config.(ts|js|json)` (appId, webDir, server, plugins config, `allowNavigation`); `@capacitor/*` and community plugins in package.json; `ios/App/` (Xcode project, `App/Info.plist`, entitlements, Swift Package Manager package or `Podfile`); `android/app/` (`build.gradle`, `src/main/AndroidManifest.xml`, `res/xml/network_security_config.xml`); `android/variables.gradle` (SDK levels); web framework (React/Vite/etc.) and router |
| React Native | `package.json` (`react-native`, `expo`, navigation libs, state libs); `app.json`/`app.config.*` (Expo); `ios/` (Podfile, `Info.plist`, `AppDelegate`), `android/` (`app/build.gradle`, `gradle.properties` e.g. Hermes/New Architecture flags, Manifest); `metro.config.js`, `babel.config.js`; native modules (`ios/*.swift|*.m`, `android/**/*Module.kt|java`), TurboModules/Fabric codegen config |
| Native iOS | `*.xcodeproj` / `*.xcworkspace`, targets and schemes, deployment target, `Info.plist` (usage descriptions, ATS), `*.entitlements`, `PrivacyInfo.xcprivacy`, SPM/CocoaPods/Carthage, Swift version, SwiftUI vs UIKit, concurrency model, persistence (SwiftData/Core Data/GRDB/files), networking layer, test targets (XCTest/Swift Testing, XCUITest) |
| Native Android | `settings.gradle(.kts)`, module list, AGP/Kotlin versions, `compileSdk`/`minSdk`/`targetSdk`, build types and flavors, `AndroidManifest.xml` (permissions, exported components, deep links), Compose vs Views, DI (Hilt/Koin), Room/DataStore, networking (Retrofit/Ktor), R8 rules, test source sets |
| Flutter | `pubspec.yaml` (packages, SDK constraint), `lib/` structure, state management, routing, platform channels / Pigeon, `ios/Runner`, `android/app`, `analysis_options.yaml`, tests under `test/` and `integration_test/` |

## 3. Architecture
- Layering (UI / state / domain / data), feature-folder vs layer-folder, module boundaries, dependency direction.
- State management, navigation, data flow for auth, a main read path and a main write path.
- Offline and sync behaviour, caching, background work.

## 4. Integrations
- Backend: base URLs (no secrets), API style (REST/GraphQL/gRPC), generated clients, BaaS (Firebase, Supabase, Amplify…), auth provider and flow (OAuth/OIDC/PKCE, session storage).
- Third-party SDKs: analytics, crash reporting, push, payments, maps, ads. Note data each one may collect (needed later for App Privacy / Data safety).

## 5. Permissions and privacy
- iOS: every `NS*UsageDescription` key, entitlements, privacy manifest present or not.
- Android: every `<uses-permission>`, runtime permission requests in code, exported components.
- Map each permission to the code that uses it. Flag declared-but-unused and used-but-undeclared.

## 6. Security observations (baseline depth)
Per MASVS group, record what was checked. Typical first-pass checks: tokens in unencrypted storage; secrets committed in the repo or bundled into JS; ATS / cleartext exceptions; disabled certificate validation; WebView configuration (Capacitor: `server.url`, `allowNavigation`, `cleartext`, `androidScheme`); deep link handling and validation; debug flags and logging in release; dependency advisories (read-only audit command).

## 7. Quality and tests
- Test frameworks, locations, approximate counts, coverage config, E2E tooling (Detox, Maestro, Appium, Playwright for web layer, XCUITest, Espresso/Compose tests).
- Lint/format/typecheck configs and scripts.

## 8. Build, release and CI/CD
- Bundle ID / applicationId, version and build numbers and where they are set.
- Signing approach (manual, automatic, fastlane match, Play App Signing). **Describe the approach only. Never read out keys or passwords.**
- CI provider and workflows, build scripts, fastlane lanes, environment variable **names**, release branches/tags.
- Store presence if documented (do not log into consoles).

## 9. Technical debt signals
- Outdated or deprecated dependencies (compare with the adapter's current versions and official release pages, with dates).
- Deprecated platform APIs, duplicated code, very large files or modules, TODO/FIXME density, disabled tests, unhandled errors.

## 10. Existing documentation
- README, docs folders, ADRs, wiki links, `CLAUDE.md`, `AGENTS.md`, contributing guides. Link them instead of duplicating.
