# MASVS review checklist

Reference standard: OWASP MASVS, latest release **v2.1.0** (https://github.com/OWASP/masvs/releases). Control groups: https://mas.owasp.org/MASVS/ . Test procedures: OWASP MASTG, https://mas.owasp.org/MASTG/ (version checked at review time).

Control IDs and statements below were read on 2026-12-09 from the control files in https://github.com/OWASP/masvs/tree/master/controls (24 files) and match the control list on https://mas.owasp.org/MASVS/ . Each control has a page at `https://mas.owasp.org/MASVS/controls/<ID>/`. Statements are quoted; the "Check" lists are this framework's working checklist, not OWASP text. Re-read the control page if a finding depends on its exact wording.

Platform-specific files, APIs and pitfalls: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/security.md` for each detected platform.

For every item, record evidence (`file:line`, config key, command output) and classify as Finding, Potential risk or Verified vulnerability (see `${CLAUDE_PLUGIN_ROOT}/templates/audit/SECURITY.md`).

## MASVS-STORAGE
- **MASVS-STORAGE-1** "The app securely stores sensitive data."
- **MASVS-STORAGE-2** "The app prevents leakage of sensitive data."

Check:
- Inventory of sensitive data stored on device (tokens, credentials, PII, health, payment, location history) and where each lives.
- Tokens and credentials only in Keychain / Keystore-backed storage. Not in `UserDefaults`, `SharedPreferences`, `AsyncStorage`, Capacitor Preferences, plain files, SQLite without encryption, or web `localStorage` inside a WebView (framework rule, see `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`).
- Keychain accessibility class / Keystore key properties appropriate to the data.
- Leakage paths: logs and crash reports in release builds, analytics events, clipboard, screenshots / app switcher snapshot of sensitive screens, keyboard caches on sensitive fields, backups (iCloud / Android Auto Backup rules), files in shared or public storage, temporary files, caches of HTTP responses.

## MASVS-CRYPTO
- **MASVS-CRYPTO-1** "The app employs current strong cryptography and uses it according to industry best practices."
- **MASVS-CRYPTO-2** "The app performs key management according to industry best practices."

Check:
- Platform crypto APIs or well-maintained libraries, not hand-rolled algorithms. No deprecated algorithms or modes for security purposes, no static IVs or nonces, secure random sources.
- No hardcoded keys or keys derived from constants in the app. Keys generated and kept in Keychain / Keystore (hardware-backed where available).

## MASVS-AUTH
- **MASVS-AUTH-1** "The app uses secure authentication and authorization protocols and follows the relevant best practices."
- **MASVS-AUTH-2** "The app performs local authentication securely according to the platform best practices."
- **MASVS-AUTH-3** "The app secures sensitive operations with additional authentication."

Check:
- OAuth 2.0 / OIDC: authorization code with PKCE through the system browser (not an embedded WebView); no client secret in the app.
- Access token lifetime, refresh token rotation and revocation on sign-out (server behaviour: ask or mark Potential risk).
- Authorisation enforced on the server for every request; client-side role checks are not relied on.
- Biometric / device-credential gating bound to a Keychain / Keystore key, not a boolean flag in app code.
- Step-up authentication for sensitive operations (payment, changing email or password, deleting the account) where the product needs it.

## MASVS-NETWORK
- **MASVS-NETWORK-1** "The app secures all network traffic according to the current best practices."
- **MASVS-NETWORK-2** "The app performs identity pinning for all remote endpoints under the developer's control."

Check:
- HTTPS only. iOS ATS exceptions in `Info.plist` justified and scoped. Android cleartext disabled and `network_security_config` reviewed; no user-CA trust in release builds unless justified.
- No custom trust managers, hostname verifiers or `URLSession` delegates that accept every certificate.
- Pinning: present or deliberately not used. If not used, record the decision (ADR) rather than a finding, unless the user's requirements demand it. If used, a pin rotation plan exists.
- WebView and hybrid apps: mixed content blocked; `server.url` / live-reload settings not in release config (Capacitor).

## MASVS-PLATFORM
- **MASVS-PLATFORM-1** "The app uses IPC mechanisms securely."
- **MASVS-PLATFORM-2** "The app uses WebViews securely."
- **MASVS-PLATFORM-3** "The app uses the user interface securely."

Check:
- Deep links: Universal Links / App Links verified (`apple-app-site-association`, `assetlinks.json`); custom schemes treated as untrusted input; parameters validated before navigation or actions.
- Android exported components (`android:exported`), intent filters, content providers, pending intents. iOS app extensions, app groups, pasteboard, URL scheme handlers.
- WebViews: only trusted origins loaded; navigation allow-list (`allowNavigation` in Capacitor); JavaScript bridge exposes only needed methods; file access settings; remote content never gets bridge access; CSP for bundled web content.
- UI: sensitive fields masked, secure text entry, overlay / tapjacking protection where relevant, sensitive data hidden from app switcher snapshots.

## MASVS-CODE
- **MASVS-CODE-1** "The app requires an up-to-date platform version."
- **MASVS-CODE-2** "The app has a mechanism for enforcing app updates."
- **MASVS-CODE-3** "The app only uses software components without known vulnerabilities."
- **MASVS-CODE-4** "The app validates and sanitizes all untrusted inputs."

Check:
- Minimum OS versions (deployment target, `minSdk`) and whether they are still supported by the vendor.
- Minimum-supported-app-version check or forced-update mechanism (see `/mobile:api-design` versioning).
- Dependency advisories from read-only audit commands; outdated native SDKs; abandoned plugins.
- Input validation for deep-link parameters, push payloads, QR codes, files, WebView messages, server responses used in queries or HTML.
- Release builds: debug flags off, debuggable false, verbose logging off, dev menus and test endpoints removed, source maps not shipped publicly unless intended.
- Secrets in the repository or bundled JS (`.env` inlined at build time is public to anyone with the app).

## MASVS-RESILIENCE
- **MASVS-RESILIENCE-1** "The app validates the integrity of the platform."
- **MASVS-RESILIENCE-2** "The app implements anti-tampering mechanisms."
- **MASVS-RESILIENCE-3** "The app implements anti-static analysis mechanisms."
- **MASVS-RESILIENCE-4** "The app implements anti-dynamic analysis techniques."

Apply only when the user states the app needs these defences (for example high-value financial or DRM content). Otherwise mark "not required — <reason>". Check what exists (root/jailbreak detection, platform attestation services, obfuscation such as R8 on Android, debugger detection) and whether server-side decisions rely on it. Never present resilience controls as a substitute for server-side security.

## MASVS-PRIVACY
- **MASVS-PRIVACY-1** "The app minimizes access to sensitive data and resources."
- **MASVS-PRIVACY-2** "The app prevents identification of the user."
- **MASVS-PRIVACY-3** "The app is transparent about data collection and usage."
- **MASVS-PRIVACY-4** "The app offers user control over their data."

Check:
- Each permission requested is needed by a feature in scope; requested in context, not at launch. Usage description strings (`NS*UsageDescription`) are accurate.
- Third-party SDKs: what each collects; consent before analytics or advertising where required.
- Identifiers: advertising and device identifiers used only with consent and declared.
- Declarations match behaviour (facts below). Data deletion and export paths exist.

### Privacy declaration facts (verified 2026-12-09)
| Fact | Source |
|---|---|
| Required-reason APIs must be declared in privacy manifests for new apps and updates, including in third-party SDKs | https://developer.apple.com/news/upcoming-requirements/ (from research doc) |
| Listed third-party SDKs (including Capacitor, Cordova, Flutter, Hermes, Firebase) need a privacy manifest, and a signature when shipped as binaries | https://developer.apple.com/support/third-party-SDK-requirements/ (from research doc) |
| App Privacy details in App Store Connect are required for new apps and updates and must include third-party SDK data | https://developer.apple.com/app-store/app-privacy-details/ (from research doc) |
| Google Play Data safety form is required for all published apps, including apps collecting no data; internal-testing-only apps are exempt; SDK data must be disclosed | https://support.google.com/googleplay/android-developer/answer/10787469 (from research doc) |
| Apple guideline 5.1.1(v): apps that support account creation must offer in-app account deletion | https://developer.apple.com/app-store/review/guidelines/ (from research doc) |
| Google Play: apps that let users create an account from within the app must provide an in-app path and a web resource to request account and associated data deletion; associated data must be deleted, retention for reasons such as security, fraud prevention or regulatory compliance must be disclosed | https://support.google.com/googleplay/android-developer/answer/13327111 (WebFetch 2026-12-09) |

### Unverified
- Privacy manifest key names. The Apple page did not return text when fetched. Open https://developer.apple.com/documentation/bundleresources/privacy-manifest-files in a browser before citing keys.
- Whether the `master` branch control files differ in wording from the v2.1.0 release tag. The IDs match the published site.
