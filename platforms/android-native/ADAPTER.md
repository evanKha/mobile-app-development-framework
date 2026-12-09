# Native Android adapter (Kotlin, Jetpack Compose, Views)

Tier 2 for app development; **Tier 1 for Google Play release** (`build-release.md`), because Capacitor, React Native and Flutter apps ship to Play through an Android host project.

Load this adapter when:
- `detect-platform.sh` reports `android-native` (a standalone Android app), or
- it reports an `android-host-project` evidence line (the `android/` folder of a Capacitor or React Native app), or the task touches the `android/` host of a Flutter app. For host projects, load `build-release.md` and `security.md`, plus other topic files only when native Android code changes.

Verified: 2026-12-09 against the sources listed in each section.

## Detection
- A `build.gradle` or `build.gradle.kts` that applies `com.android.application` (directly or through a version-catalog alias such as `alias(libs.plugins.android.application)`). `scripts/detect-platform.sh` searches for `com.android.application|android.application`.
- If the repo is also Capacitor, React Native or Flutter, the Android project is a **host**: the cross-platform adapter owns app structure; this adapter owns manifest, Gradle, signing and Play rules.
- Library-only modules apply `com.android.library`; they are not apps.
- UI toolkit: Compose if modules enable `buildFeatures { compose = true }` or depend on `androidx.compose.*`; Views if layouts exist in `res/layout/` and code uses `setContentView`/ViewBinding. Many apps mix both; record the split.

## Verified versions and requirements
| Fact | Source (verified 2026-12-09) |
|---|---|
| Kotlin-first; Compose is the recommended modern UI toolkit | https://developer.android.com/kotlin/first, https://developer.android.com/develop/ui/compose/documentation |
| Android Gradle Plugin **9.5** (9.5.3 current), Gradle **9.6.0+**, **JDK 17**, API levels up to **37** | https://developer.android.com/build/releases/gradle-plugin |
| Room recommended over raw SQLite; current **Room 3.0.3**, package `androidx.room3`, **KSP required** | https://developer.android.com/training/data-storage/room |
| Google Play: from **31 Aug 2026** new apps and updates must target **API 36** (Wear OS / Automotive 35, TV / XR 34) | https://developer.android.com/google/play/requirements/target-sdk |
| Apps targeting Android 12 (API 31)+ must declare `android:exported` on activities, services and receivers with intent filters, and specify `PendingIntent` mutability | https://developer.android.com/about/versions/12/behavior-changes-12 |
| `EncryptedSharedPreferences` (androidx.security:security-crypto) is **deprecated since 1.1.0** | https://developer.android.com/reference/androidx/security/crypto/EncryptedSharedPreferences |
| AGP 9.3+ offers an `optimization { enable = true }` DSL for R8; the legacy `isMinifyEnabled` / `isShrinkResources` DSL is still supported | https://developer.android.com/topic/performance/app-optimization/enable-app-optimization |

Read the project's actual AGP, Gradle (wrapper), Kotlin and SDK levels from `gradle/libs.versions.toml`, `gradle/wrapper/gradle-wrapper.properties` and module build files. Report them; do not upgrade them without approval.

## Toolchain and commands
Use the Gradle wrapper (`./gradlew`, `gradlew.bat` on Windows) from the Android project root (`android/` for host projects).

