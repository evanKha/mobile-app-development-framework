# React Native: testing

Verified: 2026-12-09 against the sources listed in each section.

Test layers, tools and commands for React Native 0.88 apps (Expo and bare). Results are reported with PASSED / FAILED / PARTIAL / NOT RUN and the exact command (`${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`). Test reports go to `docs/quality/test-reports/`. Delegate planning and execution to `mobile:qa-engineer`.

## 1. Inspect first

| Check | Where |
|---|---|
| Test runner and preset | `jest.config.*` or `"jest"` key in `package.json` (bare template uses the `react-native` Jest preset; Expo projects commonly use `jest-expo`, check the project) |
| Component testing library | `@testing-library/react-native` in devDependencies |
| Mocks / setup | `jest.setup.*`, `__mocks__/`, `setupFiles` / `setupFilesAfterEnv` entries |
| E2E | `.detoxrc.*` and `e2e/` (Detox), `.maestro/` or `*.yaml` flows (Maestro), Appium configs |
| Native tests | `ios/<App>Tests/` (XCTest), `android/app/src/test` and `src/androidTest` |
| CI | `.github/workflows/*`, `eas.json` build profiles used for testing |
| Scripts | `package.json` `scripts` (`test`, `lint`, `typecheck`, `e2e:*`) |

Use the project's own scripts first. Adding a test dependency is a dependency change (safety rule 6, approval).

## 2. Test pyramid

| Layer | Tool | Scope | Runs on |
|---|---|---|---|
| Static | `tsc --noEmit`, ESLint | Types, lint rules, hooks rules | Node |
| Unit | Jest | Pure functions, reducers, hooks with mocked modules | Node |
| Component | Jest + React Native Testing Library | Rendering and interaction of screens/components | Node (no native code) |
| Native unit | XCTest, JUnit / Android instrumented tests | Custom native modules and components | Simulator / emulator / device |
| E2E | Detox, Maestro or Appium | Critical user flows on a real build | Simulator / emulator / device |
| Manual | Device checklist | Permissions, push, deep links, accessibility, offline | Real devices |

The React Native testing overview names Jest (shipped with the template, with a tailored preset), React Native Testing Library for components, and Detox, Appium and Maestro for E2E. Source: https://reactnative.dev/docs/testing-overview

## 3. Commands

| Purpose | Command | Notes |
|---|---|---|
| Type check | `npx tsc --noEmit` | Read-only |
| Lint | `npx eslint .` or `npm run lint` | Read-only unless `--fix` |
| Unit + component tests | `npx jest` or `npm test` | Add `--ci` in CI; `--coverage` for coverage report |
| Single file / pattern | `npx jest path/to/file.test.tsx` or `npx jest -t "<name>"` | |
| Update snapshots | `npx jest -u` | Only after reviewing each diff; never to make a red test green blindly |
| Expo health | `npx expo-doctor` | Detects dependency/SDK mismatches that cause test or build failures |
| iOS native tests | `xcodebuild test -workspace ios/<App>.xcworkspace -scheme <Scheme> -destination 'platform=iOS Simulator,name=<device>'` | Requires Xcode and a booted simulator; delegate to `mobile:ios-specialist` if failing |
| Android unit tests | `cd android && ./gradlew test` | JVM tests |
| Android instrumented | `cd android && ./gradlew connectedAndroidTest` | Needs a running emulator or device |
| E2E | Project's documented scripts (e.g. `npm run e2e:ios`) | Confirm the CLI syntax in the tool's current docs before writing new scripts |

If a command cannot run (no Xcode, no emulator, no credentials), report **NOT RUN** with the reason.

## 4. Unit and component tests

Guidance from https://reactnative.dev/docs/testing-overview (verified 2026-12-09):
- Test user-visible behaviour: rendered text, accessibility roles and labels, results of presses. Avoid asserting on props or internal state, and avoid relying on `testID` where a user-facing query works.
- React's test renderer is deprecated; use React Native Testing Library.
- Snapshot tests: keep them small; a snapshot is "correct" only because it was recorded; review diffs before `--updateSnapshot`. Prefer explicit expectations.

