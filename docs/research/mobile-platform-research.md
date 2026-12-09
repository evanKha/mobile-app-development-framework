# Mobile platform research

All facts were read from official sources on **2026-12-09**. Facts marked ✔✔ were re-checked a second time independently on the same day.

> **These facts expire.** Platform versions and store policies change several times a year. Skills must re-verify anything they rely on for a real release, using the source URL listed here, and record the new verification date in the project's release documentation. This file is the framework's starting point, not a policy.

## 1. Capacitor (Tier 1)

| Fact | Source |
|---|---|
| Current stable: **9.1.1** (7 Dec 2026). 9.0.0 released 30 Nov 2026 | https://github.com/ionic-team/capacitor/releases |
| ✔✔ Capacitor 9 requires **Node 24+**, **Xcode 27+**, **Android Studio 2026.1.4+** | https://capacitorjs.com/docs/updating/9-0 |
| ✔✔ Capacitor 9 targets: iOS deployment target **16.0**; Android **minSdk 26, compileSdk 37, targetSdk 37** (AGP 9 can infer targetSdk from compileSdk) | https://capacitorjs.com/docs/updating/9-0 |
| Capacitor 8 (previous major): iOS 15.0, minSdk 24, compile/target 36, Xcode 26+, Node 22+ | https://capacitorjs.com/docs/updating/8-0 |
| ✔✔ iOS dependencies: **Swift Package Manager** is the default since v8. CocoaPods is opt-in. CocoaPods Trunk is expected to become read-only on **2 Dec 2026**, and the guide suggests moving to SPM. In v9 SPM builds Capacitor from source in `node_modules/@capacitor/ios`, so run `npm install` then `npx cap sync ios` before Xcode resolves packages | https://capacitorjs.com/docs/updating/9-0 |
| v9 breaking changes include: SwiftUI `App` entry point on iOS, R8 by default for Android release builds, edge-to-edge on Android, `cap run --url` replacing `-l/--host/--port`, `ACCESS_LOCAL_NETWORK` for apps targeting API 37 | https://capacitorjs.com/docs/updating/9-0 |
| Capacitor 9 upgrade guide: Android Gradle Plugin **9.4.1**, Gradle wrapper **9.8.2**; `insetsHandling` default changes to `'native'`; `npx cap migrate` automates most steps; iOS projects can move to SPM with `npx cap spm-migration-assistant` | https://capacitorjs.com/docs/updating/9-0, https://capacitorjs.com/docs/ios/spm |
| Official plugin catalogue includes App, Camera, Filesystem, Network, Keyboard, Push Notifications, Local Notifications, Preferences, Privacy Screen, Status Bar, System Bars, Splash Screen. **No official secure-storage plugin** | https://capacitorjs.com/docs/apis |
| `@capacitor/preferences` uses UserDefaults (iOS) / SharedPreferences (Android) and is "not meant to be used as a local database". For encryption it points to Ionic Secure Storage. **Framework rule: treat Preferences as unencrypted and never store tokens or secrets in it** | https://capacitorjs.com/docs/apis/preferences |
| `@capacitor/app` events: `appStateChange`, `pause`, `resume`, `appUrlOpen`, `backButton` (Android), `appRestoredResult`, `edgeGesture` (v9) | https://capacitorjs.com/docs/apis/app |
| Deep links: Universal Links need `.well-known/apple-app-site-association`, App Links need `.well-known/assetlinks.json`, handled through `App.addListener('appUrlOpen', ...)` | https://capacitorjs.com/docs/guides/deep-links |
| Config file: `capacitor.config.ts`, `.js` or `.json` | https://capacitorjs.com/docs/config |

## 2. React Native (Tier 1)

