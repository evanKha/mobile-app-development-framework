# Capacitor: build and release

Verified: 2026-12-09 against the sources listed in each section.

How to produce versioned, signed release artifacts (iOS `.xcarchive`/`.ipa`, Android `.aab`) from a Capacitor project. Store submission, rollout and monitoring are **not** done here: they belong to `/mobile:release` (readiness, gate G6) and `/mobile:deploy` (submission and rollout, gates G7/G8), delegated to `mobile:release-manager`. Signing material is covered by safety rule 2: never create, modify, export or print it without explicit approval for that action (`${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`).

## Release pipeline at a glance

```
clean checkout of the release commit
→ npm ci                              (exact lockfile versions)
→ production web build                (e.g. npm run build -- with production env)
→ verify capacitor.config: no server.url / cleartext / debugging flags
→ npx cap sync                        (copy web build + config, update native deps)
→ bump versions (iOS + Android)        (if not already done in the release commit)
→ iOS: xcodebuild archive → -exportArchive    → .ipa
→ Android: ./gradlew bundleRelease            → .aab
→ record artifacts, checksums, versions in docs/release/ and tracking/RELEASE-STATUS.md
```

Always rebuild the web app and run `npx cap sync` immediately before the native release build. A native archive built on stale web assets is the most common Capacitor release defect.

## Versioning

Versions live in the native projects, not in `capacitor.config.*` or `package.json` (keeping `package.json` `version` in step is a team convention, not a Capacitor requirement).

