# React Native: security

Verified: 2026-12-09 against the sources listed in each section.

React Native-specific security guidance mapped to OWASP MASVS v2 control groups (MASVS-STORAGE, -CRYPTO, -AUTH, -NETWORK, -PLATFORM, -CODE, -RESILIENCE, -PRIVACY; https://mas.owasp.org/MASVS/). Use MASTG (https://mas.owasp.org/MASTG/) as the test reference. Security reviews are run by `mobile:security-reviewer` (read-only) and recorded in `docs/audit/SECURITY.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/audit/SECURITY.md`). Findings cite `file:line`.

## 1. Core fact: the JS bundle is readable

- "Anything included in your code could be accessed in plain text by anyone inspecting the app bundle." Never put sensitive API keys in app code. Source: https://reactnative.dev/docs/security
- Hermes bytecode (`.hbc`) in release builds is a performance format, not protection. Treat everything shipped in JS as public. (Assumption based on the purpose described at https://reactnative.dev/docs/hermes; do not claim obfuscation.)
- `EXPO_PUBLIC_*` variables are inlined and "visible in plain-text in your compiled application". https://docs.expo.dev/guides/environment-variables/
- `react-native-config` / `react-native-dotenv` are for environment configuration such as endpoints, not secrets. https://reactnative.dev/docs/security
- Secrets that must stay secret go behind a server (orchestration layer) that adds the key on the server side. https://reactnative.dev/docs/security

Inspect: `grep -rnE "(api[_-]?key|secret|token|password|private)" src app` (adapt paths), `app.config.*`, `.env*` committed to git (`git ls-files | grep -E '^\.env'`), `eas.json` env blocks, `android/gradle.properties`, `ios/**/Info.plist`. Report secret **names and locations** only.

## 2. MASVS mapping

| MASVS group | React Native concern | What good looks like | Inspect |
|---|---|---|---|
| **STORAGE** | Tokens in AsyncStorage, Redux persist, MMKV without encryption, logs, crash reports | Tokens and keys in `expo-secure-store` or `react-native-keychain`; non-sensitive data only in AsyncStorage; nothing sensitive in logs or analytics | Storage calls, persist configs, `console.*`, analytics/crash SDK calls |
| **CRYPTO** | Home-made crypto in JS, hard-coded keys, `Math.random` for security values | Platform crypto via native modules or vetted libraries; keys in Keychain/Keystore; secure random source | Crypto imports, key literals |
| **AUTH** | Implicit OAuth flows, tokens in URLs, no refresh handling, biometrics as sole gate on JS boolean | OAuth 2 with PKCE (e.g. `react-native-app-auth` or the platform auth session), server-side session validation, biometric-bound keys (`requireAuthentication` in `expo-secure-store`) | Auth module, redirect handling |
| **NETWORK** | `http://` endpoints, ATS exceptions, Android cleartext allowed, pinning without rotation plan | HTTPS only; no broad ATS / cleartext exceptions; pinning only with a key-rotation plan | Base URLs, `Info.plist` ATS keys, Android network security config, `usesCleartextTraffic` |
| **PLATFORM** | Deep links carrying sensitive data, unvalidated routes, WebView misconfiguration, exported Android components, clipboard, screenshots of sensitive screens | Validated link handler, Universal/App Links for content, hardened WebViews, minimal exported components | Linking config, `AndroidManifest.xml`, WebView usage |
| **CODE** | Outdated native libs, dev settings in release, debuggable builds, vulnerable npm packages | Release builds non-debuggable, dev menu off, dependency audit tracked, supported RN/Expo version | `package.json`, lockfile, Gradle build types, schemes |
| **RESILIENCE** | Expectation that Hermes or minification protects logic | Sensitive logic on the server; optional integrity checks (platform attestation APIs) chosen by ADR | Architecture docs |
| **PRIVACY** | Undeclared data collection by JS SDKs, missing privacy manifests, permissions not reflected in declarations | Privacy manifests complete, App Privacy and Data safety forms match SDK behaviour | `PrivacyInfo.xcprivacy`, `ios.privacyManifests`, SDK list |

## 3. Secure storage

- Async Storage is unencrypted; do not use it for tokens or secrets. https://reactnative.dev/docs/security
- Libraries named by reactnative.dev: `expo-secure-store` and `react-native-keychain` (wrappers over Keychain / Keystore). Same source.
- `expo-secure-store` facts (https://docs.expo.dev/versions/latest/sdk/securestore/, verified 2026-12-09):
  - iOS Keychain; Android SharedPreferences encrypted with Keystore.
  - `keychainAccessible` (iOS) defaults to `WHEN_UNLOCKED`; `WHEN_UNLOCKED_THIS_DEVICE_ONLY` prevents migration via backup; `ALWAYS` and `AFTER_FIRST_UNLOCK_THIS_DEVICE_ONLY` are deprecated.
  - `requireAuthentication` ties access to biometrics/device auth; keys are invalidated when biometric enrolment changes, so handle unreadable values (re-login). Calls can throw on cancel; wrap in `try/catch`. Test on real devices.
  - Excluded from Android Auto Backup by Expo unless the app has its own backup config; then exclude it manually and set `configureAndroidBackup` to `false` in the plugin.
- Android `EncryptedSharedPreferences` (named on the reactnative.dev security page) is deprecated as of `androidx.security:security-crypto` 1.1.0 (https://developer.android.com/reference/androidx/security/crypto/EncryptedSharedPreferences, verified 2026-12-09). Do not recommend it for new code; prefer Android Keystore-backed storage. When evaluating a third-party storage library, check which Android mechanism it uses. Android-side detail: [../android-native/security.md](../android-native/security.md).
- Framework rule: code written under this framework never stores credentials in unencrypted storage (`${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`).

## 4. Network and TLS

- Always HTTPS. https://reactnative.dev/docs/security
- Certificate/public-key pinning reduces MITM risk but certificates expire (the RN page says every 1–2 years); a pinned app stops working when the server certificate changes unless backup pins and a rotation plan exist. Decide by ADR; prefer pinning public keys with backups and an update path. Same source.
- Pinning libraries are not named by reactnative.dev; evaluate any third-party pinning library like other native dependencies (New Architecture support, maintenance), and prefer platform configuration (Android network security config, iOS ATS / `NSPinnedDomains`) where it meets the need. Confirm key names in Apple/Android docs before writing them.
- No ATS-wide exceptions (`NSAllowsArbitraryLoads`) or Android cleartext traffic in release. Development-only exceptions (Metro on localhost) must not ship.

## 5. Deep links

- "Deep links are not secure and you should never send any sensitive information in them." Another app can register the same custom scheme; use Universal Links on iOS for secure content links. https://reactnative.dev/docs/security
- Validate in one handler: scheme/host allow-list, path allow-list, parameter types and lengths, and auth state before navigation. Reject unknown links to a safe screen.
- Never accept tokens, one-time codes or redirect URLs from deep links without server verification.
- OAuth redirects: use PKCE so an intercepted code cannot be exchanged. https://reactnative.dev/docs/security

## 6. WebViews (`react-native-webview`)

Third-party library. Prop facts from https://github.com/react-native-webview/react-native-webview/blob/master/docs/Reference.md (verified 2026-12-09):

| Prop | Default | Secure setting |
|---|---|---|
| `originWhitelist` | `http://*`, `https://*` | Restrict to the exact `https://` origins you load |
| `onShouldStartLoadWithRequest` | none | Block navigation outside the allow-list; open others in the system browser. Note: on Android not called for the first load |
| `javaScriptEnabled` | `true` | Set `false` when the content does not need JS |
| `allowFileAccess` (Android) | `false` | Keep `false` |
| `allowFileAccessFromFileURLs` / `allowUniversalAccessFromFileURLs` | `false` | Keep `false` |
| `mixedContentMode` (Android) | `never` | Keep `never` |
| `onMessage` | none | Setting it injects `window.ReactNativeWebView`; treat every message as untrusted input, validate schema and origin |
| `injectedJavaScript` | none | Never build it from untrusted strings |
| `webviewDebuggingEnabled` | `false` | Keep `false` in release (iOS 16.4+; earlier iOS always allow debugging) |
| `sharedCookiesEnabled` (iOS) | `false` | Enable only if required; document why |
| `incognito` | not set | Consider for flows that must not persist data |

Do not expose native capabilities to arbitrary web content through `onMessage` bridges.

## 7. Release configuration

- Release builds disable the in-app Dev Menu and bundle JS locally (iOS `Release` configuration). https://reactnative.dev/docs/publishing-to-app-store
- Android: release build type not `debuggable`; release signing config set; Metro/cleartext dev settings absent.
- Strip `console.*` in production with `babel-plugin-transform-remove-console` (reactnative.dev performance page) or an app logger that is silent in release; libraries may log too. https://reactnative.dev/docs/performance
- Never send tokens or personal data to crash/monitoring services. https://reactnative.dev/docs/security
- Android code shrinking: `enableProguardInReleaseBuilds` in `android/app/build.gradle` enables Proguard/R8 shrinking; each native library may need rules in `proguard-rules.pro`; test thoroughly. https://reactnative.dev/docs/signed-apk-android. Shrinking is not a security boundary.

## 8. OTA updates (EAS Update)

- `eas update` changes the JS and assets that users run without store review: it is **gate G8** and guarded by `guard.sh`. Run only through `/mobile:deploy ota` with explicit approval per update (procedure: `${CLAUDE_PLUGIN_ROOT}/skills/deploy/reference/ota.md`).
- Policy to record in `docs/release/`: which channels/branches exist, who may publish, how `runtimeVersion` ties updates to compatible binaries, rollback procedure, and that OTA updates must stay within store rules for interpreted code.
- Integrity: EAS Update code signing verifies each update's signature in the app. Available only on Production or Enterprise plans. Commands: `npx expo-updates codesigning:generate ...`, `npx expo-updates codesigning:configure ...`, `eas update --private-key-path <path>`. Config: `expo.updates.codeSigningCertificate`, `expo.updates.codeSigningMetadata` (`keyid`, `alg`). Keep the private key outside the repo (KMS or password manager); commit the certificate. Key generation and rotation are signing-material operations (safety rule 2, approval). https://docs.expo.dev/eas-update/code-signing/

## 9. Privacy manifests and declarations

- Apple lists **Hermes** among third-party SDKs that need a privacy manifest (and a signature when shipped as a binary). https://developer.apple.com/support/third-party-SDK-requirements/
- Expo: declare app-level required-reason API usage under `expo.ios.privacyManifests` (`NSPrivacyAccessedAPITypes` entries with `NSPrivacyAccessedAPIType` and `NSPrivacyAccessedAPITypeReasons`). Expo packages that use required-reason APIs ship their own PrivacyInfo file. Bare: add `PrivacyInfo.xcprivacy` to the app target in Xcode. Apple does not reliably parse privacy files from static CocoaPods dependencies, so their reasons may need copying into the app's manifest. https://docs.expo.dev/guides/apple-privacy/
- Key names: the framework's research doc lists Apple's privacy-manifest key names as Unverified from Apple's own page; the names above come from Expo's guide. Re-check Apple's documentation before release (delegate to `mobile:ios-specialist`).
- App Privacy (App Store Connect) and Play Data safety must include data collected by JS SDKs (analytics, crash, ads). Research doc §3–4.

## 10. Review checklist

- [ ] No secrets in JS, app config, `EXPO_PUBLIC_*`, committed `.env`, Gradle properties or plist files.
- [ ] Tokens only in secure storage; logout clears secure storage and in-memory state.
- [ ] HTTPS only; no release ATS/cleartext exceptions; pinning decision recorded.
- [ ] Deep link handler validates input; no sensitive data in links; OAuth uses PKCE.
- [ ] WebViews hardened per table above.
- [ ] Release builds: dev menu absent, not debuggable, console output stripped, no debug-only endpoints.
- [ ] OTA policy documented; code signing decision recorded.
- [ ] Privacy manifests and store declarations match dependencies.
- [ ] Dependency vulnerability scan run (`npm audit` read-only) and tracked; fixes need approval (`npm audit fix` is guarded).

## Sources

- https://mas.owasp.org/MASVS/
- https://mas.owasp.org/MASTG/
- https://reactnative.dev/docs/security
- https://reactnative.dev/docs/hermes
- https://reactnative.dev/docs/performance
- https://reactnative.dev/docs/publishing-to-app-store
- https://reactnative.dev/docs/signed-apk-android
- https://docs.expo.dev/guides/environment-variables/
- https://docs.expo.dev/versions/latest/sdk/securestore/
- https://docs.expo.dev/eas-update/code-signing/
- https://docs.expo.dev/guides/apple-privacy/
- https://developer.apple.com/support/third-party-SDK-requirements/
- https://github.com/react-native-webview/react-native-webview/blob/master/docs/Reference.md
- https://developer.android.com/reference/androidx/security/crypto/EncryptedSharedPreferences
