# Capacitor: testing

Verified: 2026-12-09 against the sources listed in each section.

A Capacitor app has three testable layers: the web app, the bridge/plugins, and the native host projects. Most logic lives in the web layer and is tested there; a smaller set of behaviours only exist on a device and must be tested there. Report every run with PASSED / FAILED / PARTIAL / NOT RUN (`${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`).

## Find what the project already uses

Do not introduce a test framework before checking. Read:

| Look at | Tells you |
|---|---|
| `package.json` scripts (`test`, `test:unit`, `e2e`, `lint`, `typecheck`) and devDependencies | Unit runner (e.g. Vitest, Jest, Karma/Jasmine for older Angular), e2e runner, linters |
| `vitest.config.*`, `jest.config.*`, `karma.conf.*`, `angular.json` `test` target | Runner config, environment (jsdom/happy-dom) |
| `playwright.config.*`, `cypress.config.*`, `wdio.conf.*`, `.maestro/`, `appium` deps | E2E layer and whether it targets the browser or a device |
| `ios/App/AppTests`, `ios/App/AppUITests` or other test targets | Native iOS tests |
| `android/app/src/test`, `android/app/src/androidTest` | Native Android unit / instrumented tests |
| CI config (`.github/workflows`, `bitrise.yml`, etc.) | What actually runs on each change |

Record the result in `docs/quality/TEST-STRATEGY.md`. If a layer has no tests, propose a tool; adding a test dependency is a dependency change and needs approval (safety rule 6).

## Layer 1: web unit and component tests

