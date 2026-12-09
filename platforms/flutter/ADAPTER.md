# Flutter adapter

Tier 2 (correct and essential). Load this file when `detect-platform.sh` reports `flutter`. Load the topic files only for the task at hand. The iOS host project (`ios/`) is covered by `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/ADAPTER.md`; Google Play release rules for the Android host (`android/`) are in `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md`.

Verified: 2026-12-09 against the sources listed in each section.

## Detection
- `pubspec.yaml` at the target root declares `dependencies: flutter: sdk: flutter`. Source: https://docs.flutter.dev/tools/pubspec (verified 2026-12-09). `scripts/detect-platform.sh` implements this rule and also reports the Dart SDK constraint as `dart_sdk_constraint`.
- Corroborating signals (typical `flutter create` layout, not a detection rule on their own): `lib/main.dart`, `.metadata`, `pubspec.lock`, `analysis_options.yaml`, `android/`, `ios/`, `test/`, `integration_test/`.
- A `pubspec.yaml` without the Flutter SDK dependency is a pure Dart package, not a Flutter app. Do not load this adapter for it.
- Record the Flutter version the project actually uses: run `flutter --version` and check any version pin in the repo (CI config, `.fvmrc` or similar tool files if present; such tools are third-party). Report what you found, not what you expect.

## Verified versions and requirements
| Fact | Source (verified 2026-12-09) |
|---|---|
| Current stable Flutter: **3.50.0** | https://docs.flutter.dev/release/release-notes |
| `MethodChannel` platform channels are not type-safe; **Pigeon** generates type-safe bindings and is the recommended approach | https://docs.flutter.dev/platform-integration/platform-channels |
| `pubspec.yaml` `version: 1.0.0+1`: the part before `+` is the version name, the part after is the build number. Android: build name → `versionName`, build number → `versionCode`. iOS: → `CFBundleShortVersionString` / `CFBundleVersion`. `--build-name` / `--build-number` override per build | https://docs.flutter.dev/deployment/android, https://docs.flutter.dev/deployment/ios |
| The iOS deployment guide states Flutter supports iOS 13 and later. Plugins, the project or App Store SDK rules may require a higher deployment target | https://docs.flutter.dev/deployment/ios |
| Obfuscation: `--obfuscate --split-debug-info=<dir>`, release builds only, not supported for web | https://docs.flutter.dev/deployment/obfuscate |

Other sources used in this adapter:
- https://docs.flutter.dev/release/release-notes
- https://docs.flutter.dev/tools/pubspec
- https://docs.flutter.dev/platform-integration/platform-channels
- https://docs.flutter.dev/deployment/android
- https://docs.flutter.dev/deployment/ios
- https://docs.flutter.dev/deployment/obfuscate
- https://docs.flutter.dev/deployment/flavors
- https://docs.flutter.dev/testing/overview

Store requirements (Google Play target API, App Store Xcode/SDK) are listed in `docs/research/mobile-platform-research.md` of this plugin and in the native adapters. Re-verify before a real release.

## Toolchain and commands
| Purpose | Command | Notes (approval needed? modifies files?) |
|---|---|---|
| Check toolchain | `flutter doctor -v` | Read-only. Run first; record NOT RUN reasons from its output |
| Show version | `flutter --version` | Read-only |
| Resolve dependencies | `flutter pub get` | Writes `.dart_tool/`; may write `pubspec.lock` if constraints changed. Report any lockfile diff |
| Dependency report | `flutter pub outdated` | Read-only. Use for audits; do not act on it without approval |
| Upgrade dependencies | `flutter pub upgrade` | **Approval required** (safety rule 6). Guarded by `guard.sh` |
| Add / remove a dependency | `flutter pub add <pkg>` / `flutter pub remove <pkg>` | **Approval required** (safety rule 6). Not caught by `guard.sh`; ask anyway |
| Publish a package | `flutter pub publish` / `dart pub publish` | **Approval required** (safety rule 5). Guarded |
| Static analysis | `flutter analyze` | Read-only. Uses `analysis_options.yaml` |
| Format check | `dart format --output=none --set-exit-if-changed .` | Read-only with these flags. Without them it rewrites files |
| Unit and widget tests | `flutter test` | Read-only (except goldens, see testing.md) |
| Integration tests | `flutter test integration_test` | Needs a device, emulator or desktop target |
| Run on device | `flutter run [--flavor <name>]` | Needs a device or simulator |
| Android release bundle | `flutter build appbundle [--flavor <name>]` | Needs release signing (see build-release.md). Output `build/app/outputs/bundle/release/app.aab` |
| iOS archive and IPA | `flutter build ipa` | macOS + Xcode + signing. Outputs `build/ios/archive/`, `build/ios/ipa/` |
| Upload to a store | `xcrun altool ...`, Transporter, Play Console | **Gate G7.** Handled by `/mobile:release` and `/mobile:deploy` only |

