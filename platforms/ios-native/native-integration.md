# Native iOS: native integration

Verified: 2026-12-09 against the sources listed in each section.

Capabilities, entitlements, permissions and system integrations. Applies to native apps and to native code inside Capacitor / React Native / Flutter iOS hosts.

## 1. When to hand off to ios-specialist

Delegate to `mobile:ios-specialist` (read `${CLAUDE_PLUGIN_ROOT}/agents/ios-specialist.md`) when a change:
- adds or removes a capability or entitlement, a background mode, or an app extension target;
- touches signing, the bundle identifier, team, or App ID configuration (also needs explicit approval, safety rules 2 and 3);
- adds a permission (purpose string + privacy manifest + App Privacy details review);
- bridges native code into a cross-platform app (Capacitor plugin, React Native module, Flutter platform channel);
- involves push, StoreKit, Sign in with Apple, HealthKit, or Keychain sharing.
Shared JS/TS/Dart code stays with `mobile:mobile-developer`; store submission stays with `mobile:release-manager`.

## 2. Capabilities and entitlements

A capability is enabled in Xcode (Signing & Capabilities). Xcode writes the entitlement into the target's `.entitlements` file (`CODE_SIGN_ENTITLEMENTS`) and, with automatic signing, updates the App ID in the developer account. The entitlement in the signed binary must be allowed by the provisioning profile, or signing/installation fails.

| Capability | Entitlement key | Value | Source (verified 2026-12-09) |
|---|---|---|---|
| Push Notifications | `aps-environment` | `development` or `production` (string) | https://developer.apple.com/documentation/bundleresources/entitlements/aps-environment |
| Associated Domains | `com.apple.developer.associated-domains` | array of `<service>:<domain>` (e.g. `applinks:example.com`, `webcredentials:example.com`) | https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.associated-domains |
| Sign in with Apple | `com.apple.developer.applesignin` | array, value `Default` | https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.applesignin |
| Data Protection | `com.apple.developer.default-data-protection` | `NSFileProtectionComplete`, `NSFileProtectionCompleteUnlessOpen`, `NSFileProtectionCompleteUntilFirstUserAuthentication`, `NSFileProtectionNone` | https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.default-data-protection |

Other capabilities (App Groups, Keychain Sharing, iCloud, HealthKit, Background Modes, In-App Purchase): enable them through Xcode's capability editor and read the key from the generated `.entitlements` diff rather than typing it from memory.

Checks an agent can run:
- `find . -name '*.entitlements' -not -path '*/Pods/*' -exec plutil -p {} \;` (read-only).
- Entitlements actually signed into a built app: `codesign -d --entitlements - <path>/<App>.app` (read-only).
- Profile contents (expiry, entitlements): `security cms -D -i <profile>.mobileprovision` prints the plist. Read-only; report names and dates only, never copy certificates.

Rules:
- Every entitlement needs a feature that uses it. Remove unused ones only with approval (it changes signing).
- `aps-environment` is set by signing: Development profiles yield `development`, distribution profiles `production`. A mismatch between server environment and token origin is a common push failure.
- App Groups and Keychain access groups must be identical across the app and its extensions that share data.

## 3. Info.plist purpose strings and permission flows

