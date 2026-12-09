# Native Android: build and release (Google Play)

Verified: 2026-12-09 against the sources listed in each section.

Tier 1 depth. Applies to standalone Android apps and to the Android host of Capacitor (`android/`), React Native (`android/`) and Flutter (`android/`) apps. Cross-platform specifics (sync steps, where the version is set) are in the matching adapter; Play rules below apply to all of them.

This file prepares and verifies release builds. **Uploading, submitting, promoting and rolling out are done only by `/mobile:release` and `/mobile:deploy`**, after gate G6 (release readiness) and with explicit user confirmation at G7 (each store submission) and G8 (each rollout start or increase). See `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md` and `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`.

## 1. Versioning
Source: https://developer.android.com/studio/publish/versioning (verified 2026-12-09, plugin research doc).
- `versionCode`: positive integer, **strictly increasing** across every upload, **maximum 2100000000**, and **never reusable** once uploaded.
- `versionName`: user-facing string; no ordering rules enforced by Play.
- Where it is set: `defaultConfig { versionCode = ...; versionName = "..." }` in `app/build.gradle(.kts)` (or the version catalog / CI properties feeding it). Flutter: `version: x.y.z+n` in `pubspec.yaml`, where `n` becomes `versionCode`. Capacitor and React Native: the host's `android/app/build.gradle`, unless the project generates it.
- Before every release: find the highest `versionCode` already uploaded (Play Console, or `docs/release/RELEASE-HISTORY.md`) and use a higher one. If unknown, ask; do not guess.
- Every build uploaded for the same app (all tracks, all flavors that share an `applicationId`) draws from one `versionCode` sequence.
- Convention (not a Play rule): derive `versionCode` from a monotonically increasing CI build number or a documented scheme; record the scheme in `docs/release/`.

## 2. Target API and build requirements
| Fact | Source (verified 2026-12-09) |
|---|---|
| From **31 Aug 2026**, new apps and app updates must target **API 36** (Wear OS / Android Automotive 35, Android TV / XR 34). An extension to **1 Nov 2026** was available on request. Existing apps need API 35+ to stay available to new users on newer Android versions | https://developer.android.com/google/play/requirements/target-sdk |
| New apps must be published as **Android App Bundles (AAB)** (since Aug 2021) | https://developer.android.com/guide/app-bundle |
| AGP 9.5, Gradle 9.6.0+, JDK 17 | https://developer.android.com/build/releases/gradle-plugin |

Raising `targetSdk` changes runtime behaviour. Review behaviour-change pages for every API level crossed and run the full test suite on a device at the new level before release. A `targetSdk`/`compileSdk` bump is a code change with its own task; AGP/Gradle bumps need approval (safety rule 6).

## 3. Signing
Sources: https://developer.android.com/studio/publish/app-signing, https://support.google.com/googleplay/android-developer/answer/9859152 (verified 2026-12-09).
- **Play App Signing** is required to distribute through Google Play, except for apps created before August 2021, which may continue with self-signed APKs. The Play App Signing terms are accepted when the app is set up; the choice of app signing key (Google-generated, same as another app, or uploaded) is made at the first release.
- Two keys: the **app signing key** (held by Google, signs what users install, never changes for the life of the app; Google can upgrade it on Android 13+) and the **upload key** (held by the team, signs the AAB uploaded to Play). A lost or compromised upload key can be **reset** through the Play Console; the app signing key is unaffected.
- To use the same signing key in other stores, provide your own app signing key at enrolment instead of letting Google generate it.
- Key validity: at least 25 years recommended; Play requires the key's validity to end after 22 Oct 2033.
- Debug-signed builds are not accepted by Play.

Rules in this framework (safety rule 2, enforced in part by `guard.sh`):
- Creating, exporting, rotating or deleting a keystore or upload key (`keytool`, Android Studio "Generate Signed Bundle") needs explicit approval for that action. Prefer that the user runs these steps.
- **The keystore (`*.jks`, `*.keystore`) is never committed.** Neither is the properties file holding its passwords (`key.properties`, `keystore.properties`; writing them is guarded). Confirm both are in `.gitignore`.
- Load signing values from a git-ignored properties file or CI secret variables, as in the official pattern (properties file loaded in `build.gradle(.kts)` into `signingConfigs`). Docs and reports name the variables and their location only, never values.
- `./gradlew signingReport` shows fingerprints for verification; it never needs passwords in chat.
- Changing the release signing config or `applicationId` of a published app is safety rule 3.

## 4. Release build and R8
Source: https://developer.android.com/topic/performance/app-optimization/enable-app-optimization (verified 2026-12-09).
- Enable optimization for release builds only:
  - AGP **9.3+**: `buildTypes { release { optimization { enable = true } } }`; keep rules in `src/<variant>/keepRules/*.keep`. Default Android keep rules are included.
  - Legacy DSL (still supported): `isMinifyEnabled = true`, `isShrinkResources = true`, `proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")`. AGP 9.0 dropped `proguard-android.txt`.
