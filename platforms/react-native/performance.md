# React Native: performance

Verified: 2026-12-09 against the sources listed in each section.

How to measure and improve performance in React Native 0.88 apps. Use the project's own targets (PRD / NFRs). If none exist, record measurements without pass/fail judgement and propose targets for approval (`${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`). Never quote performance numbers that were not measured in this project.

## 1. Model

- Frame budget: devices display at least 60 fps, so each frame has at most 16.67 ms of work. Source: https://reactnative.dev/docs/performance
- **JS thread:** business logic, React rendering, API calls, touch handling. A busy JS thread delays JS-driven animations and touch feedback.
- **UI (main) thread:** native views and animations. Native stack navigators and `ScrollView` scrolling continue when the JS thread is busy.
- **Dev mode is slower** (`dev=true` adds warnings and checks). Always measure release builds. Same source.
- New Architecture (only architecture since 0.82): JSI-based Turbo Modules and the Fabric renderer replace the asynchronous bridge. Native calls can be synchronous, which also means a slow synchronous native method now blocks the JS thread. Keep native methods fast or make them async (Promise-returning).

## 2. Measure before changing

| Tool | Use for | Notes |
|---|---|---|
| **Perf Monitor** (Dev Menu → "Show Perf Monitor") | Separate JS and UI frame rates | Quick signal; dev build, so relative only |
| **React Native DevTools** | Performance panel (JS execution, React Performance tracks, network, User Timings in one timeline), Memory (heap snapshots), React Components, React Profiler (render and commit timing) | https://reactnative.dev/docs/react-native-devtools |
| **Android Studio Profiler** | System trace ("Capture System Activities"), CPU hotspots ("Find CPU Hotspots (Java/Kotlin Recording)"), memory | Run the app as profileable; the standalone `systrace` tool was removed from platform-tools. https://reactnative.dev/docs/profiling |
| **Instruments** (Xcode) | iOS CPU, memory, launch, hangs | https://reactnative.dev/docs/profiling |
| Perfetto | Viewing exported traces | Same source |

Reading a trace (from the profiling guide): find the UI thread, `mqt_js` (JS) and `mqt_native_modules` threads (plus RenderThread on Android). If the JS thread is busy across frames, the problem is in JavaScript; if UI or Render threads are busy, it is native views (heavy drawing or creating views during the interaction). Turn Development Mode off before profiling. https://reactnative.dev/docs/profiling

Record: device model, OS version, build type, the exact scenario, and the measured values in the test report.

## 3. Startup

- Hermes is the default engine and release builds precompile JS to bytecode, which the Hermes page says improves startup, memory and size versus JavaScriptCore. Verify Hermes at runtime with `!!global.HermesInternal`, and check that the `.hbc` bundle is actually loaded in non-standard bundle setups. https://reactnative.dev/docs/hermes
- Do less before the first screen: defer analytics/SDK initialisation, remote config fetches and large module imports until after first render or first interaction.
- Keep the root component tree small; lazy-load rarely used screens (Expo Router and React Navigation both render screens on demand; avoid importing all screens eagerly in a barrel file).
- Splash: hide it when the first meaningful screen is ready, not on a timer.
- See "Optimizing JavaScript loading": https://reactnative.dev/docs/optimizing-javascript-loading (linked from the performance page; read before applying inline requires or bundle changes).
- Measure cold start on a low-end Android device and an older supported iPhone in release mode.

## 4. Lists

- `FlatList`: implement `getItemLayout` when item heights are known to skip measurement; see "Optimizing FlatList Configuration" (https://reactnative.dev/docs/optimizing-flatlist-configuration) for windowing props. Source: https://reactnative.dev/docs/performance
- Third-party alternatives named by reactnative.dev: **FlashList** and **Legend List**. Adding either is a dependency change (approval); check New Architecture support and record in an ADR if it becomes the default list.
- Rules for any list:
  - Stable `keyExtractor` keys (IDs, not indexes).
  - Memoised row components (`React.memo`) with stable props; avoid inline objects/closures that change every render where profiling shows re-renders.
  - No `ScrollView` + `map` for long or unbounded data.
  - Images in rows sized explicitly and cached.

## 5. Re-render control

- Profile first with the React Profiler; fix the components that actually re-render too often.
- Keep state as local as possible; split contexts so a frequently changing value does not re-render the whole tree.
- Use selectors with equality checks in global stores.
- `useMemo` / `useCallback` / `React.memo` where the profiler shows benefit. If the project uses React Compiler, DevTools marks optimised components with a "Memo" badge; avoid manual memoisation that fights it. https://reactnative.dev/docs/react-native-devtools
- Avoid heavy work during render; move parsing/sorting to memoised selectors or off the interaction path.

## 6. Animations and interactions

From https://reactnative.dev/docs/performance:
- `Animated` runs on the JS thread unless `useNativeDriver: true`.
- `LayoutAnimation` uses Core Animation and is unaffected by JS or main-thread drops, but supports fire-and-forget animations only.
- Defer expensive work after navigation transitions (`requestIdleCallback`), or wrap heavy `onPress` work in `requestAnimationFrame` so press feedback renders first.
- On iOS, animate images with `transform: [{scale}]` rather than width/height.
- On Android, `renderToHardwareTextureAndroid` can help moving views with text over images, but overuse increases memory.
- Gesture- and animation-heavy UIs commonly use third-party libraries that run work on the UI thread; treat adoption as an approved dependency decision.

## 7. Images and assets

- Size images to their display size; do not ship oversized assets.
- Use a caching image component where lists show remote images (Expo `expo-image` or a community library; check docs before adding).
- Prefer vector icons or SVG for simple glyphs; keep asset count per screen modest.
- Check bundle and app size after adding assets or libraries (compare AAB/IPA sizes between builds).

## 8. Logging and release hygiene

- `console.*` calls are a JS thread bottleneck, including those from libraries. Strip them in production with `babel-plugin-transform-remove-console` configured in Babel's `env.production`. https://reactnative.dev/docs/performance (adding the plugin is a dependency change: approval).
- Remove dev-only middleware (loggers, Flipper-era plugins) from release builds.

## 9. Memory

- Use DevTools Memory heap snapshots for JS leaks: listeners and subscriptions not removed in effect cleanups, timers, large caches without limits.
- Native memory: Instruments (Allocations/Leaks) and Android Studio memory profiler.
- Test long sessions: navigate the main flow repeatedly and compare heap snapshots.

## 10. Build speed (developer experience)

- See https://reactnative.dev/docs/build-speed (linked from the performance page) before changing build caching. Changes to Gradle or CI caching are configuration changes; record them.

## 11. Performance review checklist

- [ ] Measurements taken on release builds, on named devices, with method recorded.
- [ ] Hermes confirmed in the release build.
- [ ] Startup path audited for eager work.
- [ ] Long lists virtualised with stable keys and memoised rows.
- [ ] Animations on the native driver or UI-thread library where needed.
- [ ] No `console.*` output in release.
- [ ] Synchronous native methods are fast; slow ones are async.
- [ ] Results and proposed targets recorded in `docs/quality/test-reports/`.

## Sources

- https://reactnative.dev/docs/performance
- https://reactnative.dev/docs/profiling
- https://reactnative.dev/docs/react-native-devtools
- https://reactnative.dev/docs/hermes
- https://reactnative.dev/docs/optimizing-flatlist-configuration
- https://reactnative.dev/docs/optimizing-javascript-loading
- https://reactnative.dev/docs/build-speed
- https://reactnative.dev/blog/2025/10/08/react-native-0.82
