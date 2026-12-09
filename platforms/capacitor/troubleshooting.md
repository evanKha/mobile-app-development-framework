# Capacitor: troubleshooting

Verified: 2026-12-09 against the sources listed in each section.

Symptoms are described, not quoted, except where an official page quotes the exact message. Diagnose before changing anything: reproduce, read the full log, form one hypothesis, test it. Fixes that add/upgrade dependencies, delete folders or touch signing need approval. Record recurring issues in the project's docs. For systematic debugging of app bugs use `/mobile:bugfix`.

## First steps for any problem

1. `npx cap doctor` — read its output (installed versions and reported problems).
2. Compare resolved versions: `@capacitor/core`, `@capacitor/cli`, `@capacitor/ios`, `@capacitor/android`, all plugins (lockfile, `npx cap ls`). Mixed majors cause many of the issues below.
3. Toolchain vs minimums in [ADAPTER.md](ADAPTER.md) (Node, Xcode, Android Studio/JDK).
4. Rebuild in order: `npm ci` → web build → `npx cap sync` → native build. Many issues are stale copies.
5. Get logs from the right layer: WebView console (Safari Web Inspector / `chrome://inspect`), Xcode console, `adb logcat`, Gradle output with `--stacktrace`.

## Sync and web assets

| Symptom | Likely causes | Diagnosis / fix |
|---|---|---|
| Native app shows old UI or a blank white screen | Web not rebuilt; `cap copy`/`sync` skipped; `webDir` wrong; build output empty | Check `webDir` in config equals the bundler's output folder and contains `index.html`; rebuild and `npx cap copy`. |
| Blank screen only in release / on device, fine in live reload | `server.url` used during dev and production build lacks something; JS error at startup; asset paths absolute to a sub-path (`base href`/`base` config) | Inspect the WebView console. Check the bundler's base path is relative/root for Capacitor. |
| Blank screen after removing live reload | `server.url` still in `capacitor.config.*` or in the copied native config | Remove from source config and run `npx cap copy` so the copied `capacitor.config.json` is regenerated. |
| A plugin call rejects with a "not implemented" style error on a native platform | Plugin not synced; plugin lacks that platform; local plugin not registered; `jsName`/`@CapacitorPlugin` name mismatch; a core plugin turned off with its `disabled` option (documented for `CapacitorHttp` and `SystemBars`) | `npx cap sync`, `npx cap ls <platform>`; check registration (see [native-integration.md](native-integration.md)); check `disabled` in that plugin's config. |
| Config change has no effect | Config not copied | `npx cap copy`. Environment-specific config: set the env var for `copy` too (`NODE_ENV=qa npx cap copy`). |

## iOS: SPM and CocoaPods