| Platform | User-visible version | Build number | Where |
|---|---|---|---|
| iOS | `CFBundleShortVersionString` | `CFBundleVersion` | `ios/App/App/Info.plist`. In many templates these reference the Xcode build settings `$(MARKETING_VERSION)` and `$(CURRENT_PROJECT_VERSION)`; if so, change the build settings (Xcode → App target → General, or the values in `ios/App/App.xcodeproj/project.pbxproj`) rather than the plist. Read the plist first. |
| Android | `versionName` | `versionCode` | `defaultConfig` in `android/app/build.gradle` (https://capacitorjs.com/docs/android/configuration names this file for `applicationId`). |

Rules (Android facts from https://developer.android.com/studio/publish/versioning via the research doc, verified 2026-12-09):
- `versionCode` is a positive integer, strictly increasing, max 2100000000, never reusable.
- iOS build numbers must increase for each upload of the same version.
- Use the same semantic version on both platforms unless the project documents otherwise.
- Record the version bump in the release commit and in `CHANGELOG.md`.
- Changing `appId`/bundle identifier/`applicationId` is safety rule 3 (approval).

## iOS release build

Prerequisites: macOS with the Xcode version required by the Capacitor major (v9: Xcode 27+; v8: Xcode 26+) and by App Store Connect (Xcode 26+ with the iOS 26 SDK since 28 Apr 2026, per the research doc). Signing identity and provisioning are configured by the team; the agent does not create or change them.

```bash
npm ci && npm run build && npx cap sync ios

# SPM project (default since v8)
xcodebuild -project ios/App/App.xcodeproj -scheme App -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/ios/App.xcarchive archive

# CocoaPods project: use -workspace ios/App/App.xcworkspace instead of -project

xcodebuild -exportArchive -archivePath build/ios/App.xcarchive \
  -exportPath build/ios/export -exportOptionsPlist <path>/ExportOptions.plist
```

- `ExportOptions.plist` defines the export method, team and signing style. Writing or editing it is **guarded** (the plugin's guard hook asks; safety rule 2). Use an existing, reviewed file; propose changes as `ExportOptions.plist.proposed` for the user to apply.
- The `-scheme` must match `ios.scheme` in the Capacitor config if environments use separate schemes (https://capacitorjs.com/docs/guides/environment-specific-configurations).
- Alternative: `npx cap build ios` with `--scheme`, `--configuration`, `--xcode-team-id`, `--xcode-export-method` (default `app-store-connect`), `--xcode-signing-style` (`automatic` default / `manual`), `--xcode-signing-certificate`, `--xcode-provisioning-profile` (https://capacitorjs.com/docs/cli/commands/build). Same approval rules apply.
- Before archiving, confirm: Release configuration, `PrivacyInfo.xcprivacy` present and accurate (see [security.md](security.md)), usage strings for every permission, entitlements match the App ID capabilities, deployment target matches the Capacitor major.
- Uploading (`altool`, Transporter, fastlane `pilot`/`deliver`, Xcode Organizer) is **store submission**: gate G7 via `/mobile:deploy`. Never upload from this adapter's workflow.

## Android release build

Prerequisites: JDK and Android SDK matching the AGP in the project, compile/target SDK per the Capacitor major (v9: 37; v8: 36). Google Play's target API rule is separate (API 36 for new apps and updates from 31 Aug 2026, per the research doc).

```bash
npm ci && npm run build && npx cap sync android
cd android
./gradlew bundleRelease          # → .aab under app/build/outputs/ (locate it; do not assume the file name)
```

(`bundle<Variant>` task and output location: https://developer.android.com/build/building-cmdline. With product flavors the task is `bundle<Flavor>Release`.)

- **New apps must publish as Android App Bundles** (research doc). APKs (`assembleRelease`) are for side-loading/testing only.
- **R8 (v9).** R8 is enabled by default for release builds (`minifyEnabled true`; `proguard-android-optimize.txt` replaces `proguard-android.txt`) (https://capacitorjs.com/docs/updating/9-0). Smoke-test the release build on a device before handing it to QA. Keep `app/build/outputs/mapping/release/mapping.txt` with the release record for crash deobfuscation.
- Check that the release build type is not `debuggable` and `webContentsDebuggingEnabled` is not forced on.
- Alternative: `npx cap build android` with `--keystorepath`, `--keystorealias`, `--androidreleasetype AAB|APK`, `--signing-type apksigner|jarsigner`, `--flavor` (https://capacitorjs.com/docs/cli/commands/build). **Do not** pass `--keystorepass`/`--keystorealiaspass` on the command line (shell history, CI logs) and do not put `android.buildOptions.keystorePassword` in a committed config.

## Signing approach

**Android**
- Play App Signing: Google holds the **app signing key**; the team signs uploads with an **upload key**. Configuring Play App Signing is required for distribution through Google Play, except for apps created before August 2021 (https://developer.android.com/studio/publish/app-signing, verified 2026-12-09). If the upload key is lost or compromised, an upload key reset can be requested in Play Console.
- The upload keystore and its passwords stay **outside the repository**: a developer machine's secure location or the CI secret store. Gradle reads them from a git-ignored `keystore.properties`/`key.properties` or environment variables, as Android's guide recommends ("Remove signing information from your build files").
- Creating a keystore (`keytool`), editing `key.properties`/`keystore.properties`, or changing `signingConfigs` is safety rule 2: the guard hook asks, and the agent needs explicit approval for that specific action. Refer to secrets by name and location only (e.g. "`ANDROID_UPLOAD_KEYSTORE_PASSWORD` in the CI secret store").
- App Links: `assetlinks.json` must contain the SHA-256 of the key that signs installed builds (the Play app signing certificate for Play installs). The Play Console app signing page lists the fingerprints.
- More detail: `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md`.

**iOS**
- Prefer automatic signing for development; release signing (distribution certificate, App Store provisioning profile) is owned by the account holder or CI. The agent inspects (`Signing & Capabilities`, `CODE_SIGN_STYLE`, `DEVELOPMENT_TEAM` in the project) but does not create, rotate or export certificates/profiles, or run `fastlane match`, without approval.
- More detail: `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md`.

## Environment configurations

From https://capacitorjs.com/docs/guides/environment-specific-configurations (verified 2026-12-09):

- `capacitor.config.ts` switches on `process.env.NODE_ENV` (or another variable) and returns different `appId`, `ios.scheme`, `android.flavor`, plugin options.
- iOS: duplicate the App target/scheme (e.g. `App QA`) with its own bundle identifier, display name and Info.plist; set `ios.scheme`.
- Android: `flavorDimensions` and `productFlavors` (e.g. `dev`, `qa` with `applicationIdSuffix ".qa"`, `manifestPlaceholders` for the label); set `android.flavor`.
- Commands: `NODE_ENV=qa npx cap copy`, then `NODE_ENV=qa npx cap run ios|android`.
- The web app's own environment (API base URL etc.) comes from the bundler's env mechanism. Only **public** values belong there; everything in the web bundle is readable by users.
- Separate bundle IDs per environment so QA and production can be installed side by side and never share Keychain/storage.

## CI notes

- Pin Node to the major the Capacitor version requires (v9: 24+), and use `npm ci`.
- Order in CI: install → lint/typecheck/unit tests → production web build → `npx cap sync` → native build → artifact upload to CI storage (not to a store).
- v9 SPM builds Capacitor from source in `node_modules/@capacitor/ios`: `npm ci` and `npx cap sync ios` must run before `xcodebuild` resolves packages; the first build is slower (https://capacitorjs.com/docs/updating/9-0). Cache `node_modules` / npm cache and Gradle caches; cache SPM/DerivedData only if invalidated on Capacitor version change.
- CocoaPods projects: `npx cap sync ios --deployment` keeps `Podfile.lock` and runs `pod install --deployment` (https://capacitorjs.com/docs/cli/commands/sync). Plan the SPM migration (CocoaPods Trunk read-only from 2 Dec 2026; see [upgrades.md](upgrades.md)).
- Signing material is injected from the CI secret store at build time and removed afterwards. Never echo it. Configuring new CI secrets is an approval item.
- Fail the pipeline if `capacitor.config.*` contains `server.url` for a release job.

## Live updates (OTA)

- A live update replaces the web bundle (`webDir` content) of an installed binary without a store release. It comes from a live-update plugin or service the project integrates, not from the Capacitor CLI commands this adapter documents.
- Only web-layer changes qualify. A change to native code, plugin versions, `capacitor.config.*` native options, permissions or the iOS/Android projects needs a store build: the binary and the bundle must stay compatible.
- Publishing, changing the rollout of, or rolling back a live update is gate G8 through `/mobile:deploy ota` (`${CLAUDE_PLUGIN_ROOT}/skills/deploy/reference/ota.md`). Record the service, channels, who may publish and the rollback procedure in `docs/release/` before the first update.
- Adding a live-update service is a feature with an ADR (`/mobile:feature`): it changes the security model (who can ship code to users), the privacy declarations and the release process.
- Unverified: commands, rollout features and signing options of specific live-update services. Read the service's official docs on the day and record URL and date in the release plan.

## Artifacts to record (input to `/mobile:release`)

| Item | Example location |
|---|---|
| Release commit SHA and tag (tagging/pushing needs approval) | `docs/release/RELEASE-HISTORY.md` |
| iOS version + build, `.xcarchive`/`.ipa` path, Xcode version | same |
| Android versionName + versionCode, `.aab` path, R8 mapping file location | same |
| Capacitor and plugin versions (from lockfile) | same |
| Test evidence (G5) and security checklist (see [security.md](security.md)) | `docs/quality/test-reports/` |

## Sources

- https://capacitorjs.com/docs/cli/commands/build
- https://capacitorjs.com/docs/cli/commands/sync
- https://capacitorjs.com/docs/android/configuration
- https://capacitorjs.com/docs/guides/environment-specific-configurations
- https://capacitorjs.com/docs/updating/9-0
- https://capacitorjs.com/docs/updating/8-0
- https://developer.android.com/build/building-cmdline
- https://developer.android.com/studio/publish/app-signing
- https://developer.android.com/studio/publish/versioning
- https://developer.apple.com/news/upcoming-requirements/
