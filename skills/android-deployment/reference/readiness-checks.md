# Android deployment: readiness checks

Verified: 2026-12-09 against the sources listed in each section.

Read-only checks for `readiness` mode. The only command that writes anything is the local release build (into the Gradle build directory, not committed). Record every row in `docs/release/ANDROID-CHECKLIST.md` with PASSED / FAILED / PARTIAL / NOT RUN, the exact command and an output excerpt. Commands and background are in `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md`.

## 1. Play rules to re-verify (every release)
| Rule | Source |
|---|---|
| Target API: from 31 Aug 2026 new apps and app updates must target API 36 (Wear OS / Automotive 35, TV / XR 34); extension to 1 Nov 2026 was available. Check for a newer requirement | https://developer.android.com/google/play/requirements/target-sdk |
| New apps publish as Android App Bundles | https://developer.android.com/guide/app-bundle |
| Play App Signing required (except apps created before Aug 2021); key choice at first release | https://developer.android.com/studio/publish/app-signing, https://support.google.com/googleplay/android-developer/answer/9859152 |
| Personal accounts created after 13 Nov 2023: closed test with at least 12 opted-in testers for at least 14 consecutive days before applying for production access | https://support.google.com/googleplay/android-developer/answer/14151465 |
| Data safety form required for published apps including closed/open testing (internal-only exempt) | https://support.google.com/googleplay/android-developer/answer/10787469 |
| Staged rollout behaviour (no automatic increase; halt/resume; not for first publication) | https://support.google.com/googleplay/android-developer/answer/6346149 |
| Deobfuscation and native debug symbol files | https://support.google.com/googleplay/android-developer/answer/9848633 |
| versionCode rules | https://developer.android.com/studio/publish/versioning |

## 2. Build facts
| Check | Command / method | Good |
|---|---|---|
| Clean tree at the release commit | `git status --short`, `git rev-parse --short HEAD` | Empty; matches the release plan |
| versionCode | Read `defaultConfig` in `app/build.gradle(.kts)` (or `pubspec.yaml` `+n`, Expo `android.versionCode`, or EAS remote version per the React Native adapter) | Positive integer, higher than every versionCode ever uploaded for this package on any track, ≤ 2100000000. If the highest uploaded value is unknown, ask the user (Play Console → App bundle explorer); do not guess |
| versionName | Same file | Equals the release plan version |
| targetSdk / compileSdk | Same build file (or the version catalog / host config that feeds it) | targetSdk meets the rule re-verified above; compileSdk ≥ targetSdk |
| AAB build | `./gradlew bundleRelease` (or `bundle<Flavor>Release`); Flutter `flutter build appbundle`; Capacitor after production web build + `npx cap sync android`; React Native per adapter | Exit 0; record the AAB path from the build output |
| Not debuggable, release config | Read the release build type; Capacitor `webContentsDebuggingEnabled` not forced on; React Native `org.gradle.configureondemand` not true | As expected |
| R8 | Read the release build type (`optimization { enable = true }` on AGP 9.3+, or `isMinifyEnabled`); `gradle.properties` for `android.enableR8.fullMode=false` | Enabled; full-mode override reported if present |
| Minified build smoke test | qa-engineer on a device | PASSED with device and Android version |
| Expo EAS cloud build | `eas build --platform android --profile <p>` | Ask first (Expo account, cost, may create credentials). Never `--auto-submit` in readiness (submits the build, G7). Source: https://docs.expo.dev/submit/android/ (verified 2026-12-09) |

## 3. Signing readiness (no secret values)
| Check | Command / method | Good |
|---|---|---|
| Upload keystore outside the repo | `git ls-files \| grep -E '\.(jks\|keystore)$'` and `git check-ignore -v key.properties keystore.properties` | No keystore tracked; properties files ignored |
| Signing values come from ignored file or CI secrets | Read `signingConfigs` in the build file (names only) | Values read from properties/env, not literals |
| Upload certificate fingerprint | `./gradlew signingReport` (prints fingerprints, no passwords) | Matches the upload certificate the user sees in Play Console → App signing (user compares) |
| Play App Signing enrolled | User reports from Play Console | "Reported by user" |
| Bundle signed | Build output / `signingReport` | Not debug-signed (Play rejects debug-signed builds) |
If anything requires creating a keystore or editing signing files, stop: that is safety rule 2 and a separate approval, preferably done by the user.

## 4. Mapping file and native debug symbols
From https://support.google.com/googleplay/android-developer/answer/9848633 (verified 2026-12-09):
- For app bundles built with Android Gradle plugin 4.1 or later, Play takes the deobfuscation file from the bundle. Only ReTrace-compatible mapping files (ProGuard/R8 format) are supported.
- For native code, `android.defaultConfig.ndk.debugSymbolLevel = 'FULL'` (or `'SYMBOL_TABLE'` if the file is too large; limit 800 MB) includes the native debug symbols file in the bundle.
- Manual upload (App bundle explorer → Downloads → Assets) is needed only for APKs; the Play Developer API can also upload these files.
Checks: R8 mapping file exists for this build (path from the build output); if the app has native libraries (including React Native, Flutter engine host code), `debugSymbolLevel` is set or the gap is recorded. Archive both with the release record. Third-party crash-reporter uploads (Crashlytics, Sentry) run only in the approved release flow.

## 5. Manifest and privacy inputs
| Check | Owner | Good |
|---|---|---|
| Exported components, permissions, cleartext, backup rules | this skill reads the merged manifest; `/mobile:security` for depth | No unexpected entries |
| Data safety answers cover app and every SDK | `/mobile:app-store-preparation` worksheet; user submits in Play Console | Worksheet complete; "Reported by user" submitted |
| Content rating (IARC), privacy policy URL, store listing | `/mobile:app-store-preparation` | Done or listed as blocker |
| Closed-test requirement (new personal accounts) | User reports tester count and start date | ≥12 opted-in testers, ≥14 consecutive days, or N/A (organization account or older account) |

## 6. Testing evidence
- G5 QA passed for this commit (`docs/quality/test-reports/`, decision log).
- Previous testing-track round feedback triaged (user report, or Play pre-launch report if the user shares it).

## Sources
- https://developer.android.com/google/play/requirements/target-sdk
- https://developer.android.com/guide/app-bundle
- https://developer.android.com/studio/publish/app-signing
- https://developer.android.com/studio/publish/versioning
- https://support.google.com/googleplay/android-developer/answer/9859152
- https://support.google.com/googleplay/android-developer/answer/14151465
- https://support.google.com/googleplay/android-developer/answer/10787469
- https://support.google.com/googleplay/android-developer/answer/6346149
- https://support.google.com/googleplay/android-developer/answer/9848633
- https://docs.expo.dev/submit/android/
