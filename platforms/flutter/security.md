# Flutter: security

Verified: 2026-12-09 against the sources listed in each section.

Map every finding to an OWASP MASVS v2.1.0 control group (https://mas.owasp.org/MASVS/, verified 2026-12-09 in the plugin research doc). A Flutter app is also an Android app and an iOS app: run the host-platform checks in `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/security.md` and `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/security.md` for `android/` and `ios/`.

## MASVS-STORAGE
- Tokens, refresh tokens, keys and credentials go into platform secure storage (iOS Keychain, Android Keystore-backed storage), never into `shared_preferences`, plain files, SQLite or Hive-style boxes without encryption (safety rules).
- `flutter_secure_storage` is a **third-party** pub.dev package commonly used for this. Before relying on it, read its current pub.dev page for the storage backend and options on each platform and record the version and the options used. Its internals are **Unverified** here.
- On Android, keep secure-storage files out of Auto Backup (see the android-native security file). On iOS, choose a Keychain accessibility class that matches the threat model.
- Clear sensitive state on logout; do not leave tokens in memory caches or logs.

## MASVS-CRYPTO
- Do not implement cryptographic primitives in Dart. Use platform keystores through a maintained plugin or Pigeon-defined native code.
- No hard-coded keys, IVs or salts in Dart, assets or native code.

## MASVS-AUTH
- Authentication decisions are made on the server. Client-side checks (for example a local `isPremium` flag) are UX only.
- Biometric unlock must gate a key in the platform keystore, not a boolean in Dart.

## MASVS-NETWORK
- HTTPS only. On Android, Flutter's host app follows the Network Security Configuration (cleartext disabled by default when targeting API 28+); on iOS, App Transport Security. Check both host projects for exceptions.
- Do not disable certificate validation (for example a `badCertificateCallback` that returns `true`) outside debug-only code paths; flag any such code as a finding.
- Certificate pinning, if used, needs a backup pin and a rotation plan.

## MASVS-PLATFORM
- Deep links and App Links / Universal Links: validate every parameter before navigation or actions. Route handlers are an input boundary.
- Platform channels and Pigeon APIs: the native side must validate types and values; do not expose generic "execute" or file-path methods to Dart.
- WebViews (via plugins): restrict JavaScript bridges to trusted origins; follow the android-native WebView guidance.
- Check `android/app/src/main/AndroidManifest.xml` for exported components and `ios/Runner/Info.plist` for URL schemes.

## MASVS-CODE
- Keep Flutter, Dart and packages current within approved upgrade windows; record outdated packages from `flutter pub outdated` in the audit, do not upgrade without approval.
- Review new pub.dev dependencies (publisher, maintenance, platform permissions they add) before proposing them.
- Distribute release builds only. Release mode disables assertions, debugging and service extensions; debug and profile builds let DevTools-style tools connect to the process (https://docs.flutter.dev/testing/build-modes, verified 2026-12-09).

## MASVS-RESILIENCE
Source: https://docs.flutter.dev/deployment/obfuscate (verified 2026-12-09).
- `flutter build <target> --obfuscate --split-debug-info=<dir>` renames Dart symbols and writes symbol files to `<dir>`. Supported for `apk`, `appbundle`, `ipa`, `ios`, `aar` and desktop targets; **not** for web. Works only in release builds.
- The docs state that obfuscation does not encrypt resources and does not protect against reverse engineering; it only renames symbols. Treat it as a cost increase for attackers, not a control for secrets.
- Back up the symbol files per release; `flutter symbolize -i <stack-trace-file> -d <symbols-file>` restores readable stack traces.
- Android R8 shrinking of the host code is on by default for Flutter release APK/AAB builds (docs.flutter.dev/deployment/android).

## MASVS-PRIVACY
- Inventory data collected by Dart code **and** by every plugin/SDK (analytics, crash reporting, ads). Both Google Play Data safety and App Store privacy details must include SDK data collection.
- iOS privacy manifest: Flutter is on Apple's list of SDKs that need a privacy manifest (plugin research doc). Check plugins for their own manifests.
- Request runtime permissions in context; each permission needs a user-visible reason (Android rationale, iOS usage description strings).

## Secrets
- docs.flutter.dev: storing secrets in an app is "poor security practice" (obfuscate page). Everything compiled into the app, including `--dart-define` / `--dart-define-from-file` values and files under `assets/`, can be extracted from the binary. Put secrets behind your backend.
- Public client identifiers (for example Firebase config files) are not secrets but are still guarded by `guard.sh` and must be restricted server-side (API key restrictions, security rules).
- Never print secret values in logs, docs or reports; refer to them by name and location.

## Review commands (read-only)
| Purpose | Command |
|---|---|
| Find disabled TLS checks | `grep -rn "badCertificateCallback" lib/` |
| Find plain-preference token storage | `grep -rnE "SharedPreferences|shared_preferences" lib/` then read each use |
| Find channel entry points | `grep -rnE "MethodChannel|EventChannel|BasicMessageChannel|@HostApi|@FlutterApi" lib/ pigeons/ 2>/dev/null` |
| Find dart-define use | `grep -rn "String.fromEnvironment\|bool.fromEnvironment\|int.fromEnvironment" lib/` |

Write findings to `docs/audit/SECURITY.md` with MASVS group, file:line, severity and evidence.

## Sources
- https://docs.flutter.dev/deployment/obfuscate
- https://docs.flutter.dev/deployment/android
- https://docs.flutter.dev/testing/build-modes
- https://docs.flutter.dev/platform-integration/platform-channels
- https://mas.owasp.org/MASVS/
- https://developer.android.com/privacy-and-security/security-config
- https://developer.apple.com/support/third-party-SDK-requirements/