- Run with the project's own command, e.g. `npm test` or `npm run test:unit -- --run`. Read the script before running so you know whether it starts a watcher.
- **Mock the plugin boundary**, not Capacitor internals. If plugin calls are isolated in a platform adapter (see [architecture.md](architecture.md)), mock the adapter module. Otherwise mock `@capacitor/<plugin>` modules with the runner's module-mock feature.
- Test both branches of platform checks: mock `Capacitor.isNativePlatform()` / `Capacitor.getPlatform()` to return native and web values.
- Test listener handlers as plain functions: the `appUrlOpen` handler (valid link, foreign host, malformed URL, unknown route), the `backButton` handler (`canGoBack` true/false, overlay open), `pause`/`resume` persistence.
- Test permission-dependent flows for `granted`, `denied` and `prompt` states returned by the mocked plugin.
- Typecheck (`tsc --noEmit` or the framework's equivalent) and lint are part of the unit layer.

## Layer 2: end-to-end

| Option | Runs against | Good for | Limits |
|---|---|---|---|
| Browser e2e (e.g. Playwright, Cypress) on the web build | Desktop/mobile-emulated browser | Fast regression of UI flows and routing | No real plugins, WebView engine differs, no safe area/keyboard/back button reality |
| Device/emulator e2e (e.g. Appium with WebdriverIO, Maestro, Detox-style tools) | Installed app on simulator/emulator/device | Real WebView, real plugins, permission dialogs, deep links | Slower, more setup, flakier; needs native toolchain in CI |
| Cloud device farms | Real devices | Coverage across OS versions and vendors | Cost, credentials (approval to configure) |

The named tools are common choices, not Capacitor recommendations. Use what the project already has. Browser e2e results are **not** evidence that the native app works; label them as web-layer results.

Running the app for manual or automated device tests:

```bash
npm run build && npx cap sync
npx cap run ios --list            # pick a simulator/device id
npx cap run ios --target <id>
npx cap run android --list
npx cap run android --target <id>
```

(`cap run` options verified at https://capacitorjs.com/docs/cli/commands/run on 2026-12-09.)

Debug the WebView while testing: Safari Develop menu for iOS, `chrome://inspect` for Android. Web inspection is on for debug builds (https://capacitorjs.com/docs/updating/9-0). `npx cap copy --inline` / `npx cap sync --inline` inline JS source maps for Android WebView debugging in Chromium browsers (https://capacitorjs.com/docs/cli/commands/copy).

## Layer 3: native tests

Only needed when the project has custom native code (local plugins, AppDelegate/MainActivity changes).

| Platform | Command | Notes |
|---|---|---|
| iOS unit/UI tests | `xcodebuild test -project ios/App/App.xcodeproj -scheme App -destination 'platform=iOS Simulator,name=<device>'` | Use `-workspace ios/App/App.xcworkspace` for CocoaPods projects. Run `npx cap sync ios` first. List simulators with `xcrun simctl list devices`. |
| Android JVM unit tests | `cd android && ./gradlew test` | Fast; for plugin logic extracted into plain classes. |
| Android instrumented tests | `cd android && ./gradlew connectedAndroidTest` | Needs a running emulator or connected device. |
| Android lint | `cd android && ./gradlew lint` | Catches manifest and API-level problems. |

Test-target membership and schemes are owned by the native projects; delegate setup to `mobile:ios-specialist` / `mobile:android-specialist`. For XCTest/Swift Testing details see `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/testing.md`; for Android details see `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/testing.md`.

## Must be tested on real devices (both platforms)

These behaviours differ between browser, simulator/emulator and hardware. A release candidate is not QA-complete (gate G5) until each applicable item has a device result:

- [ ] **Permissions:** first request, deny, deny permanently, grant later from Settings, revoke while backgrounded. Purpose strings readable and accurate.
- [ ] **Deep links:** Universal Link / App Link from another app (Notes, Mail, Messages, browser), cold start (`getLaunchUrl`) and warm start (`appUrlOpen`), unknown path, link while logged out. AASA/assetlinks served from the production domain.
- [ ] **Keyboard:** inputs near the bottom stay visible, scroll-into-view, `resize` mode behaves as designed, hardware keyboard on iPad, autofill of credentials.
- [ ] **Safe area / edge-to-edge:** notch/Dynamic Island, home indicator, Android gesture vs 3-button navigation, landscape, Android edge-to-edge in v9.
- [ ] **Android back button / predictive back:** every screen type, modals, root exit, while keyboard open.
- [ ] **Lifecycle:** background/foreground, app killed in background and relaunched (`appRestoredResult` for Camera-like flows), low-memory recovery, session expiry on resume.
- [ ] **Offline and poor network:** airplane mode at launch and mid-flow, captive portal, slow 3G profile.
- [ ] **Push notifications:** permission, token registration, foreground vs background vs killed delivery, tap routing (real device; simulators have limits).
- [ ] **Release build behaviour:** Android R8 (v9 default) and iOS Release configuration. Smoke-test the release build, not only debug.
- [ ] **Accessibility:** VoiceOver and TalkBack navigation through the WebView, dynamic type / font scaling, contrast.
- [ ] **Splash and startup:** no white flash, splash hides when the app is ready.

## Web vs native behaviour differences to cover

| Area | In browser | In Capacitor native |
|---|---|---|
| Plugins | Web implementation or "not implemented" | Native implementation, permission prompts |
| Origin | dev server origin | `capacitor://localhost` (iOS default), `https://localhost` (Android default) — affects CORS and cookies |
| Storage | per-browser profile | per-app WebView data; `localStorage`/IndexedDB may be reclaimed by the OS (https://capacitorjs.com/docs/guides/storage) |
| Navigation | browser back/forward | no browser chrome; Android hardware/predictive back; iOS edge swipe only if implemented |
| Engine | desktop Chrome/Firefox/Safari | WKWebView (iOS, follows iOS version), Android System WebView (updates via Play) |
| `window.open`, `target=_blank`, file downloads | new tab, download manager | must be handled (e.g. Browser plugin); downloads do not work like desktop |
| Viewport | resizable window | safe areas, keyboard resize, orientation changes |
| HTTP | browser networking | optional `CapacitorHttp` patching changes cookies and payload rules (https://capacitorjs.com/docs/apis/http) |

## Reporting

Write results to `docs/quality/test-reports/<date>-<scope>.md`: command, device/OS/WebView version, build type (debug/release), result word, failures with steps. Delegate planning and execution to `mobile:qa-engineer` via `/mobile:test`.

## Sources

- https://capacitorjs.com/docs/cli/commands/run
- https://capacitorjs.com/docs/cli/commands/copy
- https://capacitorjs.com/docs/apis/app
- https://capacitorjs.com/docs/apis/http
- https://capacitorjs.com/docs/guides/storage
- https://capacitorjs.com/docs/guides/deep-links
- https://capacitorjs.com/docs/updating/9-0
- https://developer.android.com/build/building-cmdline
