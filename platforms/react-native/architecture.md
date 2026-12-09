# React Native: architecture

Verified: 2026-12-09 against the sources listed in each section.

How to inspect, design and review the structure of a React Native 0.88 app (Expo or bare). Architecture decisions for a project go into its `docs/architecture/OVERVIEW.md` and ADRs (gate G3). Restructuring an existing app is safety rule 7 (approval, and gate GM via `/mobile:migrate`).

## 1. Runtime model (what the architecture must respect)

- **New Architecture only** (since 0.82): Fabric renderer, Turbo Native Modules, JSI. There is no bridge-mode fallback; `newArchEnabled=false` is ignored. Source: https://reactnative.dev/blog/2025/10/08/react-native-0.82
- **Threads:** the JavaScript thread runs business logic, React rendering, API calls and touch handling. The UI (main) thread runs native views and animations. Heavy JS delays JS-driven animations and touch feedback. Source: https://reactnative.dev/docs/performance
- **Hermes** is the JS engine by default; release builds ship Hermes bytecode. Source: https://reactnative.dev/docs/hermes
- **Events (0.88):** event dispatching uses the W3C `EventTarget` model with capture and bubble phases by default. Code that reaches into React Native event internals may break. Source: https://reactnative.dev/blog/2026/10/19/react-native-0.88

Design consequence: keep the JS thread free during interactions, push long work off the render path, and keep native work in native modules (see [native-integration.md](native-integration.md)).

## 2. What to inspect in an existing app

| Area | Look at | Record |
|---|---|---|
| Entry | `package.json` `"main"`, `index.js`/`index.ts`, `App.tsx`, `app/_layout.tsx` | Entry file, root providers (theme, query client, store, safe area, gesture handler) |
| Navigation | `expo-router` dep + `app/` or `src/app/` dir; or `@react-navigation/*` deps and a `NavigationContainer` | Library, route list, auth gating, deep link config |
| State | Dependencies such as Redux Toolkit, Zustand, Jotai, MobX, React Context use | Global vs server vs local state split |
| Data fetching | `fetch`/axios wrappers, TanStack Query, Apollo/urql, generated API clients | Where base URLs come from, auth header injection, retry and caching |
| Storage | AsyncStorage, MMKV, SQLite (`expo-sqlite` or others), `expo-secure-store`, `react-native-keychain`, file system | What data is stored where, and whether any token sits in unencrypted storage |
| Config | `app.config.*`, `.env*`, `react-native-config`, `EXPO_PUBLIC_*` usage, `eas.json` env | Which values are per-environment, which might be secrets |
| Native | `ios/`, `android/`, `modules/`, `specs/`, config plugins in app config `plugins` | Custom native code inventory |
| Tests | `jest.config.*` or `jest` key, `__tests__/`, `e2e/`, `.maestro/` | Coverage of critical flows |

Write the result to `docs/architecture/CODEBASE-MAP.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/architecture/CODEBASE-MAP.md`). Describe behaviour only from code read (brownfield rule).

## 3. Recommended structure (new code)

Feature-oriented layout. Adapt to what exists; do not reorganise an existing app without approval.

```
src/
├── app/                 # Expo Router routes (thin: compose feature screens)
├── features/<name>/     # screens, components, hooks, api, state, tests per feature
├── shared/ui/           # design-system components
├── shared/lib/          # http client, storage wrappers, logging, analytics
├── shared/config/       # typed runtime config (non-secret)
└── native/              # JS wrappers around Turbo/Expo modules
```

Rules:
- Screens call hooks; hooks call services; services call the HTTP client or native wrappers. Components do not call `fetch` directly.
- Wrap every native module behind a typed JS facade so tests can mock it and the module can be swapped.
- Keep platform differences in `*.ios.tsx` / `*.android.tsx` files or `Platform.OS` checks inside one small module, not scattered across screens.

## 4. Navigation

| Option | Detect | Notes |
|---|---|---|
| **Expo Router** | `expo-router` dependency, `"main": "expo-router/entry"`, routes in `app/` or `src/app/` with `_layout.tsx`, `"expo-router"` in app config `plugins` | File-based routing. Deep link scheme from `expo.scheme` in app config. Source: https://docs.expo.dev/router/installation/ |
| **React Navigation** | `@react-navigation/native` and navigator packages | Config-based. Deep links through the `linking` option of the navigation container |
| Other (e.g. react-native-navigation) | Corresponding dependency | Native navigation per screen. Treat as existing decision; do not migrate without approval |

Review checklist: auth-gated routes cannot be reached by deep link without auth; back behaviour on Android; state restoration after process death; modal vs stack usage consistent with `docs/design/NAVIGATION.md`.

## 5. State and data

- Separate **server state** (cached remote data: a query library or equivalent) from **client state** (UI, session) and **form state**.
- Keep secrets and tokens out of global stores that are persisted or logged. The React Native security page warns against persisting sensitive form data in Redux and against sending tokens to monitoring tools. Source: https://reactnative.dev/docs/security
- Derive values instead of duplicating them; memoise selectors to limit re-renders (see [performance.md](performance.md)).
- All network calls use HTTPS. Base URL comes from non-secret config; auth tokens come from secure storage at runtime.