| Symptom | Likely causes | Diagnosis / fix |
|---|---|---|
| Xcode cannot resolve Capacitor packages (v9) | `node_modules` missing or stale; sync not run — v9 SPM builds Capacitor from `node_modules/@capacitor/ios` | `npm ci` then `npx cap sync ios`, then build (https://capacitorjs.com/docs/updating/9-0). |
| Packages resolve to old versions or stale errors persist | SPM caches | Xcode → File → Packages → Reset Package Caches (the SPM page recommends resetting caches after adding plugins: https://capacitorjs.com/docs/ios/spm). Clear DerivedData for the project if needed. |
| `npx cap sync` warns a plugin has no SPM package | Plugin only ships a podspec | Find an SPM-capable release or replacement; until then the plugin "fails to work properly" in SPM projects. Do not hand-edit `CapApp-SPM/Package.swift`. |
| Custom Run Script build phase fails after v9 upgrade | `ENABLE_USER_SCRIPT_SANDBOXING = YES` in SPM projects | Declare script inputs/outputs or adjust the setting for that target (decision for `mobile:ios-specialist`). |
| Code checking `CAPACITOR_DEBUG` behaves as release in debug builds (v9) | Key removed for SPM projects | Use the `DEBUG` compilation condition. |
| `pod install` fails, specs cannot be fetched | CocoaPods Trunk read-only from 2 Dec 2026 (expected), outdated spec repo, Ruby/CocoaPods environment | Plan the SPM migration ([upgrades.md](upgrades.md)). `pod repo update` is a dependency operation: approval. |
| Build opened the wrong file | CocoaPods projects must be built via `App.xcworkspace`; SPM via `App.xcodeproj` | Check which exists in `ios/App/`. |
| App crashes on first use of camera/location/etc. | Missing `...UsageDescription` key in `Info.plist` | The Xcode console names the missing key. Add an accurate purpose string. |
| Deep links do not reach the app (v9) | Scene delegate implements URL handlers, blocking SwiftUI `.onOpenURL`/`.onContinueUserActivity` | Remove `scene(_:openURLContexts:)` / `scene(_:continue:)` per the 9.0 guide. |
| Universal Links open Safari instead of the app | AASA not served at `/.well-known/apple-app-site-association` over HTTPS, wrong `appID` (Team ID + bundle ID), missing `applinks:` entitlement, wrong build's entitlements | Validate the AASA with Apple's tool; Apple may cache the association file for a long time (the autofill guide warns up to a week): https://capacitorjs.com/docs/guides/deep-links, https://capacitorjs.com/docs/guides/autofill-credentials. |
| Signing errors on archive | Team/profile/capabilities mismatch | Read-only diagnosis only; changing signing is safety rule 2. Hand to the user or `mobile:ios-specialist` with approval. |

## Android: Gradle and build

| Symptom | Likely causes | Diagnosis / fix |
|---|---|---|
| Gradle sync fails right after a Capacitor upgrade | AGP/Gradle/JDK mismatch; leftover flags or plugins from older templates | Check the 9.0 items: remove standalone `kotlin-android` (AGP 9 bundles Kotlin), replace `jcenter()` with `mavenCentral()`, remove `android.builtInKotlin=false` and `android.sdk.defaultTargetSdkToCompileSdkIfUnset=false`, update Cordova plugin lines (https://capacitorjs.com/docs/updating/9-0). Use the JDK Android Studio bundles. |
| Duplicate class errors involving `core-ktx` (v9) | Old `core-ktx` pin while `androidx.core:core` 1.19.0 absorbed it | Remove the pin (dependency change: approval). |
| `.aar` in `app/libs` not found after v9 | `flatDir` removed with Cordova changes | Re-add `flatDir { dirs 'libs' }` per the guide. |
| Release build crashes or a plugin misbehaves, debug works (v9) | R8 shrinking/obfuscation now default for release | Reproduce with `./gradlew installRelease` or a release `.aab` via bundletool on a device; read `adb logcat` and the retrace with `mapping.txt`; add keep rules for the affected classes. Do not disable R8 as the fix without an ADR. |
| Layout under the status bar / navigation bar after v9 | Edge-to-edge enabled; `insetsHandling` default `'native'` no longer injects `--safe-area-inset-*` | Use `env(safe-area-inset-*)` with `viewport-fit=cover`, or set `plugins.SystemBars.insetsHandling: 'css'` (https://capacitorjs.com/docs/apis/system-bars). |
| WebView reloads when resizing/rotating/foldable changes | Activity `configChanges` lacks entries (v8 added `density`) | Compare `android:configChanges` with the template for the installed major (https://capacitorjs.com/docs/updating/8-0). |
| App Links open the browser chooser | `assetlinks.json` missing, wrong package or wrong SHA-256 (e.g. upload key instead of Play app signing key), `autoVerify` missing | Use Google's statement test tool; compare fingerprints with Play Console → App signing. |
| Back button exits the app unexpectedly | No `backButton` handling (non-Ionic apps), or `edgeGesture` handler active suppressing the default handler | See [architecture.md](architecture.md). |

## Live reload (v9 `--url`)

| Symptom | Likely causes | Diagnosis / fix |
|---|---|---|
| Device shows a connection error / blank | Dev server bound to `localhost` only; device on another network; firewall; wrong IP | Bind the dev server to `0.0.0.0`, use the machine's LAN IP, same Wi-Fi (https://capacitorjs.com/docs/guides/live-reload). |
| Android 17 WebView shows `net::ERR_LOCAL_NETWORK_PERMISSION_MISSING` | Targeting API 37 without `ACCESS_LOCAL_NETWORK` | `npx cap run android --url ...` handles this on Android 17+; otherwise grant with `adb shell pm grant <appId> android.permission.ACCESS_LOCAL_NETWORK` (re-run after reinstall/clear data) (same source). |
| Plain-HTTP dev URL blocked | Cleartext not allowed | Live reload over HTTP needs cleartext for the dev run only; with config-based setup the guide uses `server.cleartext: true` — never commit it. |
| Old flags rejected (`-l`, `--host`, `--port`, `--https`) | Removed in v9 | Use `npx cap run <platform> --url http://<ip>:<port>`. |
| Live reload works, but a feature fails in the real build | Dev origin differs from the bundled origin (CORS, cookies, storage) | Test the bundled build before reporting a feature done. |

## Networking and CORS

| Symptom | Likely causes | Diagnosis / fix |
|---|---|---|
| API calls fail on device with CORS errors in the WebView console, work in the browser dev server | API does not allow the app origin. Defaults are `capacitor://localhost` (iOS) and `https://localhost` (Android), derived from `iosScheme`/`androidScheme`/`hostname` defaults (https://capacitorjs.com/docs/config) | Allow those origins server-side (backend change: `mobile:backend-specialist`), or adopt `CapacitorHttp` as a documented decision (https://capacitorjs.com/docs/apis/http). Do not set `allowNavigation` to "fix" CORS: it does not do that and widens exposure. |
| Cookies/session lost on Android with `CapacitorHttp` | `CapacitorCookies` disabled | Per the HTTP docs, requests only send/store WebView cookies while `CapacitorCookies` is loaded. |
| HTTP (not HTTPS) endpoints fail | Platform cleartext rules | Use HTTPS. Exceptions only for local development builds, never release. |
| Large upload/download fails or freezes | Large payload through the bridge | Use `@capacitor/file-transfer` / file URIs instead of base64 (https://capacitorjs.com/docs/apis/http). |
| User data "disappears" after a config change | `server.hostname` or scheme changed → new origin → new storage partition | Revert or plan a data migration. |

## WebView behaviour

| Symptom | Likely causes | Diagnosis / fix |
|---|---|---|
| Cannot inspect a WebView | Release build (inspection off), Safari Develop menu not enabled, device not trusted | Use a debug build; enable the Develop menu; `chrome://inspect` for Android. |
| Inputs hidden by keyboard | `Keyboard.resize` mode vs layout; Android full-screen/edge-to-edge | Review `plugins.Keyboard` (`resize`, `resizeOnFullScreen`) (https://capacitorjs.com/docs/apis/keyboard); test on device. |
| External links open inside the app | Navigation allowed to that host or link handling missing | Open external URLs in the system browser (Browser plugin); keep `allowNavigation` minimal. |
| White flash between splash and app | Splash auto-hides before first render | `launchAutoHide: false` + `SplashScreen.hide()` after render (https://capacitorjs.com/docs/apis/splash-screen). |
| Random reloads after being backgrounded | OS killed the WebView/app under memory pressure | Persist state on `pause`; handle `appRestoredResult` for plugin results (https://capacitorjs.com/docs/apis/app). |

## When to escalate

- Native crash in a plugin or host code → `mobile:ios-specialist` / `mobile:android-specialist` with the crash log.
- Security-relevant workaround proposed (cleartext, allowNavigation, debugging on, disabling R8) → `mobile:security-reviewer` before applying.
- Fix requires dependency or toolchain changes → approval (rule 6), GM if it is a major upgrade ([upgrades.md](upgrades.md)).

## Sources

- https://capacitorjs.com/docs/cli
- https://capacitorjs.com/docs/config
- https://capacitorjs.com/docs/ios/spm
- https://capacitorjs.com/docs/updating/9-0
- https://capacitorjs.com/docs/updating/8-0
- https://capacitorjs.com/docs/guides/live-reload
- https://capacitorjs.com/docs/guides/deep-links
- https://capacitorjs.com/docs/guides/autofill-credentials
- https://capacitorjs.com/docs/apis/http
- https://capacitorjs.com/docs/apis/app
- https://capacitorjs.com/docs/apis/keyboard
- https://capacitorjs.com/docs/apis/splash-screen
- https://capacitorjs.com/docs/apis/system-bars