- R8 full mode is the default since AGP 8.0; check `gradle.properties` for `android.enableR8.fullMode=false` and report it.
- Build: `./gradlew bundleRelease` (or `bundle<Flavor>Release`). For host projects run the framework's sync/build step first (Capacitor `npx cap sync android`, React Native/Expo per its adapter, Flutter `flutter build appbundle`).
- Verify the artifact: correct `applicationId`, `versionCode`, `versionName`, `targetSdk`, signed with the upload key (`signingReport` / bundle inspection), not debuggable.
- Smoke-test the minified build on a device before upload: R8 issues appear only there.
- Keep the R8 mapping file of every released build with the release record; obfuscated crash reports need it.
- For bundles built with AGP 4.1+, Play takes the deobfuscation (mapping) file from the AAB; native debug symbols are controlled by `android.defaultConfig.ndk.debugSymbolLevel` (verified 2026-12-09, https://support.google.com/googleplay/android-developer/answer/9848633).

## 5. Play Console prerequisites (checked at gate G6)
| Item | Rule | Source (verified 2026-12-09) |
|---|---|---|
| Production access for new personal accounts | Personal developer accounts created after 13 Nov 2023 must run a **closed test with at least 12 opted-in testers for at least 14 consecutive days** before applying for production access | https://support.google.com/googleplay/android-developer/answer/14151465 |
| Data safety form | Required for all published apps, including closed and open testing and apps that collect no data; needs a privacy policy link; must include data collected by SDKs. Apps only on internal testing are exempt | https://support.google.com/googleplay/android-developer/answer/10787469 |
| Content rating | Every app needs an **IARC** rating from the Play Console questionnaire | https://support.google.com/googleplay/android-developer/answer/9898843 |
| App signing | Terms accepted; key choice made at first release | https://support.google.com/googleplay/android-developer/answer/9859152 |
| Target API | API 36 for new apps and updates (section 2) | https://developer.android.com/google/play/requirements/target-sdk |

The agent prepares answers (data inventory per SDK, permissions with reasons, rating questionnaire inputs) in `docs/release/ANDROID-CHECKLIST.md`; the user enters or approves them in the Play Console.

## 6. Tracks and rollout
Source: https://support.google.com/googleplay/android-developer/answer/6346149 (verified 2026-12-09).
- Tracks: **internal testing**, **closed testing**, **open testing**, **production**. Promote a tested build rather than rebuilding.
- **Staged rollouts** apply to updates on production, open and closed tracks. The rollout **percentage does not increase automatically**. Rollouts can be **halted** and resumed.
- Framework rules: every rollout start and every percentage increase is a separate gate G8 decision with monitoring (crash rate, ANRs, reviews) and a rollback plan in `docs/release/ROLLBACK-PLAN.md`. Never schedule automatic increases. Halting a rollout is the fast mitigation; a fix ships as a new build with a higher `versionCode` (versionCodes cannot be reused or rolled back).

## 7. Release checklist (input for G6)
- [ ] `versionCode` higher than any uploaded build; `versionName` matches release notes.
- [ ] `targetSdk` meets the current Play requirement; `compileSdk` ≥ `targetSdk`.
- [ ] AAB built from a recorded commit with a clean tree; tests and lint PASSED on that commit.
- [ ] Signed with the upload key; keystore and passwords not in the repo.
- [ ] Release variant not debuggable; R8 enabled; minified build smoke-tested; mapping file archived.
- [ ] Manifest reviewed (exported components, permissions, cleartext, backup rules; see security.md).
- [ ] Data safety, content rating, privacy policy URL and store listing prepared; closed-test requirement met for new personal accounts.
- [ ] Rollout plan (track, initial percentage, monitoring, rollback) written for G8.

## Unverified
- Default output paths of the AAB and R8 mapping file (commonly `app/build/outputs/bundle/<variant>/` and `app/build/outputs/mapping/<variant>/mapping.txt`); read them from the build.
- Tester limits per testing track, review durations, and whether internal-track builds are reviewed.

## Sources
- https://support.google.com/googleplay/android-developer/answer/9848633
- https://developer.android.com/studio/publish/versioning
- https://developer.android.com/google/play/requirements/target-sdk
- https://developer.android.com/guide/app-bundle
- https://developer.android.com/build/releases/gradle-plugin
- https://developer.android.com/studio/publish/app-signing
- https://developer.android.com/topic/performance/app-optimization/enable-app-optimization
- https://support.google.com/googleplay/android-developer/answer/9859152
- https://support.google.com/googleplay/android-developer/answer/14151465
- https://support.google.com/googleplay/android-developer/answer/10787469
- https://support.google.com/googleplay/android-developer/answer/9898843
- https://support.google.com/googleplay/android-developer/answer/6346149