| Fact | Source |
|---|---|
| Current stable: **0.88** (19 Oct 2026), React 19.3.0, aligned with Expo SDK 58 | https://reactnative.dev/blog/2026/10/19/react-native-0.88 |
| New Architecture is the **only** architecture since 0.82. `newArchEnabled=false` / `RCT_NEW_ARCH_ENABLED=0` are ignored. 0.81 / Expo SDK 54 were the last to allow Legacy. Interop layers remain | https://reactnative.dev/blog/2025/10/08/react-native-0.82 |
| Hermes is the default engine. Hermes V1 is default since 0.84 | https://reactnative.dev/docs/hermes, https://reactnative.dev/blog |
| Environment: Node **22.11.0+**, JDK 17, Android SDK Platform 35, Build-Tools 36.0.0, "latest" Xcode | https://reactnative.dev/docs/set-up-your-environment |
| Expo SDK 58 (RN 0.88) minimums: **iOS 16.4+**, Xcode 26.4+, Android 7+, compileSdk 37, targetSdk 36 | https://docs.expo.dev/versions/latest/ |
| reactnative.dev recommends starting new apps with a framework (Expo, `npx create-expo-app@latest`) | https://reactnative.dev/docs/environment-setup |
| RN 0.88 iOS dependencies: CocoaPods fully supported; SPM is experimental (`npx react-native spm`), planned as default in 0.89. SceneDelegate is required when building with the Xcode 27 / iOS 27 SDK | https://reactnative.dev/blog/2026/10/19/react-native-0.88 |
| Upgrades: Upgrade Helper (https://react-native-community.github.io/upgrade-helper/). Expo projects upgrade one SDK at a time | https://reactnative.dev/docs/upgrading |

## 3. Native iOS — Swift / SwiftUI (Tier 1)

| Fact | Source |
|---|---|
| Current Xcode: **27** | https://developer.apple.com/xcode/ |
| App Store Connect upload requirement: since **28 Apr 2026**, builds must use **Xcode 26+ with the iOS 26 SDK**. No Xcode 27 deadline was announced as of 2026-12-09 | https://developer.apple.com/news/upcoming-requirements/ |
| Swift: **6.4** (15 Sep 2026; 6.4.3 current patch) | https://www.swift.org/blog/ |
| Required-reason APIs must be declared in privacy manifests for new apps and updates (since 1 May 2024), including in third-party SDKs | https://developer.apple.com/news/upcoming-requirements/ |
| Privacy manifest (`PrivacyInfo.xcprivacy`) top-level keys: `NSPrivacyTracking`, `NSPrivacyTrackingDomains`, `NSPrivacyCollectedDataTypes`, `NSPrivacyAccessedAPITypes`; entries use `NSPrivacyAccessedAPIType` and `NSPrivacyAccessedAPITypeReasons`. Tip: Apple doc pages that render empty can be read through `https://developer.apple.com/tutorials/data/documentation/<path>.json` | https://developer.apple.com/documentation/bundleresources/privacy-manifest-files |
| Listed third-party SDKs (including Capacitor, Cordova, Flutter, Hermes, Firebase) need a privacy manifest, and a signature when shipped as binaries | https://developer.apple.com/support/third-party-SDK-requirements/ |
| App Privacy details are entered in App Store Connect, are required for new apps and updates, must include third-party SDK data, and can change without a new build | https://developer.apple.com/app-store/app-privacy-details/ |
| TestFlight: up to **100 internal** testers (App Store Connect users) and **10,000 external**. The first build for external testers needs beta App Review. Builds expire after **90 days** | https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/ |
| Phased release: 1% → 2% → 5% → 10% → 20% → 50% → 100% over **7 days**, automatic-update users only. Can be paused for up to 30 days in total | https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/ |
| App Review Guideline **5.1.1(v)**: apps that support account creation must offer in-app account deletion | https://developer.apple.com/app-store/review/guidelines/ |
| Guideline **4.8**: apps using third-party/social login for the primary account must also offer an equivalent privacy-preserving login option (exceptions listed in the guideline) | https://developer.apple.com/app-store/review/guidelines/ |

## 4. Google Play (Tier 1, because Capacitor and React Native apps ship here)

| Fact | Source |
|---|---|
| ✔✔ From **31 Aug 2026**: new apps and updates must target **API 36** (Wear OS / Automotive 35, TV / XR 34). Existing apps need **API 35+** to stay available to new users on newer Android. Extension to **1 Nov 2026** was available | https://developer.android.com/google/play/requirements/target-sdk |
| New apps must publish as **Android App Bundles** (since Aug 2021) | https://developer.android.com/guide/app-bundle |
| Play App Signing terms must be accepted when creating an app. The signing key choice (Google-generated or uploaded) is made at first release | https://support.google.com/googleplay/android-developer/answer/9859152 |
| Personal developer accounts created after **13 Nov 2023**: closed test with **≥12 opted-in testers for ≥14 consecutive days** before applying for production access | https://support.google.com/googleplay/android-developer/answer/14151465 |
| Data safety form is required for all published apps (including closed/open testing and apps collecting no data), with a privacy policy link. Apps only on internal testing are exempt. SDK data collection must be disclosed | https://support.google.com/googleplay/android-developer/answer/10787469 |
| Staged rollouts apply to updates on production, open and closed tracks. The percentage does not increase automatically. Rollouts can be halted and resumed | https://support.google.com/googleplay/android-developer/answer/6346149 |
| Every app needs an **IARC** content rating from the Play Console questionnaire | https://support.google.com/googleplay/android-developer/answer/9898843 |
| Play App Signing is **required** for distribution on Google Play, except for apps created before Aug 2021 | https://developer.android.com/studio/publish/app-signing |
| `EncryptedSharedPreferences` is **deprecated** (security-crypto 1.1.0). Use Android Keystore (with Tink) for secrets | https://developer.android.com/reference/androidx/security/crypto/EncryptedSharedPreferences |
| `versionCode`: positive, strictly increasing integer, max **2100000000**, never reusable. `versionName` is user-facing | https://developer.android.com/studio/publish/versioning |

## 5. Flutter (Tier 2)

| Fact | Source |
|---|---|
| Current stable: **3.50.0** | https://docs.flutter.dev/release/release-notes |
| Platform channels (`MethodChannel`) are not type-safe. **Pigeon** generates type-safe bindings and is recommended | https://docs.flutter.dev/platform-integration/platform-channels |
| Detection: `pubspec.yaml` with `dependencies: flutter: sdk: flutter` | https://docs.flutter.dev/tools/pubspec |

## 6. Native Android — Kotlin / Compose (Tier 2)

| Fact | Source |
|---|---|
| Kotlin-first. Compose is the recommended modern UI toolkit | https://developer.android.com/kotlin/first, https://developer.android.com/develop/ui/compose/documentation |
| Current AGP **9.5** (9.5.3), Gradle 9.6.0+, JDK 17, API up to 37 | https://developer.android.com/build/releases/gradle-plugin |
| Room is recommended over raw SQLite. Current **Room 3.0.3** (`androidx.room3`, KSP required) | https://developer.android.com/training/data-storage/room |

## 7. Security — OWASP MAS

| Fact | Source |
|---|---|
| MASVS latest release **v2.1.0** | https://github.com/OWASP/masvs/releases |
| Control groups: MASVS-STORAGE, -CRYPTO, -AUTH, -NETWORK, -PLATFORM, -CODE, -RESILIENCE, -PRIVACY | https://mas.owasp.org/MASVS/ |
| MASTG (testing guide) | https://mas.owasp.org/MASTG/ |

## 8. Accessibility

| Fact | Source |
|---|---|
| iOS: Accessibility Inspector audits, plus `XCUIApplication.performAccessibilityAudit()` in UI tests | https://developer.apple.com/videos/play/wwdc2023/10035/ |
| Android: TalkBack, Switch Access, Voice Access (manual); Accessibility Scanner, Compose UI Check, Play pre-launch report (analysis); Compose testing APIs (automated) | https://developer.android.com/guide/topics/ui/accessibility/testing |
| **WCAG 2.2** is the latest W3C Recommendation (12 Dec 2024) | https://www.w3.org/TR/WCAG22/ |

## 9. Unverified — do not state as fact

- Any Xcode 27 upload deadline (none announced as of 2026-12-09).
- Required-reason API category names and reason codes (e.g. `NSPrivacyAccessedAPICategoryUserDefaults`): not in the fetched content.
- Whether guideline 4.8 names "Sign in with Apple" explicitly (part of the page was not read).
- Bare React Native 0.88 minimum iOS/Android versions (Expo SDK 58 figures are a proxy).
- Official rule for distinguishing Expo from bare React Native. The framework uses heuristics (`expo` dependency, `app.json`/`app.config.*` with an `expo` key) and labels them heuristics.
- `@capacitor/core` as a detection marker (inferred, not quoted). Detection relies primarily on `capacitor.config.*`.
- MASVS v2.1.0 release year and current MASTG version.