## 6. Storage

| Data | Store in | Do not store in |
|---|---|---|
| Access/refresh tokens, passwords, keys | `expo-secure-store` (Keychain on iOS; SharedPreferences encrypted with Android Keystore) or `react-native-keychain` | AsyncStorage, MMKV without encryption, plain files, Redux persist |
| Non-sensitive preferences, cache | AsyncStorage (community package) or another key-value store | Secure store (size and performance limits) |
| Structured / large data | SQLite (`expo-sqlite` or a community library) or a sync database | AsyncStorage blobs |
| Files (media, downloads) | App sandbox via `expo-file-system` or a community file system library | Shared/external storage without need |

Facts (verified 2026-12-09):
- Async Storage is "an asynchronous, unencrypted, key-value store"; do not use it for tokens or secrets. https://reactnative.dev/docs/security
- `expo-secure-store`: Keychain (iOS), Keystore-encrypted SharedPreferences (Android); no Expo-enforced size limit but the platform may reject large values; data is removed on Android uninstall and may persist on iOS reinstall (not guaranteed); Expo excludes SecureStore data from Android Auto Backup when no custom backup config exists. https://docs.expo.dev/versions/latest/sdk/securestore/
- Secure storage is not meant to be the only copy of critical data. Same source.

Framework rule: code written under this framework never stores tokens or credentials in AsyncStorage (`${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`).

## 7. Offline behaviour

Decide per feature and record it in the technical design:
- Read path: cache-first or network-first; maximum staleness; what the UI shows offline.
- Write path: queue mutations locally, retry with backoff, resolve conflicts (last-write-wins or server-merge), and show pending state.
- Detect connectivity with a network-state library, but treat "connected" as a hint; handle request failures anyway.
- Never queue sensitive payloads in unencrypted storage.

## 8. Deep links and universal / app links

- Custom scheme (`expo.scheme` or native `CFBundleURLTypes` / Android intent filters) is not secure: any app can claim it. Do not put sensitive data in links. Prefer Universal Links (iOS) and App Links (Android) for content links. Source: https://reactnative.dev/docs/security
- Universal Links need the Associated Domains entitlement and `apple-app-site-association` on the domain; App Links need `assetlinks.json` and verified intent filters. Delegate entitlements to `mobile:ios-specialist` and manifest work to `mobile:android-specialist`.
- Validate every incoming URL in one place: allowed hosts and paths, parameter types, auth state. See [security.md](security.md).
- Test cold start and warm start link handling on both platforms.

## 9. Configuration and environments

- Expo: `app.config.ts` can read environment variables at build time to vary bundle ID, name, icons per environment. Only `EXPO_PUBLIC_*` variables are inlined into JS, and they are visible in plain text in the compiled app. `.env.local` files belong in `.gitignore`. Source: https://docs.expo.dev/guides/environment-variables/
- Bare: `react-native-config` / `react-native-dotenv` are for environment configuration such as endpoints, not secrets. Source: https://reactnative.dev/docs/security
- EAS: environment variables can be set per build profile in `eas.json` or in the Expo dashboard; `eas env:pull` writes a chosen environment to `.env.local`. Source: https://docs.expo.dev/guides/environment-variables/
- Secrets (API keys with spending power, signing material, service credentials) belong on a server or in CI/EAS secret storage, referenced by name only.

## 10. Config plugins (Expo)

- Config plugins modify native projects during prebuild (Info.plist, entitlements, AndroidManifest, Gradle). Listed in the app config `plugins` array.
- In CNG projects, every native change must be expressed as app config or a config plugin. Some plugins are not idempotent, which is why `prebuild --clean` is the recommended mode. Source: https://docs.expo.dev/workflow/continuous-native-generation/
- Review custom plugins like native code: they run at build time with full file access.

## 11. Architecture review checklist

- [ ] Platform and Expo/bare/CNG status recorded with evidence.
- [ ] Navigation library identified; deep link entry points listed and validated.
- [ ] No token or secret in AsyncStorage, Redux persist, logs, or JS config.
- [ ] Server/client state separation is clear; network layer is single and HTTPS-only.
- [ ] Native code inventory complete (modules, components, config plugins, third-party native libraries).
- [ ] Every third-party native library checked for New Architecture support.
- [ ] Offline behaviour defined for each critical flow.
- [ ] Decisions recorded as ADRs.

## Sources

- https://reactnative.dev/blog/2025/10/08/react-native-0.82
- https://reactnative.dev/blog/2026/10/19/react-native-0.88
- https://reactnative.dev/docs/performance
- https://reactnative.dev/docs/hermes
- https://reactnative.dev/docs/security
- https://docs.expo.dev/router/installation/
- https://docs.expo.dev/versions/latest/sdk/securestore/
- https://docs.expo.dev/guides/environment-variables/
- https://docs.expo.dev/workflow/continuous-native-generation/
