# Flutter: build and release

Verified: 2026-12-09 against the sources listed in each section.

This file covers what is Flutter-specific. Store rules come from the native adapters:
- Google Play (versionCode limits, Play App Signing, target API, tracks, Data safety): `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md`.
- App Store / TestFlight (signing, Xcode/SDK requirement, privacy details): `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md`. The iOS host project is a normal Xcode project and uses the ios-native adapter.

Uploads and submissions are done only by `/mobile:release` and `/mobile:deploy` after gates G6 and G7. Production rollout needs gate G8.

## Versioning
Sources: https://docs.flutter.dev/deployment/android, https://docs.flutter.dev/deployment/ios (verified 2026-12-09).
- Single source of truth: `version: x.y.z+n` in `pubspec.yaml`. `x.y.z` is the build name, `n` the build number.
- Android: build name → `versionName`, build number → `versionCode`. iOS: build name → `CFBundleShortVersionString`, build number → `CFBundleVersion`.
- `--build-name` and `--build-number` override `pubspec.yaml` for one build. If CI uses them, the pubspec value is not what ships; document which one is authoritative in `docs/release/`.
- Because `n` becomes the Android `versionCode`, it must obey Play rules: positive integer, strictly increasing, never reused, max 2100000000 (https://developer.android.com/studio/publish/versioning, verified in the plugin research doc). Each App Store Connect upload also needs a unique build number.
- Bumping the version is a normal code change (task + commit). It does not need signing approval.

## Build modes
`debug` (default for `flutter run`), `profile` (`--profile`), `release` (`--release`; `flutter build` defaults to release). Ship only release builds (https://docs.flutter.dev/testing/build-modes).

## Android release build
Source: https://docs.flutter.dev/deployment/android (verified 2026-12-09).
| Step | Command / file | Notes |
|---|---|---|
| Build the bundle | `flutter build appbundle [--flavor <name>] [--obfuscate --split-debug-info=<dir>]` | Output `build/app/outputs/bundle/release/app.aab` (for flavor builds, read the path from the build output). Contains armeabi-v7a, arm64-v8a and x86_64 by default |
| APK for side-loading/testing | `flutter build apk --split-per-abi` | Not for Play. Split APKs add `ABI_VERSION * 1000` to the version code |
| Signing config | `android/key.properties` loaded by `android/app/build.gradle.kts` into a `release` signing config | **Safety rule 2.** Creating or editing `key.properties` or a keystore needs explicit approval; `guard.sh` asks. The file holds passwords: it must be git-ignored and never printed |
| Upload keystore | `keytool -genkey ...` (as shown in the Flutter guide) | **Approval required**; guarded (`keytool`). Prefer that the user runs it. Never commit the `.jks` |
| Shrinking | R8 is on by default for release APK/AAB | The guide is inconsistent about `--no-shrink`; do not rely on it |

Check before building:
- [ ] `key.properties` exists locally or signing values come from CI secrets (names only in docs).
- [ ] `.gitignore` covers `key.properties`, `*.jks`, `*.keystore`.
- [ ] `applicationId`, `minSdk`, `targetSdk` and `compileSdk` in `android/app/build.gradle.kts` meet the current Play target-API rule (android-native build-release).
- [ ] `versionCode` (`+n`) is higher than the last uploaded build on every track.

## iOS release build
Source: https://docs.flutter.dev/deployment/ios (verified 2026-12-09).
| Step | Command / file | Notes |
|---|---|---|
| Open the project | `open ios/Runner.xcworkspace` | Check Bundle Identifier, Team, signing, deployment target in the Runner target |
| Archive and export | `flutter build ipa [--obfuscate --split-debug-info=<dir>]` | `.xcarchive` in `build/ios/archive/`, `.ipa` in `build/ios/ipa/` |
| Other export methods | `--export-method ad-hoc|development|enterprise` | Not for the App Store |
| Re-export with saved options | `flutter build ipa --export-options-plist=<path>` | `ExportOptions.plist` edits are guarded (safety rule 2) |
| Upload | Transporter, Xcode Organizer, or `xcrun altool --upload-app ...` | **Gate G7**; guarded. Only via `/mobile:release` / `/mobile:deploy` |

Signing certificates, provisioning profiles and App Store Connect API keys follow the ios-native adapter and safety rule 2.

## Release artifacts to keep
- The `.aab` and `.ipa` that were uploaded, with their version and build number.
- `--split-debug-info` symbol files per platform and build (needed for `flutter symbolize` and crash tools).
- The Android R8 mapping file for the host code, if the crash tool needs it (location: see android-native build-release).
- Record all of it in `docs/release/RELEASE-HISTORY.md`.

## Pre-release checks (gate G6 input)
- [ ] `flutter analyze` and `flutter test` PASSED on the release commit; integration tests PASSED or NOT RUN with reason.
- [ ] Release build made from a clean tree at a tagged or recorded commit.
- [ ] Versions in `pubspec.yaml` (or CI overrides) match the release notes.
- [ ] Android checklist: `docs/release/ANDROID-CHECKLIST.md`. iOS checklist: `docs/release/IOS-CHECKLIST.md`.
- [ ] Data safety (Play) and App Privacy (App Store) answers cover every plugin and SDK.

## Sources
- https://docs.flutter.dev/deployment/android
- https://docs.flutter.dev/deployment/ios
- https://docs.flutter.dev/deployment/obfuscate
- https://docs.flutter.dev/deployment/flavors
- https://docs.flutter.dev/testing/build-modes
- https://developer.android.com/studio/publish/versioning
