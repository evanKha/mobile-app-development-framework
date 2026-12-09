# Capacitor: performance

Verified: 2026-12-09 against the sources listed in each section.

Performance in a Capacitor app is mostly web performance inside a mobile WebView, plus native startup and bridge cost. Measure before changing anything, on a **real mid-range Android device** and a real iPhone, using a **release-like build**. Use the project's own targets (PRD/NFRs); if none exist, record measurements without pass/fail and propose targets (`${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`). No numbers in this file are targets.

## Measurement tools

| What | Tool | How |
|---|---|---|
| JS, layout, paint, network, memory in the WebView (iOS) | Safari Web Inspector | Safari → Settings → Advanced → "Show Develop menu", then Develop → device → app WebView. Debug builds are inspectable; release builds only if `ios.webContentsDebuggingEnabled` is set (do not ship that). |
| Same for Android | Chrome DevTools remote debugging | Open `chrome://inspect` on the desktop, select the app's WebView. Performance, Memory, Network and Lighthouse-style audits run against the device. `--inline` on `cap copy`/`sync` inlines source maps for readable stacks. |
| Native CPU, memory, launch, energy (iOS) | Xcode Instruments (Time Profiler, Allocations, Leaks, App Launch) | Profile from Xcode (Product → Profile) on a device with the Release configuration. |
| Native CPU, memory, startup (Android) | Android Studio Profiler | Profile a release-like (`profileable`) build on a device; debug builds distort timing. |
| Bundle composition | The bundler's analyser (e.g. Vite/Rollup visualiser, `webpack-bundle-analyzer`, Angular `ng build --stats-json` + analyser) | Use what the project has; adding one is a dev-dependency change (approval). |
| Web vitals in the app | `PerformanceObserver` for LCP/INP/CLS-like metrics, logged in debug builds only | Treat as relative indicators in a WebView, not as Web Vitals field data. |

Record device model, OS version, WebView version (Android System WebView updates independently via Play), build type and the exact steps for every measurement.

## Startup

What happens: native process start → WebView creation → load `index.html` from the local scheme → parse/execute JS → framework bootstrap → first render → splash hides.