Every API that triggers a system permission prompt needs its `NS*UsageDescription` key. A missing key typically crashes the app when the protected API is called, and App Review questions vague strings. Example: `NSFaceIDUsageDescription` is "required if your app uses APIs that access Face ID" (https://developer.apple.com/documentation/bundleresources/information-property-list/nsfaceidusagedescription, verified 2026-12-09).

Common keys (confirm each against the Information Property List reference before adding): `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription`, `NSContactsUsageDescription`, `NSCalendarsUsageDescription`, `NSBluetoothAlwaysUsageDescription`, `NSFaceIDUsageDescription`, `NSUserTrackingUsageDescription`, `NSLocalNetworkUsageDescription`.

Where to look: `Info.plist` and, when `GENERATE_INFOPLIST_FILE = YES`, build settings named `INFOPLIST_KEY_<Key>`. For localised apps, also `InfoPlist.xcstrings` / `InfoPlist.strings`.

Audit procedure:
1. List permission APIs used: `grep -rnE 'AVCaptureDevice|PHPhotoLibrary|CLLocationManager|CNContactStore|EKEventStore|CBCentralManager|LAContext|ATTrackingManager|UNUserNotificationCenter' --include='*.swift' --include='*.m' .` (also check third-party SDKs).
2. Map each to its purpose string. Missing string = crash; string without use = review question.
3. The string states the user benefit in plain language ("Scan receipts with the camera to add expenses"), not "This app needs camera access".

Permission flow pattern:
- Ask in context, right before the feature needs it, after a short in-app explanation. Never on first launch without context.
- Read the current status first (`authorizationStatus`), handle `.denied` / `.restricted` with a path to Settings (`UIApplication.openSettingsURLString`), and keep the app usable without the permission.
- Location: request when-in-use first; "always" only with a clear feature need.
- Tracking (`ATTrackingManager`): required before accessing the advertising identifier or tracking across apps; declare tracking in the privacy manifest and App Privacy details.
- Simulator testing: `xcrun simctl privacy booted grant|revoke|reset <service> <bundle id>`. Services listed by `xcrun simctl help privacy` (Xcode 27.1) include `all`, `calendar`, `contacts`, `contacts-limited`, `location`, `location-always`, `photos`, `photos-add`, `media-library`, `microphone`, `motion`, `reminders`, `siri`. Camera is not in that list: test camera prompts on a device.

## 4. Push notifications (APNs)

1. Capability Push Notifications (`aps-environment`). For silent/background push also `UIBackgroundModes` → `remote-notification`.
2. Request permission with `UNUserNotificationCenter.current().requestAuthorization(options:)` at a meaningful moment.
3. Call `UIApplication.shared.registerForRemoteNotifications()`; receive the token in `application(_:didRegisterForRemoteNotificationsWithDeviceToken:)` (SwiftUI apps need `@UIApplicationDelegateAdaptor`). Send the token to the backend over HTTPS with the environment (sandbox/production).
4. Handle foreground presentation and taps with a `UNUserNotificationCenterDelegate`; route taps through the deep-link router.
5. Rich content or end-to-end encrypted payloads: Notification Service Extension.
6. Server side uses an APNs auth key (`.p8`) or certificate. That key is signing material: never in the repo, never printed (safety rule 2). Refer to it by name and secret-store location.

Testing: `xcrun simctl push booted <bundle id> payload.json` sends a simulated notification (payload needs an `aps` key, max 4096 bytes per `xcrun simctl help push`, Xcode 27.1). Token registration and real delivery need a device.

Cross-platform hosts: Capacitor `@capacitor/push-notifications`, React Native libraries and Firebase Messaging all still need the same entitlement and AppDelegate wiring; check the plugin's iOS setup steps.

## 5. Sign in with Apple

- Capability `com.apple.developer.applesignin`; UI via `SignInWithAppleButton` (AuthenticationServices) or `ASAuthorizationAppleIDProvider`.
- Send the identity token and authorization code to the backend; the backend validates them with Apple. Store only your own session token, in the Keychain.
- Email and name are returned only on first authorisation; persist them server-side then.
- Handle credential revocation: check `getCredentialState(forUserID:)` at launch and observe the revocation notification.
- Account deletion (guideline 5.1.1(v)) must also revoke Apple tokens server-side when the account used Sign in with Apple; confirm the current requirement in the guidelines before release.
- Guideline 4.8: an app that uses third-party or social login for the primary account must also offer an equivalent privacy-preserving login option (https://developer.apple.com/app-store/review/guidelines/, verified 2026-12-09). Whether the text names Sign in with Apple explicitly is Unverified.

## 6. StoreKit 2 (in-app purchases, high level)

Types (https://developer.apple.com/documentation/storekit/in-app-purchase, verified 2026-12-09): `Product.products(for:)` loads products configured in App Store Connect; `Product.purchase(options:)` starts a purchase and returns `Product.PurchaseResult`; `Transaction.currentEntitlements` lists active entitlements; `Transaction.updates` emits transactions created outside the app or on other devices; `VerificationResult` carries StoreKit's JWS verification result.

Pattern:
- Start a `Transaction.updates` listener early in the app's life and keep it running.
- Unlock content only for `.verified` transactions, then finish the transaction. Optionally verify on your server.
- Derive entitlement state from `Transaction.currentEntitlements` on launch, not from a local flag in `UserDefaults`.
- Test with a StoreKit configuration file (`.storekit`) in the scheme and with sandbox accounts. Product setup, pricing and agreements in App Store Connect are store actions for the user.
- Digital goods sold inside iOS apps are governed by App Review guideline 3.1; read the current text before designing payment flows.

## 7. App extensions and widgets

- Each extension is its own target and bundle ID (`<app id>.<suffix>`), its own Info.plist (`NSExtension`), entitlements and provisioning profile. Adding one is a signing change (approval).
- Share data via an App Group container or shared Keychain access group, never by duplicating secrets.
- Extensions have tight memory and time limits; keep them small and avoid heavy dependencies.
- Widgets (WidgetKit): timelines refresh on a system budget; reload with `WidgetCenter.shared.reloadTimelines(ofKind:)` after data changes.
- Each extension that uses required-reason APIs needs its own privacy manifest coverage.

## 8. UIKit interop

- UIKit view in SwiftUI: `UIViewRepresentable` (`makeUIView`, `updateUIView`, a `Coordinator` for delegates). For controllers: `UIViewControllerRepresentable`.
- SwiftUI in UIKit: `UIHostingController(rootView:)`; add as a child view controller.
- `updateUIView` runs often; make it idempotent and cheap.
- Keep UIKit delegates `@MainActor`; under Swift 6 mode, many UIKit protocols are main-actor isolated.

## 9. Cross-platform bridges (pointer)

- Capacitor: Swift plugins (`CAPPlugin`) in `ios/App/`. See `${CLAUDE_PLUGIN_ROOT}/platforms/capacitor/native-integration.md`.
- React Native: Turbo Modules / Fabric components (New Architecture only since 0.82). See `${CLAUDE_PLUGIN_ROOT}/platforms/react-native/native-integration.md`.
- Flutter: platform channels, Pigeon recommended. See `${CLAUDE_PLUGIN_ROOT}/platforms/flutter/ADAPTER.md`.
The iOS-side rules in this file (purpose strings, entitlements, privacy manifests, Keychain) apply unchanged.

## Sources

- https://developer.apple.com/documentation/bundleresources/entitlements/aps-environment
- https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.associated-domains
- https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.applesignin
- https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.default-data-protection
- https://developer.apple.com/documentation/bundleresources/information-property-list/nsfaceidusagedescription
- https://developer.apple.com/documentation/storekit/in-app-purchase
- https://developer.apple.com/documentation/usernotifications
- https://developer.apple.com/app-store/review/guidelines/