## Project structure
- `lib/`: Dart source. `lib/main.dart` (or `lib/main_<flavor>.dart` when entrypoints differ per flavor) is the entrypoint.
- `test/`: unit and widget tests. `integration_test/`: on-device tests.
- `android/`: Gradle host project. Treat it with the android-native adapter for manifest, signing and Play rules.
- `ios/`: Xcode host project. Open `ios/Runner.xcworkspace`, not the `.xcodeproj`. Treat it with the ios-native adapter.
- `pubspec.yaml` (dependencies, assets, version), `pubspec.lock` (resolved versions; commit it for apps), `analysis_options.yaml` (lints).
- Generated code (for example `*.g.dart`, `*.freezed.dart`, Pigeon output) is produced by tools; do not edit it by hand. Find the generator and its config first.

## Conventions
- Follow the architecture already in the repo. State management and DI are project choices: detect them (see architecture.md), do not replace them.
- Keep logic out of widgets; keep platform code behind Dart interfaces so it can be faked in tests.
- New platform interop: prefer Pigeon over hand-written `MethodChannel` code (Verified, platform-channels page).
- No secrets in Dart code, assets, `--dart-define` values or `pubspec.yaml`. Everything in the app binary is readable by an attacker (see security.md).
- Commit `pubspec.lock`. Report lockfile changes in the completion report.
- Run `flutter analyze` and `flutter test` before marking any task `DONE`; record result words per `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.

## Topic files
| File | Read it when |
|---|---|
| `${CLAUDE_PLUGIN_ROOT}/platforms/flutter/architecture.md` | Designing or reviewing structure, state management, platform interop, flavors |
| `${CLAUDE_PLUGIN_ROOT}/platforms/flutter/testing.md` | Writing or running tests |
| `${CLAUDE_PLUGIN_ROOT}/platforms/flutter/security.md` | Security review, storage, networking, obfuscation |
| `${CLAUDE_PLUGIN_ROOT}/platforms/flutter/build-release.md` | Versioning, signing, release builds |
| `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md` | iOS signing, App Store Connect, TestFlight |
| `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md` | Google Play rules: versionCode, Play App Signing, tracks |

## Known pitfalls
- Editing `ios/Runner.xcodeproj` directly while CocoaPods or Swift Package Manager integration is in use; open the workspace and check which integration the project uses before changing iOS dependencies.
- Reusing a build number. Each Play upload needs a new, higher `versionCode` and each App Store Connect upload a unique build number; with Flutter both come from `+n` in `pubspec.yaml` unless overridden.
- Split-per-ABI APKs add `ABI_VERSION * 1000` to the version code (docs.flutter.dev/deployment/android). App bundles are the Play format; do not ship split APKs to Play.
- Code that compares `runtimeType.toString()` or other symbol names breaks under `--obfuscate`. Enum names are not obfuscated (docs.flutter.dev/deployment/obfuscate).
- Losing the `--split-debug-info` symbol files makes obfuscated crash reports unreadable. Archive them per release.
- AGP 9+ projects that set `app_name` with `resValue()` fail by default; move such values to `strings.xml` (docs.flutter.dev/deployment/flavors).
- `integration_test` cannot interact with native UI such as permission dialogs or notifications (docs.flutter.dev/testing/overview).

## Unverified
- Minimum Android API level and Gradle/AGP/JDK versions required by Flutter 3.50 for the Android host. Read the project's `android/` Gradle files and `flutter doctor -v` output instead of assuming.
- Whether the Flutter iOS minimum (iOS 13 per the deployment page) is still current for 3.50; the page may lag behind the release.
- Behaviour of third-party version managers (FVM and similar).

