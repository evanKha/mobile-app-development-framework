# Capacitor: architecture

Verified: 2026-12-09 against the sources listed in each section.

How a Capacitor app is structured, where each concern belongs, and what to check when designing or reviewing one. For feature work, record decisions in the project's `docs/architecture/` and ADRs in `docs/decisions/` (see `${CLAUDE_PLUGIN_ROOT}/shared/documentation-duties.md`).

## Layers

```
┌───────────────────────────── Web app (WebView) ─────────────────────────────┐
│ UI components (Angular / React / Vue / Ionic ...)                           │
│ Routing, state management, forms, validation                                │
│ Services / repositories  ── API client (fetch/XHR or CapacitorHttp)         │
│ Platform adapter layer   ── wraps @capacitor/* and local plugins            │
└───────────────────────────────▲─────────────────────────────────────────────┘
                                │ Capacitor bridge (async, JSON-serialisable calls + events)
┌───────────────────────────────┴─────────────────────────────────────────────┐
│ Native shell: iOS host (Swift, WKWebView)  |  Android host (Java/Kotlin, WebView) │
│ Official plugins, community plugins, local custom plugins, app delegate / activity │
└─────────────────────────────────────────────────────────────────────────────┘
```

Rules that follow from this:

- **Everything product-specific lives in the web layer by default.** Native code is added only for capabilities the web platform or an existing plugin cannot provide, or for measured performance needs.
- **The bridge is asynchronous and serialises data.** Every plugin call returns a Promise. Do not design chatty per-frame or per-item calls across it, and do not pass large binary payloads through it (the HTTP plugin docs point to `@capacitor/file-transfer` and `@capacitor/filesystem` for large files: https://capacitorjs.com/docs/apis/http).
- **Isolate plugin use behind a platform adapter** (one module per capability, e.g. `src/platform/camera.ts`). UI code calls the adapter; the adapter calls `@capacitor/*`. This keeps web tests runnable without native code and keeps a single place for `Capacitor.isNativePlatform()` checks and web fallbacks.

## What to inspect in an existing app

| Question | Where to look |
|---|---|
| Which web framework, router and state library? | `package.json`, `src/main.*`, router files |
| Which plugins, official vs community? | `package.json`, `npx cap ls` |
| Is there custom native code? | non-template files in `ios/App/App/`, `android/app/src/main/java/` |
| How is config switched per environment? | `capacitor.config.ts` logic, `.env*` **names** only, Android flavors, Xcode schemes |
| Where are tokens stored? | search for `Preferences.set`, `localStorage.setItem`, `indexedDB`, secure-storage plugin names |
| How are deep links handled? | `appUrlOpen` listeners, `Info.plist` URL types, entitlements, `AndroidManifest.xml` intent filters |
| How is Android back handled? | `backButton` listeners, Ionic `ion-router-outlet` usage |
| Does it load remote content? | `server.url`, `server.allowNavigation`, iframes, `window.open` |

Describe behaviour only from code you read ("inferred from <file:line>"), per `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.

## Navigation and state

- Routing is the web framework's router (Angular Router, React Router, Vue Router, Ionic's router outlets). Capacitor does not provide navigation.
- Ionic Framework adds native-style stack navigation and transitions. Without Ionic, stack semantics (back history, modal dismissal) are the app's responsibility.
- State management follows the web framework's conventions (signals/services, Redux/Zustand, Pinia...). Do not introduce a new state library without an ADR.
- The app can be killed in the background at any time. Persist what the user would lose (drafts, in-progress forms) on `pause`, and restore on launch.
- **Angular:** callbacks from Capacitor listeners can run outside Angular's zone. The deep links guide wraps navigation in `this.zone.run(...)` (https://capacitorjs.com/docs/guides/deep-links, verified 2026-12-09).

## Lifecycle events

From `@capacitor/app` (https://capacitorjs.com/docs/apis/app, verified 2026-12-09):

| Event | Use |
|---|---|
| `appStateChange` (`{ isActive }`) | Pause/resume timers, refresh data when active again |
| `pause` | Persist unsaved state, stop work, blur sensitive screens (with a privacy plugin) |
| `resume` | Re-validate session, refresh stale data |
| `appUrlOpen` | Deep link / universal link / app link received while running |
| `backButton` (Android) | Custom back handling. Registering a listener **disables the default back behaviour** |
| `appRestoredResult` (Android) | Recover a plugin result (e.g. Camera) after the OS killed the app while an external Activity was open. Recommended for plugins that open external Activities |
| `edgeGesture` (v9) | Edge-pan (iOS) / predictive back (Android API 34+) progress. Opt-in via `enableEdgeGestureHandler`; while active on Android it suppresses the default `backButton` handler. Predictive back needs `android:enableOnBackInvokedCallback="true"` on `<application>` |

Also: `App.getLaunchUrl()` returns the URL that cold-started the app. Handle **both** the launch URL and `appUrlOpen`, otherwise links that cold-start the app are lost.

## Android back button

Pattern for apps without Ionic's built-in handling:

```ts
import { App } from '@capacitor/app';

App.addListener('backButton', ({ canGoBack }) => {
  if (closeTopOverlayIfAny()) return;   // modal, sheet, menu
  if (canGoBack) window.history.back();
  else App.exitApp();
});
```

`canGoBack`, `exitApp()` and the "disables default behaviour" rule are from https://capacitorjs.com/docs/apis/app. Ionic apps usually do not need `exitApp()`. The `disableBackButtonHandler` config / `toggleBackButtonHandler()` turn the plugin's default handling off (Android only).

## Offline and storage choices

| Need | Option | Notes |
|---|---|---|
| Small non-sensitive settings (theme, onboarding flag) | `@capacitor/preferences` (official) | UserDefaults / SharedPreferences. "Not meant to be used as a local database." **Unencrypted: never tokens, secrets or personal data.** https://capacitorjs.com/docs/apis/preferences |
| Transient cache | `localStorage`, Cache API | The storage guide says localStorage "must be considered transient": the OS can reclaim it. https://capacitorjs.com/docs/guides/storage |
| Structured offline data, moderate size | IndexedDB (directly or via a wrapper library) | Same eviction risk on iOS per the storage guide. Unencrypted. |
| Large or relational offline data, queries | SQLite via a plugin | The storage guide names community plugins (`capacitor-sqlite`, `cordova-plugin-sqlite`) and an enterprise option from the Capacitor team. All non-`@capacitor/*` options are **community / third-party**: evaluate maintenance and SPM support before proposing; do not cite versions you have not verified. |
| Tokens, keys, credentials | iOS Keychain / Android Keystore via a vetted plugin or a local custom plugin | No official secure-storage plugin exists (https://capacitorjs.com/docs/apis). See [security.md](security.md). |
| Files (downloads, media) | `@capacitor/filesystem`, `@capacitor/file-transfer` | Choose the directory deliberately (cache vs documents/data) and plan cleanup. |

Design questions to answer in the architecture doc: which data must survive reinstall (none, normally), what is cached vs authoritative, conflict handling when sync resumes, encryption at rest for sensitive records, and the data deletion path (account deletion is required on iOS when accounts can be created; see the research doc).

## Networking

- Default: the web layer's `fetch`/XHR from the WebView origin. The origin is built from `server.androidScheme` (default `https`) / `server.iosScheme` (default `capacitor`) and `server.hostname` (default `localhost`) (https://capacitorjs.com/docs/config). So by default the origin is `https://localhost` on Android and `capacitor://localhost` on iOS (derived from the defaults; confirm in the project's config). The API's CORS policy must allow the origins actually used.
- Alternative: `CapacitorHttp` (in core). `plugins.CapacitorHttp.enabled: true` patches `fetch` and `XMLHttpRequest` to use native libraries (https://capacitorjs.com/docs/apis/http). It changes cookie handling and payload rules; adopt it as a deliberate, documented decision, not as a quick CORS fix.
- Changing `server.hostname` or the scheme changes the origin and therefore the storage partition: existing `localStorage`/IndexedDB/cookies become unreachable. Treat it as a migration.
- Use HTTPS only (https://capacitorjs.com/docs/guides/security).

## Deep links

| Link type | Requirements | Source |
|---|---|---|
| iOS Universal Links | `https://<domain>/.well-known/apple-app-site-association` (no extension, JSON with `applinks` → `details` → `appID` = `<TEAMID>.<bundle id>`, `paths`); Associated Domains capability with `applinks:<domain>` | https://capacitorjs.com/docs/guides/deep-links |
| Android App Links | `https://<domain>/.well-known/assetlinks.json` with `delegate_permission/common.handle_all_urls`, `package_name`, `sha256_cert_fingerprints`; intent filter with `android:autoVerify="true"`, `VIEW`, `DEFAULT`, `BROWSABLE`, `scheme="https"` and host | same |
| Custom URL scheme | `custom_url_scheme` in Android `strings.xml`; URL types in iOS `Info.plist` | https://capacitorjs.com/docs/android/configuration |

Handling in the web layer:

```ts
import { App, URLOpenListenerEvent } from '@capacitor/app';

App.addListener('appUrlOpen', (event: URLOpenListenerEvent) => {
  const url = new URL(event.url);
  if (!ALLOWED_HOSTS.has(url.host)) return;          // validate before routing
  const route = toAppRoute(url.pathname, url.searchParams); // allowlist of routes
  if (route) router.navigate(route);
});
```

- Validate host, path and parameters against an allowlist. Never execute actions (payments, deletes, account changes) directly from link parameters without user confirmation. Custom schemes can be claimed by other apps: never send sensitive data through them; use Universal/App Links (https://capacitorjs.com/docs/guides/security).
- With Play App Signing, the fingerprint in `assetlinks.json` must be the certificate that signs the installed app; the Play Console lists the app signing and upload certificate fingerprints (https://developer.android.com/studio/publish/app-signing).
- v9 iOS: links reach Capacitor through SwiftUI `.onOpenURL` / `.onContinueUserActivity`. Do not implement `scene(_:openURLContexts:)` or `scene(_:continue:)` (https://capacitorjs.com/docs/updating/9-0).

## Safe area, keyboard and system bars

- Use `viewport-fit=cover` and `env(safe-area-inset-*)` in CSS. On Android, the core `SystemBars` plugin handles insets; in v9 `insetsHandling` defaults to `'native'` and does not inject `--safe-area-inset-*` variables (set `'css'` to keep them) (https://capacitorjs.com/docs/apis/system-bars, https://capacitorjs.com/docs/updating/9-0).
- v9 enables edge-to-edge on Android in `MainActivity`. Check every screen's top and bottom padding on a device.
- Keyboard resizing is set by `plugins.Keyboard.resize` (`native`, `body`, `ionic`, `none`; iOS only) (https://capacitorjs.com/docs/apis/keyboard). Choose once, document it, and test forms on both platforms.

## Architecture review checklist

- [ ] Plugin calls isolated behind a platform adapter with web fallbacks or clear "native only" errors.
- [ ] No secrets in web bundle or config. Tokens in Keychain/Keystore, or memory only.
- [ ] Deep links validated, handled for both cold start (`getLaunchUrl`) and warm start (`appUrlOpen`).
- [ ] Android back button behaviour defined for every screen type (page, modal, root).
- [ ] Offline strategy documented: what is stored where, encryption, eviction risk, deletion.
- [ ] `server.*` production values are the defaults or deliberately chosen and documented.
- [ ] Custom native code listed in `docs/architecture/CODEBASE-MAP.md`, with an owner agent (ios-specialist / android-specialist).

## Sources

- https://capacitorjs.com/docs/config
- https://capacitorjs.com/docs/apis
- https://capacitorjs.com/docs/apis/app
- https://capacitorjs.com/docs/apis/preferences
- https://capacitorjs.com/docs/apis/http
- https://capacitorjs.com/docs/apis/system-bars
- https://capacitorjs.com/docs/apis/keyboard
- https://capacitorjs.com/docs/guides/storage
- https://capacitorjs.com/docs/guides/deep-links
- https://capacitorjs.com/docs/guides/security
- https://capacitorjs.com/docs/android/configuration
- https://capacitorjs.com/docs/updating/9-0
- https://developer.android.com/studio/publish/app-signing
