# Native iOS: security

Verified: 2026-12-09 against the sources listed in each section.

iOS-specific controls mapped to OWASP MASVS v2.1.0 groups (https://mas.owasp.org/MASVS/, verified 2026-12-09 via `docs/research/mobile-platform-research.md`). Also used for the iOS host of Capacitor, React Native and Flutter apps. A full review is delegated to `mobile:security-reviewer`; this file is the iOS checklist it and other agents apply.

Never print, copy or commit secrets or signing material found during review. Report them by name and location only (safety rules).

## 1. Quick review procedure

| Step | Command / place | Looking for |
|---|---|---|
| Secrets in source | `grep -rnE '(api[_-]?key|secret|token|password)\s*[:=]' --include='*.swift' --include='*.plist' --include='*.xcconfig' --include='*.json' . \| grep -v /Pods/` | Hard-coded credentials. Report file:line, not the value |
| Insecure storage | `grep -rnE 'UserDefaults|@AppStorage|NSKeyedArchiver|write\(to:' --include='*.swift' .` | Tokens or personal data in unencrypted storage |
| Keychain use | `grep -rnE 'SecItemAdd|SecItemCopyMatching|kSecAttrAccessible|SecAccessControlCreateWithFlags' --include='*.swift' .` | Accessibility class and access control |
| ATS | `plutil -p <Info.plist>` → `NSAppTransportSecurity`; `INFOPLIST_KEY_` build settings | `NSAllowsArbitraryLoads`, exception domains |
| Logging | `grep -rnE '\bprint\(|NSLog\(|os_log\(|Logger\(' --include='*.swift' .` | Personal data or tokens in logs |
| Privacy manifests | `find . -name PrivacyInfo.xcprivacy` (app, extensions, SDKs) | Coverage of required-reason APIs and collected data |
| Entitlements | `plutil -p *.entitlements` | Unneeded capabilities, broad Keychain or App Group sharing |
| URL handling | `.onOpenURL`, `scene(_:openURLContexts:)`, `application(_:open:options:)` | Unvalidated input driving navigation or actions |
| WebViews | `WKWebView`, `evaluateJavaScript`, `WKScriptMessageHandler` | JS bridges exposing native actions, loading untrusted URLs |

## 2. MASVS-STORAGE

**Keychain** for tokens, credentials and keys. Accessibility values, most to least restrictive (https://developer.apple.com/documentation/security/item-attribute-keys-and-values, verified 2026-12-09):

| Value | Use |
|---|---|
| `kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly` | High-value secrets; item is removed if the passcode is removed |
| `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` | Default choice for session tokens used in the foreground |
| `kSecAttrAccessibleWhenUnlocked` | As above but migrates to a new device through encrypted backup |
| `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` | Tokens needed by background tasks or push handling |
| `kSecAttrAccessibleAfterFirstUnlock` | As above, migrates via backup |
| `kSecAttrAccessibleAlways`, `kSecAttrAccessibleAlwaysThisDeviceOnly` | **Deprecated. Do not use** |

- Prefer `...ThisDeviceOnly` for anything that authenticates the user, so it does not move to another device via backup.
- `kSecAttrAccessControl` (created with `SecAccessControlCreateWithFlags`, e.g. `.biometryCurrentSet` or `.userPresence`) binds an item to user presence. `kSecAttrSynchronizable` syncs an item through iCloud Keychain: do not set it for session tokens.
- Keychain items survive app deletion. On first launch after reinstall, decide whether to clear stale items (a flag in `UserDefaults` that is absent means "fresh install").
- Shared access groups (`keychain-access-groups` entitlement) only for app + its own extensions.

```swift
let query: [String: Any] = [
    kSecClass as String: kSecClassGenericPassword,
    kSecAttrService as String: "com.example.app.session",
    kSecAttrAccount as String: "refreshToken",
    kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
    kSecValueData as String: tokenData,
]
SecItemDelete(query as CFDictionary)                 // replace existing
let status = SecItemAdd(query as CFDictionary, nil)
guard status == errSecSuccess else { throw KeychainError(status) }
```

**Data Protection** for files. App-wide default through the Data Protection capability (`com.apple.developer.default-data-protection`: `NSFileProtectionComplete`, `NSFileProtectionCompleteUnlessOpen`, `NSFileProtectionCompleteUntilFirstUserAuthentication`, `NSFileProtectionNone`; https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.default-data-protection, verified 2026-12-09). Per file: `Data.write(to:options: .completeFileProtection)` or the `FileProtectionType` attribute. Files needed while the device is locked (background sync) cannot use complete protection: choose deliberately and document it.

**Other storage rules**
- `UserDefaults` / `@AppStorage` / `@SceneStorage`: unencrypted. Preferences only. Same for Capacitor Preferences and React Native AsyncStorage on iOS.
- Exclude re-creatable or sensitive caches from backup (`URLResourceValues.isExcludedFromBackup`).
- Clear sensitive data on logout: Keychain items, caches, `URLCache`, cookies (`HTTPCookieStorage`, `WKWebsiteDataStore`).
- Screenshots in the app switcher: hide sensitive screens when the scene becomes inactive (overlay on `.inactive`).
- Pasteboard: set an expiry or `localOnly` for sensitive copies (`UIPasteboard.setItems(_:options:)`).

## 3. MASVS-CRYPTO

- Use CryptoKit (`AES.GCM`, `ChaChaPoly`, `SHA256`, `P256`) or the Security framework; never custom crypto or deprecated algorithms (MD5/SHA-1 for security, ECB).
- Keys in the Keychain or the Secure Enclave (`SecureEnclave.P256`), never in code or plists.
- Random values from `SecRandomCopyBytes` / `SystemRandomNumberGenerator`.

## 4. MASVS-AUTH

- Server is the authority. Local biometrics (`LAContext.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, ...)`) is a UI gate only unless it unlocks a Keychain item protected by `SecAccessControl`. Prefer the Keychain-bound approach: a `true` from `evaluatePolicy` alone can be bypassed on a compromised device.
- Face ID needs `NSFaceIDUsageDescription` (required when using Face ID APIs; https://developer.apple.com/documentation/bundleresources/information-property-list/nsfaceidusagedescription, verified 2026-12-09).
- OAuth / OIDC: `ASWebAuthenticationSession` with PKCE; no embedded `WKWebView` login for third-party identity providers.
- Passkeys / Sign in with Apple: see [native-integration.md](native-integration.md).
- Session tokens: short-lived access token, refresh token in Keychain, refresh serialized in an `actor`, revoke on logout.

## 5. MASVS-NETWORK

**App Transport Security** is on by default. `NSAllowsArbitraryLoads = YES` disables ATS for all domains not listed in `NSExceptionDomains`, and **App Review requires a justification** when it is set (https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsallowsarbitraryloads, verified 2026-12-09).
- Never add a blanket `NSAllowsArbitraryLoads`. If a legacy host truly needs an exception, use a single entry under `NSExceptionDomains`, with a ticket to remove it.
- Cross-platform hosts: React Native debug builds and Capacitor live reload may add local-network exceptions; ensure they are not present in Release (compare Debug vs Release Info.plist / build settings).

**Certificate pinning** is optional and has operational risk (a certificate rotation can lock users out). Decide in an ADR with the backend owner. Options:
- Declarative: Info.plist `NSPinnedDomains` (iOS 14+), per domain `NSPinnedCAIdentities` and/or `NSPinnedLeafIdentities`, optional `NSIncludesSubdomains` (https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nspinneddomains, verified 2026-12-09). Pin CA/intermediate public keys and include a backup pin.
- Programmatic: `URLSessionDelegate` `urlSession(_:didReceive:completionHandler:)` evaluating the server trust. More error-prone; test failure paths.

## 6. MASVS-PLATFORM

- Deep links and URL schemes: validate host, path and parameters; never perform state-changing actions from a link without user confirmation; never accept tokens via custom schemes.
- `WKWebView`: load only allowed origins, limit `WKScriptMessageHandler` names and validate messages, disable JS where not needed. Do not expose generic "call any native function" bridges.
- Purpose strings and permissions: least privilege ([native-integration.md](native-integration.md)).
- Universal Links over custom schemes for anything security-relevant (domain ownership is proven by AASA).
- App extensions and App Groups: share the minimum.

## 7. MASVS-CODE

- Dependencies: record versions from `Package.resolved` / `Podfile.lock`; check advisories. Upgrades need approval (safety rule 6).
- Keep the deployment target and SDK current enough to receive OS security fixes (product decision, see [upgrades.md](upgrades.md)).
- Debug-only code (`#if DEBUG`, UI-test switches, logging of requests) must not ship: check the Release configuration build settings (`SWIFT_ACTIVE_COMPILATION_CONDITIONS`).
- Validate all external input (network JSON, URLs, pasteboard, files) with typed decoding.

## 8. MASVS-RESILIENCE

- Jailbreak detection, anti-debugging and obfuscation raise attacker cost but **can be bypassed** on a device the attacker controls. Use them only when the threat model requires it, never as the sole control. Server-side checks are the real boundary.
- App Attest / DeviceCheck (DeviceCheck framework) let a server assess requests from a genuine app instance; consider for fraud-sensitive APIs.
- Release builds strip symbols by default for App Store export (`stripSwiftSymbols`, see `xcodebuild -help`); keep dSYMs privately for crash symbolication ([build-release.md](build-release.md)).

## 9. MASVS-PRIVACY

**Logging**: the unified logging system redacts dynamic strings and complex objects by default and does not redact integers, floats and Booleans. Mark values explicitly: `logger.info("Order \(orderID, privacy: .public)")`, `\(email, privacy: .private)`, or hash masking. Apple advises limiting messages to static strings and numbers and redacting sensitive data (https://developer.apple.com/documentation/os/generating-log-messages-from-your-code, verified 2026-12-09). Never log tokens, even as `.private`. Remove `print` of user data.

**Privacy manifest** `PrivacyInfo.xcprivacy` in the app and in each extension or SDK that needs it. Top-level keys (https://developer.apple.com/documentation/bundleresources/privacy-manifest-files, verified 2026-12-09 through the page's JSON data):
- `NSPrivacyTracking` (Boolean): data used for tracking.
- `NSPrivacyTrackingDomains` (array): domains that engage in tracking, when tracking is true.
- `NSPrivacyCollectedDataTypes` (array of dictionaries): data types collected.
- `NSPrivacyAccessedAPITypes` (array of dictionaries): required-reason API categories used; each entry has `NSPrivacyAccessedAPIType` and `NSPrivacyAccessedAPITypeReasons` (https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api, verified 2026-12-09).

Required-reason APIs must be declared for new apps and updates since 1 May 2024, including in third-party SDKs; listed third-party SDKs need their own manifest, and a signature when shipped as binaries (https://developer.apple.com/news/upcoming-requirements/, https://developer.apple.com/support/third-party-SDK-requirements/, verified 2026-12-09). Capacitor, Cordova, Flutter, Hermes and Firebase are on that list.

Procedure: list APIs used (including `UserDefaults`, file timestamps, disk space, system boot time, active keyboards: category names are **Unverified** here, read Apple's required-reason page before writing them), pick the documented reason codes, and check every SDK ships a manifest. After archiving, Xcode's privacy report (Organizer → archive → Generate Privacy Report) summarises the aggregated manifests (Assumption: menu wording may differ by Xcode version).

**App Privacy details** in App Store Connect must match actual collection, including third-party SDK data, are required for new apps and updates, and can be changed without a new build (https://developer.apple.com/app-store/app-privacy-details/, verified 2026-12-09). Editing them is a store action for the user or release-manager.

**App Tracking Transparency**: tracking requires `ATTrackingManager` authorisation and `NSUserTrackingUsageDescription`.

## 10. Store guidelines with security impact

- **5.1.1(v)**: apps that support account creation must offer in-app account deletion (https://developer.apple.com/app-store/review/guidelines/, verified 2026-12-09). Deletion removes server data, not just local state.
- **4.8**: apps using third-party/social login for the primary account must also offer an equivalent privacy-preserving login option (same source; exceptions listed in the guideline).

## 11. Secrets not in the binary

Anything in the app bundle (Info.plist, xcconfig values compiled in, string constants, `GoogleService-Info.plist`) is readable by anyone with the IPA. Treat client identifiers as public; keep real secrets (API secret keys, signing keys, APNs keys, App Store Connect keys) on the server or in the CI secret store. xcconfig files with environment values: commit a `*.xcconfig.example` with names only; keep real values out of git.

## Sources

- https://mas.owasp.org/MASVS/
- https://mas.owasp.org/MASTG/
- https://developer.apple.com/documentation/security/item-attribute-keys-and-values
- https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.default-data-protection
- https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsallowsarbitraryloads
- https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nspinneddomains
- https://developer.apple.com/documentation/bundleresources/information-property-list/nsfaceidusagedescription
- https://developer.apple.com/documentation/os/generating-log-messages-from-your-code
- https://developer.apple.com/documentation/bundleresources/privacy-manifest-files
- https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api
- https://developer.apple.com/news/upcoming-requirements/
- https://developer.apple.com/support/third-party-SDK-requirements/
- https://developer.apple.com/app-store/app-privacy-details/
- https://developer.apple.com/app-store/review/guidelines/
