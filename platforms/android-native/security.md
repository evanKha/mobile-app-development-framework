# Native Android: security

Verified: 2026-12-09 against the sources listed in each section.

Applies to standalone Android apps and to the Android host of Capacitor, React Native and Flutter apps. Map each finding to an OWASP MASVS v2.1.0 group (https://mas.owasp.org/MASVS/); testing procedures are in the MASTG (https://mas.owasp.org/MASTG/). Write findings to `docs/audit/SECURITY.md` with group, file:line, severity and evidence.

## MASVS-STORAGE
- Tokens and credentials never go into plain `SharedPreferences`, DataStore, files or databases (safety rules). Encrypt them with a key held in the **Android Keystore**.
- **`EncryptedSharedPreferences` is deprecated** (androidx.security:security-crypto, deprecated in 1.1.0; the reference page says to use `android.content.SharedPreferences` instead). Do not introduce it in new code. Existing uses are recorded as findings and migrated only through an approved plan, because data encrypted with it must be read and re-written. Source: https://developer.android.com/reference/androidx/security/crypto/EncryptedSharedPreferences (verified 2026-12-09).
- Current guidance for key storage: Android Keystore, with stored data encrypted using a robust library such as Tink (https://developer.android.com/privacy-and-security/security-tips, verified 2026-12-09). Adding Tink is a dependency change (approval).
- Backup: Auto Backup includes shared preferences, `getFilesDir()`, databases and `getExternalFilesDir()` by default. Exclude files holding tokens or Keystore-encrypted data (the key does not move with the backup). Use `android:dataExtractionRules` (`<cloud-backup>` and `<device-transfer>` sections) for apps targeting API 31+, **and** `android:fullBackupContent` for devices on Android 11 and lower. `android:allowBackup` defaults to `true`; on API 31+ targets `allowBackup="false"` may not stop device-to-device transfer on some devices. Source: https://developer.android.com/guide/topics/data/autobackup (verified 2026-12-09).
- Avoid `MODE_WORLD_READABLE` / `MODE_WORLD_WRITEABLE`; keep sensitive files in internal storage.

## MASVS-CRYPTO
- `AndroidKeyStore` provider via `KeyGenerator` / `KeyPairGenerator` with `KeyGenParameterSpec`. Key material is non-exportable and can be bound to the TEE or StrongBox (`setIsStrongBoxBacked(true)`, catch `StrongBoxUnavailableException`). Do not use the Keystore on the main thread. Source: https://developer.android.com/privacy-and-security/keystore (verified 2026-12-09).
- No hard-coded keys, IVs or passwords. No custom crypto.

## MASVS-AUTH
- Server-side authorization for every protected action.
- Biometric gating: use a Keystore key that requires user authentication (`setUserAuthenticationParameters`) and unlock it through `BiometricPrompt` with a `CryptoObject`; a boolean "biometric passed" flag is not a control.

## MASVS-NETWORK
Source: https://developer.android.com/privacy-and-security/security-config (verified 2026-12-09).
- Network Security Configuration: `android:networkSecurityConfig="@xml/network_security_config"` on `<application>`.
- Cleartext (HTTP) is **disabled by default** for apps targeting API 28+. Flag any `cleartextTrafficPermitted="true"` (especially in `<base-config>`) and `android:usesCleartextTraffic="true"`; each needs a documented reason and domain scope.
- User-installed CAs are trusted by default only for apps targeting API 23 and lower. Debug-only trust anchors belong in `<debug-overrides>`, which applies only when `android:debuggable` is true.
- Pinning: `<pin-set>` with SHA-256 SPKI pins and **a backup pin**; an `expiration` avoids bricking old installs but weakens pinning. Record the rotation plan.
- Certificate Transparency: opt-in on API 36, enabled by default for apps targeting API 37.
- Flag custom `TrustManager`/`HostnameVerifier` code that accepts all certificates.

## MASVS-PLATFORM
- **Exported components**: apps targeting API 31+ must set `android:exported` explicitly on activities, services and receivers with intent filters (build fails otherwise). Set `true` only for the launcher activity and components meant for other apps; protect those with permissions. Providers: `exported="false"` unless sharing is intended. Sources: https://developer.android.com/about/versions/12/behavior-changes-12, https://developer.android.com/privacy-and-security/security-tips.
- **PendingIntent**: specify mutability for every `PendingIntent` (API 31+); prefer `FLAG_IMMUTABLE`. Lint reports `UnspecifiedImmutableFlag`.
- **Intents and deep links**: treat every extra and URI parameter as untrusted input. Validate scheme, host, path and parameters before navigating or acting; never forward an incoming intent unmodified (Android 12+ StrictMode can detect unsafe intent launches).
- **App Links**: intent filter with `android:autoVerify="true"`, `ACTION_VIEW`, categories `DEFAULT` and `BROWSABLE`, `http`/`https` scheme; host `https://<host>/.well-known/assetlinks.json` containing the package name and the **Play App Signing certificate** SHA-256 fingerprint (from Play Console, App signing page), plus the upload/debug fingerprints if those builds must verify. Check with `adb shell pm verify-app-links --re-verify <pkg>` then `adb shell pm get-app-links <pkg>` (state `verified`). Source: https://developer.android.com/training/app-links/verify-android-applinks (verified 2026-12-09). Custom URL schemes are not verified and can be claimed by any app: never pass tokens through them.
- **WebView**: do not call `setJavaScriptEnabled(true)` unless required; expose `addJavascriptInterface` only to content you ship or fully trust; restrict navigation to allowed origins; clear cache for sensitive content. Source: security-tips page.
- Request only needed permissions; check runtime permission results every time.

## MASVS-CODE
- `android:debuggable` must not be `true` in release builds (Play does not accept debuggable apps). Check the merged manifest of the release variant.
- `minSdk` and dependency versions: record known-vulnerable libraries from `./gradlew :app:dependencies` review; do not upgrade without approval.
- Validate data received from IPC, files, and the network before use (SQL via Room parameters, not string concatenation).

## MASVS-RESILIENCE
- R8 shrinking and obfuscation on release builds (see build-release.md). Obfuscation raises cost but does not protect secrets.
- Integrity checks (for example Play Integrity API) are a product decision; propose through an ADR, do not add silently.

## MASVS-PRIVACY
- Logging: no PII, tokens or request bodies in logs; limit logging in production builds (security-tips page). Search: `grep -rnE "Log\.(d|v|i|w|e)\(|println\(|printStackTrace" app/src/main`.
- Data safety form answers must cover the app and every SDK (see build-release.md).
- Exclude device-specific identifiers (for example push registration tokens) from backup.

## Secrets
- Never commit API keys (security-tips page). `local.properties`, `key.properties`, `keystore.properties`, `.env`, `google-services.json` and keystores are guarded or must be git-ignored. `BuildConfig` fields and `res/values` strings ship in the APK and are readable.
- Refer to secrets by name and location only.

## Review commands (read-only)
| Check | Command |
|---|---|
| Exported components | `grep -n "android:exported=\"true\"" -r app/src/*/AndroidManifest.xml` and inspect the merged manifest (`app/build/intermediates/merged_manifest*` after a build; exact path varies by AGP) |
| Cleartext | `grep -rn "cleartextTrafficPermitted=\"true\"\|usesCleartextTraffic=\"true\"" app/src` |
| Backup config | `grep -rn "allowBackup\|dataExtractionRules\|fullBackupContent" app/src/main/AndroidManifest.xml` |
| WebView risk | `grep -rn "setJavaScriptEnabled(true)\|addJavascriptInterface\|setAllowFileAccess" app/src` |
| Deprecated crypto storage | `grep -rn "EncryptedSharedPreferences\|MasterKey" app/src` |
| Debuggable | `grep -rn "debuggable" app/src app/build.gradle*` |

## Sources
- https://mas.owasp.org/MASVS/
- https://mas.owasp.org/MASTG/
- https://developer.android.com/privacy-and-security/security-tips
- https://developer.android.com/privacy-and-security/keystore
- https://developer.android.com/privacy-and-security/security-config
- https://developer.android.com/reference/androidx/security/crypto/EncryptedSharedPreferences
- https://developer.android.com/guide/topics/data/autobackup
- https://developer.android.com/about/versions/12/behavior-changes-12
- https://developer.android.com/training/app-links/verify-android-applinks