- **Splash screen.** `@capacitor/splash-screen` config: `launchAutoHide` (default `true`), `launchShowDuration` (default `500` ms), `launchFadeOutDuration` (default `0`; Android: only with the Android 12 Splash Screen API). Set `launchAutoHide: false` and call `SplashScreen.hide()` when the first meaningful screen has rendered, to avoid a white flash between splash and app. On Android 12+ the system Splash Screen API is always used for the launch splash; `backgroundColor`/`showSpinner` do not apply at launch (https://capacitorjs.com/docs/apis/splash-screen, verified 2026-12-09). v9 changed the Android `launchFadeOutDuration` default from 200 to 0 (https://capacitorjs.com/docs/updating/9-0).
- **Initial JS.** The biggest lever. Code-split routes, defer non-critical modules (analytics, feature flags, chat widgets) until after first render, avoid top-level `await` on network requests before rendering a shell.
- **Plugin work at startup.** Each plugin call crosses the bridge; batch or defer non-critical calls (e.g. push registration after login, not before first paint).
- **Data at startup.** Render cached data first, then refresh. Avoid blocking on a network request when offline-capable.
- **Native side.** Keep `AppDelegate` / `MainActivity` `onCreate` free of heavy synchronous work. Initialise native SDKs lazily where their docs allow.

## Bundle size and lazy loading

- Measure the production `webDir` size and the initial chunk sizes with the bundler analyser.
- Route-level lazy loading: Angular `loadComponent`/`loadChildren`, React `lazy()` + `Suspense`, Vue `defineAsyncComponent` / route `component: () => import(...)`.
- Import only the components you use from UI libraries (Ionic component libraries support per-component imports in their current versions; follow the project's existing pattern).
- Remove polyfills for engines you do not support: the minimum WebView is implied by the iOS deployment target (16.0 in v9) and the Android System WebView on supported devices.
- Fonts: subset, self-host, `font-display: swap`. Icons: tree-shakeable icon sets or SVG sprites.
- Ship no source maps in release `webDir` (security and size).
- Remove unused Capacitor/Cordova plugins; in v9 the Cordova runtime is included only when a Cordova plugin is installed (https://capacitorjs.com/docs/updating/9-0), so removing the last Cordova plugin also shrinks the native app.

## Rendering and scrolling in the WebView

- Animate only `transform` and `opacity`. Avoid animating layout properties (`top`, `height`, `width`) and large `box-shadow`/`filter` changes.
- Avoid layout thrashing (reading layout then writing styles in loops).
- Use `content-visibility: auto` / `contain` for long, mostly off-screen sections where the engine supports it (check both WKWebView and Android WebView versions in scope).
- Fixed headers/footers plus keyboard resize can cause jank on Android; test with the chosen `Keyboard.resize` mode.
- Passive touch/scroll listeners; no heavy work in `scroll` handlers (use `requestAnimationFrame` or `IntersectionObserver`).

## Lists

- Virtualise any list that can exceed a screenful many times over: the framework's virtual-scroll component (e.g. Angular CDK virtual scroll, a React/Vue virtualisation library, Ionic's recommended approach for its version). Adding a library needs approval.
- Stable keys/track-by functions so the framework does not re-create rows.
- Paginate or infinite-load from the API; do not hold thousands of rendered rows.
- Measure with the DevTools Performance panel while scrolling on a mid-range Android device.

## Images and media

- Serve sized images from the backend/CDN (`srcset`, `sizes`), modern formats the WebViews in scope support, and `loading="lazy"` for off-screen images.
- Set explicit `width`/`height` (or `aspect-ratio`) to avoid layout shift.
- Camera results: request a reduced size/quality from the Camera plugin options instead of resizing full-resolution images in JS; avoid passing large base64 strings across the bridge — prefer file URIs (the HTTP plugin docs warn that large data can cause bridge issues and point to `@capacitor/file-transfer`/`@capacitor/filesystem`: https://capacitorjs.com/docs/apis/http).
- Revoke object URLs and release large blobs after use to limit WebView memory.

## Bridge and native work

- The bridge serialises arguments and results. Prefer few calls with compact payloads over many small calls, and never per-frame calls.
- Long native work in a local plugin must run off the main thread, then resolve the call.
- Use events (`notifyListeners`) for streams (sensor data, progress) and throttle them natively.

## Memory and lifecycle

- Remove plugin listeners when components unmount (`listenerHandle.remove()` from `addListener`) — leaked listeners keep closures alive and fire duplicate handlers.
- On `pause`, stop timers, polling, animations and media.
- Watch WebView memory with DevTools / Safari heap snapshots; the OS may kill the WebView process under memory pressure, which appears as a reload or blank screen.

## Network

- Cache API responses appropriately (HTTP caching headers, service-side ETags, an app-level cache for offline).
- Compress responses (gzip/br) and avoid over-fetching.
- Avoid request waterfalls at startup; parallelise independent requests.

## Performance work procedure

1. Define the scenario (cold start, list scroll, screen transition) and device set.
2. Measure baseline 3+ runs, record median and spread with build type and device.
3. Profile to find the dominant cost (JS parse/execute, layout, network, native).
4. Change one thing, re-measure the same way.
5. Record before/after in `docs/quality/test-reports/` and, if it changes architecture (e.g. virtualisation library, CapacitorHttp), add an ADR.

## Sources

- https://capacitorjs.com/docs/apis/splash-screen
- https://capacitorjs.com/docs/apis/keyboard
- https://capacitorjs.com/docs/apis/http
- https://capacitorjs.com/docs/apis/app
- https://capacitorjs.com/docs/config
- https://capacitorjs.com/docs/cli/commands/copy
- https://capacitorjs.com/docs/updating/9-0
- https://capacitorjs.com/docs/v5/vscode/debugging (Safari / Chrome WebView debugging steps; older docs version, steps unchanged in principle)