Practical rules:
- Mock native modules at the facade level (`src/native/*`), not deep inside libraries.
- Mock network with a request-level mock (e.g. MSW or a fake client) rather than mocking `fetch` per test.
- Use fake timers for debounce/retry logic; restore real timers after.
- Test hooks through a small host component or the library's `renderHook`.
- For Expo Router, test screens as components; route-level tests need the router's testing utilities (check the Expo Router docs for the current API before use).
- Each bug fix gets a regression test that fails before the fix.

## 5. End-to-end tests

Describe options neutrally and choose per project (ADR if new):

| Tool | Model | Notes (verified 2026-12-09 unless marked) |
|---|---|---|
| **Detox** | Gray-box: has access to app internals to synchronise with async work (network, animations), which aims to reduce flakiness | Built for React Native apps. Needs native build configuration per platform. https://wix.github.io/Detox/docs/introduction/getting-started/ |
| **Maestro** | UI automation using YAML flows | Works for mobile and web UIs. https://docs.maestro.dev/ |
| **Appium** | WebDriver-based cross-platform automation | Named as popular for iOS and Android in general. https://appium.io/ |

Rules from the React Native testing overview: run E2E against a **release** build, and reserve it for vital flows (authentication, core features, payments) because E2E is slower and more prone to flakiness.

Write E2E for: sign-in/sign-out, onboarding, the primary task flow, purchase/payment (sandbox only), deep link entry, and permission-denied paths.

Stability rules:
- Stable selectors: accessibility labels first; `testID` for elements without a user-facing label.
- No fixed sleeps; wait on visible conditions.
- Reset app state per test (fresh install or a test-only reset path that is excluded from release builds).
- Test backend or mocked server; never run E2E against production with real accounts.

Unverified: exact Detox and Maestro CLI commands and config file names. Read their current docs before adding scripts.

## 6. Native tests

- Custom Turbo Modules / Fabric components / Expo modules need tests on the native side for logic that JS tests cannot reach (parsing, threading, error mapping).
- iOS: XCTest target in `ios/`; Android: JUnit in `android/app/src/test`, instrumented tests in `src/androidTest`.
- In CNG projects native test targets are lost on prebuild unless added via config plugin or kept in a local module's own test setup. Record the choice.

## 7. Device matrix

Build the matrix from the project's supported range and analytics. A starting point:

| Dimension | Minimum coverage |
|---|---|
| iOS versions | Lowest supported (Expo SDK 58: iOS 16.4) and latest |
| Android versions | Lowest supported (Expo SDK 58: Android 7) and latest; one mid version |
| Form factors | Small phone, large phone, tablet if supported |
| Hardware | At least one real device per platform; one low-end Android device for performance |
| Settings | Dark mode, largest dynamic type / font scale, RTL if localised, reduced motion |
| Network | Offline, slow network, network switch during request |
| Lifecycle | Background/foreground, process death and restore, cold-start deep link |

Minimum versions source: https://docs.expo.dev/versions/latest/ (bare 0.88 minimums are Unverified; read the project's Podfile and Gradle config).

## 8. Accessibility checks

- Component tests query by role and label, which also verifies labels exist.
- Manual: VoiceOver (iOS), TalkBack (Android), large text, contrast.
- Tools: Accessibility Inspector (iOS), Accessibility Scanner (Android), Play pre-launch report. Source: research doc §8 (https://developer.android.com/guide/topics/ui/accessibility/testing).

## 9. Release-candidate verification (gate G5 input)

- [ ] `tsc`, lint, Jest: PASSED with counts.
- [ ] `npx expo-doctor` (Expo): no errors.
- [ ] Release build installed on real iOS and Android devices; dev menu not reachable.
- [ ] E2E critical flows PASSED on release builds.
- [ ] Deep links, push, permissions, offline checked manually and recorded.
- [ ] Crash reporting receives a test event with symbolicated JS stack (see [build-release.md](build-release.md)).

## Sources

- https://reactnative.dev/docs/testing-overview
- https://wix.github.io/Detox/docs/introduction/getting-started/
- https://docs.maestro.dev/
- https://appium.io/
- https://docs.expo.dev/versions/latest/
- https://developer.android.com/guide/topics/ui/accessibility/testing
