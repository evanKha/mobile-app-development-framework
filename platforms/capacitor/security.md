# Capacitor: security

Verified: 2026-12-09 against the sources listed in each section.

Capacitor-specific security guidance mapped to OWASP MASVS v2 control groups (MASVS-STORAGE, -CRYPTO, -AUTH, -NETWORK, -PLATFORM, -CODE, -RESILIENCE, -PRIVACY; https://mas.owasp.org/MASVS/). A Capacitor app has the attack surface of a web app **plus** the native shell **plus** the bridge between them. Deep reviews go to `mobile:security-reviewer`; findings go to `docs/audit/SECURITY.md`. Never print secret values while reviewing: refer to them by name and location.

## Quick review commands (read-only)

| Purpose | Command |
|---|---|
| Config risk flags | `grep -nE "url\|cleartext\|allowNavigation\|allowMixedContent\|webContentsDebuggingEnabled\|loggingBehavior\|androidScheme\|hostname" capacitor.config.*` |
| Tokens in unencrypted storage | `grep -rnE "Preferences\.set\|localStorage\.setItem\|sessionStorage\.setItem" src/` then read each hit |
| Secrets in the web bundle | search the built `webDir` for key-like strings and env variable names (report names, not values) |
| Debuggable / cleartext on Android | `grep -nE "debuggable\|usesCleartextTraffic\|networkSecurityConfig" android/app/src/main/AndroidManifest.xml android/app/build.gradle` |
| Release shrinking (v9) | `grep -nA5 "release" android/app/build.gradle` (look for `minifyEnabled`) |
| Exported components / deep link filters | read `<activity>`, `<intent-filter>`, `android:exported` in `AndroidManifest.xml` |
| iOS ATS exceptions / URL schemes | read `NSAppTransportSecurity`, `CFBundleURLTypes` in `ios/App/App/Info.plist` |
| Plugin inventory | `npx cap ls` |

## MASVS-STORAGE

- `@capacitor/preferences` uses UserDefaults / SharedPreferences. **Treat it as unencrypted. Never store tokens, secrets or personal data in it** (https://capacitorjs.com/docs/apis/preferences; framework safety rule).
- `localStorage`, `sessionStorage`, IndexedDB and cookies in the WebView are unencrypted app data. Same rule.
- There is **no official secure-storage plugin** (https://capacitorjs.com/docs/apis). Options:
  1. Keep the token **in memory only** and re-authenticate on launch (recommended by https://capacitorjs.com/docs/guides/security when persistence is not needed).
  2. A vetted plugin wrapping iOS Keychain Services and Android Keystore. The security guide mentions a community Keychain plugin and the Capacitor team's commercial Identity Vault. Any such plugin is **community / third-party or commercial**: evaluate it (maintenance, SPM support, accessibility class / key protection options, backup behaviour) and get approval before adding it. Do not cite versions you have not verified.
  3. A local custom plugin using Keychain (`kSecClass...` APIs) and Android Keystore-backed encryption, written by `mobile:ios-specialist` / `mobile:android-specialist` and reviewed by `mobile:security-reviewer`. See [native-integration.md](native-integration.md).
  - Android: base it on the Android Keystore (with Tink for data encryption, per Android security guidance). Do **not** propose `EncryptedSharedPreferences` as current: it is deprecated as of `androidx.security:security-crypto` 1.1.0 (https://developer.android.com/reference/androidx/security/crypto/EncryptedSharedPreferences, verified 2026-12-09). When evaluating a third-party secure-storage plugin, check whether it still depends on it. Details: `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/security.md`.
  - iOS: Keychain with an accessibility class that matches the threat model (for example, this-device-only classes for tokens that must not migrate via backup). Details: `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/security.md`.
- Files: put sensitive files in app-private directories, never public/external storage; delete caches containing personal data on logout.
- Backups: decide whether app data may be included in device/cloud backups; exclude secrets.
- Logout and account deletion must clear Keychain/Keystore entries, Preferences, WebView storage and files.

## MASVS-CRYPTO

- Do not implement crypto in JavaScript for data-at-rest keys; keys belong in Keychain/Keystore.
- No hard-coded keys or IVs in the web bundle (the bundle ships as readable files inside the app package).
- Use platform crypto through a reviewed plugin or a local plugin; WebCrypto is acceptable for in-memory operations where the key never needs to persist.

## MASVS-AUTH

- OAuth 2: "PKCE must be used for oAuth2 in Capacitor apps" (https://capacitorjs.com/docs/guides/security). Run the authorization step in the system browser or a vetted auth plugin (not inside the app WebView) and redirect via Universal/App Links rather than custom schemes where possible.
- No client secrets in the app. Server-side token exchange for confidential flows.
- Re-validate session on `resume`. Biometric gating requires a native implementation tied to Keychain/Keystore access control; a JS-only "biometric passed" boolean is not a security control.

## MASVS-NETWORK

- HTTPS only (https://capacitorjs.com/docs/guides/security).
- `server.cleartext` (default `false`) and `android.allowMixedContent` (default `false`) are "not intended for use in production" (https://capacitorjs.com/docs/config). Release config must not enable them.
- `server.url` loads an external URL into the WebView and is "not intended for use in production". A shipped `server.url` means the app runs whatever that server serves, with full plugin access. **Release blocker.**
- Android: check for `android:usesCleartextTraffic="true"` or a permissive network security config. iOS: check `NSAppTransportSecurity` exceptions in `Info.plist`; each needs a justification.
- Certificate pinning is optional and risky (rotation can brick the app). Decide by threat model and record an ADR; implement natively, not in JS.
- If `CapacitorHttp` is enabled, requests leave through native stacks; review cookie handling (https://capacitorjs.com/docs/apis/http).

## MASVS-PLATFORM (WebView, bridge, deep links)

**WebView configuration** (option names and defaults from https://capacitorjs.com/docs/config):

| Option | Production value | Why |
|---|---|---|
| `server.url` | unset | Remote code with plugin access |
| `server.cleartext` | `false` | Plain HTTP |
| `server.allowNavigation` | `[]` or a minimal, exact list of hosts you control | Every allowed origin can load inside the app's WebView with access to the bridge. Never wildcards for third-party domains |
| `server.androidScheme` | `https` (default). Do not change on an existing app without a migration plan | Changing scheme/host changes origin, cookies and storage |
| `server.hostname` | `localhost` (default) unless a documented need (e.g. credential autofill guide) | Same |
| `android.allowMixedContent` | `false` | Mixed content |
| `android.webContentsDebuggingEnabled`, `ios.webContentsDebuggingEnabled` | `false`/unset for release | Remote inspection of release builds. Debug builds are inspectable by default |
| `ios.limitsNavigationsToAppBoundDomains` | consider `true` with `WKAppBoundDomains` | Restricts navigation to listed domains |
| `loggingBehavior` | `'production'` or `'none'` for release builds; default is `debug` | Docs: logging "can leak information on device if enabled in released builds" |

**Content Security Policy.** Add a CSP `<meta http-equiv="Content-Security-Policy" ...>` in `index.html` (https://capacitorjs.com/docs/guides/security). Start from `default-src 'self'`, add only the API, image and font origins you need, avoid `'unsafe-eval'`, and avoid `'unsafe-inline'` scripts where the framework allows it. Test on both platforms: the local origin differs (`capacitor://localhost` vs `https://localhost` by default).

**JS bridge exposure.** Any script running in the WebView can call every registered plugin. Therefore:
- XSS in a Capacitor app is equivalent to native code access through the installed plugins. Sanitise HTML, avoid `innerHTML`/`bypassSecurityTrust*`/`dangerouslySetInnerHTML` with untrusted data, and pin third-party scripts (or self-host them).
- Do not load third-party web content inside the app WebView. Open it in the system browser or an in-app browser plugin.
- Keep plugin methods narrow; validate every argument natively (type, range, path allowlists). Never expose "execute", "eval", raw SQL or arbitrary file-path APIs to JS.
- Remove unused plugins (`includePlugins` can allowlist plugins during sync: https://capacitorjs.com/docs/config).

**Deep links** (see [architecture.md](architecture.md)): validate host/path/params against an allowlist; never perform state-changing actions directly from a link; prefer Universal/App Links over custom schemes, which other apps can claim (https://capacitorjs.com/docs/guides/security). Android: check that only intended activities are `android:exported="true"`.

**Screens:** hide sensitive content in the app switcher (official Privacy Screen plugin exists: https://capacitorjs.com/docs/apis).

## MASVS-CODE

- Release builds: Android must not be `debuggable`; iOS archive uses the Release configuration.
- **v9 Android: R8 is on by default for release builds** (`minifyEnabled true` in the release block; `minifyEnabled false` opts out) (https://capacitorjs.com/docs/updating/9-0). Keep it on; fix keep rules rather than disabling it. Keep the mapping file for crash deobfuscation (not in the repo if it reveals internals you treat as sensitive).
- Keep `@capacitor/*` and plugins current within the major; run `npm audit` (read-only) and record findings. `npm audit fix` is a dependency change and needs approval.
- Production web build: minified, no source maps shipped in `webDir` unless deliberately chosen (they reveal source). Do not ship `--inline` source maps in release.
- Strip debug menus and feature flags that bypass auth from release builds.
- `console.log` of tokens, PII or full API responses: remove. Native logs (`print`/`NSLog`/`Log.d`) likewise.

## MASVS-RESILIENCE

- The web bundle is readable from the app package; obfuscation of JS raises effort only slightly. Never rely on client-side checks for authorisation.
- Root/jailbreak detection, integrity checks (Play Integrity, App Attest) require native code or third-party plugins and server-side verification. Use only if the threat model requires it (ADR).

## MASVS-PRIVACY

- **Apple privacy manifest.** Capacitor is on Apple's list of commonly used third-party SDKs that need a privacy manifest (https://developer.apple.com/support/third-party-SDK-requirements/). Apps that use required-reason APIs must declare reasons. The Capacitor guide names `@capacitor/preferences` (UserDefaults) and `@capacitor/filesystem` as plugins that may require the app's `PrivacyInfo.xcprivacy`, and shows an example using `NSPrivacyAccessedAPITypes` → `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1` (https://capacitorjs.com/docs/ios/privacy-manifest). Confirm key names and reason codes against Apple's documentation before release (the research doc lists Apple's key names as Unverified because Apple's page could not be read).
- Each third-party plugin and analytics SDK must be reflected in App Store App Privacy details and the Google Play Data safety form (see `${CLAUDE_PLUGIN_ROOT}/docs/research/mobile-platform-research.md`).
- Request permissions just in time, with accurate purpose strings.
- Account deletion must be available in-app when account creation is (App Review Guideline 5.1.1(v), per the research doc).

## Release security checklist (input to gate G6)

- [ ] No `server.url`; `cleartext`, `allowMixedContent` false; `allowNavigation` minimal.
- [ ] WebView debugging off in release; `loggingBehavior` not `debug`.
- [ ] No tokens/secrets in Preferences, localStorage, IndexedDB, web bundle or config.
- [ ] CSP present and tested on both platforms.
- [ ] Deep link handlers validate input; AASA/assetlinks match production identifiers.
- [ ] Android release: not debuggable, R8 on (v9), exported components reviewed.
- [ ] iOS: ATS exceptions justified; privacy manifest present and accurate.
- [ ] Plugin inventory reviewed; unused plugins removed.

## Sources

- https://mas.owasp.org/MASVS/
- https://capacitorjs.com/docs/guides/security
- https://capacitorjs.com/docs/config
- https://capacitorjs.com/docs/apis
- https://capacitorjs.com/docs/apis/preferences
- https://capacitorjs.com/docs/apis/http
- https://capacitorjs.com/docs/ios/privacy-manifest
- https://capacitorjs.com/docs/updating/9-0
- https://developer.apple.com/support/third-party-SDK-requirements/
- https://developer.android.com/reference/androidx/security/crypto/EncryptedSharedPreferences
