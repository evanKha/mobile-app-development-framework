# Capacitor: native integration

Verified: 2026-12-09 against the sources listed in each section.

How to reach native capabilities from a Capacitor app: official plugins first, then community plugins, then a local custom plugin. Adding any plugin is a dependency change (safety rule 6) and needs explicit user approval; writing native code needs an approved spec (gate GS) like any other code.

## Decision order

1. **Web API** already available in the WebView (e.g. `fetch`, `IntersectionObserver`, Clipboard API) and acceptable on both platforms? Use it.
2. **Official plugin** (`@capacitor/*`, catalogue at https://capacitorjs.com/docs/apis)? Use it. The catalogue includes App, Camera, Filesystem, Network, Keyboard, Push Notifications, Local Notifications, Preferences, Privacy Screen, Status Bar, System Bars, Splash Screen, and others. There is **no official secure-storage plugin**.
3. **Community / third-party plugin?** Allowed after evaluation: maintainer and activity, licence, open issues for the target Capacitor major, SPM support on iOS (plugins without an SPM version "fail to work properly" in SPM projects: https://capacitorjs.com/docs/ios/spm), Android permissions it declares, data it collects (affects privacy manifest, App Privacy and Data safety). Record the evaluation in `docs/audit/DEPENDENCIES.md` or an ADR. Label it "community / third-party" wherever it is mentioned.
4. **Local custom plugin** inside the app's `ios/` and `android/` projects when nothing suitable exists, the capability is app-specific, or a vetted wrapper around Keychain/Keystore is needed.
5. **Shareable plugin package** (`npm init @capacitor/plugin@latest`, https://capacitorjs.com/docs/plugins/creating-plugins) only when several apps need it. Publishing it is safety rule 5 (approval).

## Using an official plugin

```bash
npm install @capacitor/camera     # approval required: dependency add
npx cap sync                      # registers it in CapApp-SPM / Podfile and Android Gradle
```

Then:
1. Add the platform declarations the plugin page lists (see "Permissions" below).
2. Wrap it in the platform adapter (see [architecture.md](architecture.md)).
3. Handle permission states (`checkPermissions()` / `requestPermissions()` where the plugin provides them) and the denied path in UI.
4. Test on real devices on both platforms (see [testing.md](testing.md)).
5. Update privacy declarations if the plugin touches data or required-reason APIs (see [security.md](security.md)).

Keep all `@capacitor/*` packages on the same major as `@capacitor/core` (the 9.0 guide updates every plugin to 9.0.0: https://capacitorjs.com/docs/updating/9-0).

## Permissions

Declarations are per plugin. Read the plugin's own page; do not copy lists from memory. Examples verified 2026-12-09:

| Plugin | iOS `Info.plist` usage strings | Android `AndroidManifest.xml` | Source |
|---|---|---|---|
| Camera | `NSCameraUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `NSPhotoLibraryUsageDescription` | none unless `saveToGallery: true`, then `READ_EXTERNAL_STORAGE` and `WRITE_EXTERNAL_STORAGE` | https://capacitorjs.com/docs/apis/camera |
| Geolocation | `NSLocationAlwaysAndWhenInUseUsageDescription`, `NSLocationWhenInUseUsageDescription` | `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` (optional `uses-feature android.hardware.location.gps`) | https://capacitorjs.com/docs/apis/geolocation |
| Local-network access (v9, Android 17 / API 37) | — | `ACCESS_LOCAL_NETWORK` plus a runtime request | https://capacitorjs.com/docs/android/configuration |

Rules:
- iOS has no manifest-style permission list: add the `...UsageDescription` keys to `ios/App/App/Info.plist` with a specific, honest purpose string (https://capacitorjs.com/docs/ios/configuration). A missing key crashes the app when the API is first used.
- Android: add `<uses-permission>` inside `<manifest>` in `android/app/src/main/AndroidManifest.xml` (https://capacitorjs.com/docs/android/configuration). Request only what the feature needs. Remove permissions when features are removed.
- Capabilities (Push, Associated Domains, Sign in with Apple...) are added in Xcode under Signing & Capabilities and live in the entitlements file, not in `Info.plist`.
- Ask for permission in context (when the user starts the feature), explain beforehand, and handle "denied" and "denied permanently" with a path to Settings.
- Any new permission, entitlement or capability goes into the task's spec and the release checklist, because it changes store declarations.

## Writing a local custom plugin

API verified against https://capacitorjs.com/docs/ios/custom-code, https://capacitorjs.com/docs/plugins/ios, https://capacitorjs.com/docs/android/custom-code and https://capacitorjs.com/docs/plugins/android on 2026-12-09.

### 1. Define the TypeScript contract

```ts
// src/platform/echo.ts
import { registerPlugin } from '@capacitor/core';

export interface EchoPlugin {
  echo(options: { value: string }): Promise<{ value: string }>;
}

export const Echo = registerPlugin<EchoPlugin>('Echo'); // must equal jsName (iOS) and @CapacitorPlugin name (Android)
```

Design the contract first: JSON-serialisable inputs/outputs, Promise results, consistent units and ISO 8601 dates across platforms, `undefined` rather than `null` for absent values (guidance from https://capacitorjs.com/docs/plugins/creating-plugins). Add a web implementation or an explicit "unavailable" error for browser runs.

### 2. iOS (Swift)

```swift
// ios/App/App/EchoPlugin.swift
import Capacitor

@objc(EchoPlugin)
public class EchoPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "EchoPlugin"
    public let jsName = "Echo"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "echo", returnType: CAPPluginReturnPromise)
    ]

    @objc func echo(_ call: CAPPluginCall) {
        guard let value = call.getString("value") else {
            call.reject("Missing value")
            return
        }
        call.resolve(["value": value])
    }
}
```

- Read options with `call.getString`, `call.getBool`, `call.getObject`. Reject with `call.reject(message)` or `call.reject(error.localizedDescription, nil, error)`. Emit events with `self.notifyListeners("myPluginEvent", data: [:])`.
- Permissions: override `checkPermissions(_:)` / `requestPermissions(_:)`; for delegate-based APIs keep the call with `bridge?.saveCall(call)`.
- UI work (presenting view controllers) must run on the main thread. (General UIKit rule; the plugin page links to the core API docs for presenting native screens.)
- **Registration.** Local plugins are registered on the bridge: create a `CAPBridgeViewController` subclass and in `override open func capacitorDidLoad()` call `bridge?.registerPluginInstance(EchoPlugin())`. The app must then use that subclass as its bridge view controller. In pre-v9 templates this is the view controller set in `Main.storyboard`. v9 removes `Main.storyboard` and hosts the bridge through `CapacitorView.swift` (a `UIViewControllerRepresentable`) — where to substitute the subclass in v9 is **Unverified**: read `CapacitorView.swift` in the project and the current custom-code page before changing it.
- Add the new Swift file to the App target in Xcode (a file on disk that is not in the target is not compiled).

### 3. Android (Java shown in the docs; Kotlin is supported)

```java
// android/app/src/main/java/<package>/EchoPlugin.java
package <package>;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

@CapacitorPlugin(name = "Echo")
public class EchoPlugin extends Plugin {
    @PluginMethod()
    public void echo(PluginCall call) {
        String value = call.getString("value");
        if (value == null) { call.reject("Missing value"); return; }
        JSObject ret = new JSObject();
        ret.put("value", value);
        call.resolve(ret);
    }
}
```

Register it in `MainActivity` **before** `super.onCreate`:

```java
public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(EchoPlugin.class);
        super.onCreate(savedInstanceState);
    }
}
```

The import paths above follow the Capacitor Android package `com.getcapacitor`; confirm them against an existing plugin in the project's `node_modules/@capacitor/*/android` sources if the compiler disagrees.

Permissions on Android are declared in the annotation and requested per alias:

```java
@CapacitorPlugin(
    name = "FooBar",
    permissions = { @Permission(alias = "camera", strings = { Manifest.permission.CAMERA }) }
)
// in a @PluginMethod:
if (getPermissionState("camera") != PermissionState.GRANTED) {
    requestPermissionForAlias("camera", call, "cameraPermsCallback");
}
// callback: @PermissionCallback private void cameraPermsCallback(PluginCall call) { ... }
```

Also available: `requestPermissionForAliases`, `requestAllPermissions`, `notifyListeners("event", jsObject)`, `call.reject(message, code, exception)`. Kotlin is allowed ("Capacitor uses Java by default but you can use Kotlin instead") — follow the project's existing language. With AGP 9 the Kotlin Gradle Plugin is built in; do not apply `kotlin-android` separately in v9 projects (https://capacitorjs.com/docs/updating/9-0).

### 4. Verify

- Build both native projects (`npx cap sync`, then Xcode / `./gradlew assembleDebug`).
- Call the plugin from the app on a device; test success, rejection and permission-denied paths.
- Add native unit tests where logic is non-trivial (see [testing.md](testing.md)).
- **v9 Android:** test a **release** build. R8 is on by default for release; classes reached only through reflection may need keep rules. Use `@CapacitorPlugin`/`@PluginMethod` annotations exactly as documented and check the release build on a device (Assumption: keep rules are needed only if shrinking removes something; verify by testing, not by guessing).

## When to delegate

| Situation | Agent |
|---|---|
| Swift plugin code, entitlements, capabilities, Info.plist, Xcode target membership, SPM issues | `mobile:ios-specialist` |
| Java/Kotlin plugin code, manifest, Gradle, R8 keep rules, permissions model | `mobile:android-specialist` |
| Plugin touches credentials, crypto, Keychain/Keystore, WebView config or deep links | `mobile:security-reviewer` (review before merge) |
| TypeScript contract, adapter layer, UI integration | `mobile:mobile-developer` |
| Choosing between plugin options, adding native modules to the architecture | `mobile:mobile-architect` (ADR) |

When native code grows beyond a thin plugin, load `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/ADAPTER.md` and `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/ADAPTER.md` for that code.

## Avoid

- Calling native code through `window` globals, custom `WKScriptMessageHandler`s or `addJavascriptInterface` outside the Capacitor plugin system. It bypasses Capacitor's bridge and widens the JS-to-native attack surface.
- Plugins that expose generic "run any native command / read any file path" methods to JS. Expose narrow, purpose-specific methods.
- Editing plugin sources inside `node_modules` (lost on install). Use `patch-package`-style patches only with approval and an ADR, or fork.
- Editing `CapApp-SPM/Package.swift` by hand. The CLI rewrites it on sync (https://capacitorjs.com/docs/ios/spm).

## Sources

- https://capacitorjs.com/docs/apis
- https://capacitorjs.com/docs/apis/camera
- https://capacitorjs.com/docs/apis/geolocation
- https://capacitorjs.com/docs/ios/custom-code
- https://capacitorjs.com/docs/plugins/ios
- https://capacitorjs.com/docs/android/custom-code
- https://capacitorjs.com/docs/plugins/android
- https://capacitorjs.com/docs/plugins/creating-plugins
- https://capacitorjs.com/docs/ios/configuration
- https://capacitorjs.com/docs/android/configuration
- https://capacitorjs.com/docs/ios/spm
- https://capacitorjs.com/docs/updating/9-0