| Purpose | Command | Notes (approval needed? modifies files?) |
|---|---|---|
| List tasks | `./gradlew tasks` | Read-only. Use `--all` to see every task |
| Debug build | `./gradlew assembleDebug` | Writes `build/` only |
| Release bundle | `./gradlew bundleRelease` | Needs a release signing config; see build-release.md |
| Local (JVM) tests | `./gradlew test` | Read-only. Variant tasks such as `testDebugUnitTest` also exist |
| Instrumented tests | `./gradlew connectedAndroidTest` | Needs a running emulator or device |
| Lint | `./gradlew lint` | Writes reports under `build/` |
| Dependency tree | `./gradlew :app:dependencies` | Read-only |
| Signing report | `./gradlew signingReport` | Prints certificate fingerprints, not private keys. Do not paste output into docs beyond fingerprints that are needed |
| Change Gradle wrapper | `./gradlew wrapper --gradle-version <v>` | **Approval required** (safety rule 6). Modifies wrapper files |
| Add / bump a dependency, AGP, Kotlin | edit `libs.versions.toml` / build files | **Approval required** (safety rule 6) |
| Keystore operations | `keytool ...` | **Approval required** (safety rule 2). Guarded |
| Upload to Play | Play Console, Play Developer API, fastlane `supply` | **Gate G7.** Only via `/mobile:release` / `/mobile:deploy`. fastlane upload actions are guarded |
| Install / inspect on device | `adb install`, `adb shell pm get-app-links <pkg>` | Device side only |

## Project structure
- `settings.gradle(.kts)`: included modules and plugin/dependency repositories.
- `gradle/libs.versions.toml`: version catalog (if used). `gradle/wrapper/gradle-wrapper.properties`: Gradle version.
- `gradle.properties`: build flags (check for `android.enableR8.fullMode=false` and similar overrides).
- `local.properties`: SDK path, machine-specific; must not be committed. Never put secrets there for sharing.
- `app/build.gradle(.kts)`: `namespace`, `applicationId`, `minSdk`, `targetSdk`, `compileSdk`, `versionCode`, `versionName`, build types, flavors, signing configs.
- `app/src/main/AndroidManifest.xml`, `res/xml/` (network security config, backup rules), `src/test/` (local tests), `src/androidTest/` (instrumented tests).
- Keep rules: `proguard-rules.pro` (legacy DSL) or `src/<variant>/keepRules/*.keep` (AGP 9.3+ DSL).

## Conventions
- Kotlin for new code. Compose for new UI unless the module is View-based; keep interop at screen boundaries.
- Follow the existing architecture (typically UI layer with ViewModels, data layer with repositories; optional domain layer). See architecture.md.
- Coroutines/Flow for asynchronous work if already in use; no blocking I/O on the main thread.
- Room for new relational storage (Room 3 needs KSP). Do not migrate an existing database library without gate GM.
- Dependencies declared through the version catalog if the project has one.
- `applicationId` and signing config changes are safety rule 3: approval required.

## Topic files
| File | Read it when |
|---|---|
| `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/architecture.md` | Structure, modules, UI toolkit, persistence, DI |
| `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/testing.md` | Writing or running tests |
| `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/security.md` | Security review (MASVS), manifest, storage, network |
| `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md` | Versioning, signing, R8, AAB, Google Play release (all Android apps, including hosts) |

## Known pitfalls
- Reusing or lowering `versionCode`: Play rejects the upload. A `versionCode` is never reusable.
- Committing `key.properties`, `keystore.properties`, `*.jks`, `*.keystore` or `local.properties`.
- Missing `android:exported` on a component with an intent filter: manifest merger fails for API 31+ targets.
- New code using `EncryptedSharedPreferences` (deprecated). Existing uses are recorded, not silently replaced.
- R8 removing classes used through reflection or serialization; fix with keep rules, test the minified release build, not only debug.
- `getDefaultProguardFile("proguard-android.txt")` is no longer supported in AGP 9.0; use `proguard-android-optimize.txt` (enable-app-optimization page).
- Release build with `android:debuggable="true"`: Play does not accept debuggable apps (security-config page).
- Version-sensitive behaviour changes when raising `targetSdk`: read the behaviour-change pages for each skipped API level before proposing the bump.

## Unverified
- Exact default output paths of `bundleRelease` and the R8 mapping file for every AGP version (commonly `app/build/outputs/bundle/<variant>/` and `app/build/outputs/mapping/<variant>/mapping.txt`). Read the build output instead of assuming.
- Minimum Kotlin and Compose compiler versions required by AGP 9.5.
- Whether AGP 9 applies Kotlin support without the separate Kotlin Android plugin in every configuration.
