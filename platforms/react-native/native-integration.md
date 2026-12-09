# React Native: native integration

Verified: 2026-12-09 against the sources listed in each section.

How to add or change native code in a React Native 0.88 app. Since 0.82 the New Architecture is the only architecture, so new native code is one of: a **Turbo Native Module**, a **Fabric Native Component**, or an **Expo module** (Expo Modules API). Source: https://reactnative.dev/blog/2025/10/08/react-native-0.82

Native work needs an approved spec (gate GS). Adding a third-party native library is a dependency change (safety rule 6). In CNG projects, native changes must be expressed through config plugins or local modules, never by editing generated `ios/`/`android/`.

## 1. Choose the approach

| Need | Prefer | Why |
|---|---|---|
| Capability already offered by an Expo SDK package or a maintained library with New Architecture support | That package (approval to add) | Less native code to own |
| Custom native API, Expo project or Expo modules installed | **Expo Modules API** (Swift / Kotlin) | Works with CNG via local modules; uses JSI; performance similar to Turbo Modules (docs.expo.dev/modules/overview) |
| Custom native API, bare project without Expo modules, or need C++ / Objective-C++ | **Turbo Native Module** with Codegen | Core React Native mechanism |
| Custom native view | **Fabric Native Component** with Codegen, or an Expo module view | Core mechanism / Expo equivalent |
| Shared logic across platforms in C++ | C++ Turbo Module (check reactnative.dev for the current guide) | Single implementation |

## 2. Turbo Native Modules (Codegen)

Steps from https://reactnative.dev/docs/turbo-native-modules-introduction (verified 2026-12-09):

1. **Spec:** a typed file in a specs folder, named with the `Native` prefix, e.g. `specs/NativeLocalStorage.ts`. It declares `export interface Spec extends TurboModule { ... }` and exports `TurboModuleRegistry.getEnforcing<Spec>('NativeLocalStorage')`.
   - `TurboModuleRegistry.get<T>(name)` returns `null` when the module is missing; `getEnforcing<T>(name)` throws. Use `getEnforcing` only for modules that must always exist.
2. **`codegenConfig` in `package.json`:**
   ```json
   "codegenConfig": {
     "name": "NativeLocalStorageSpec",
     "type": "modules",
     "jsSrcsDir": "specs",
     "android": { "javaPackageName": "com.nativelocalstorage" },
     "ios": { "modulesProvider": { "NativeLocalStorage": "RCTNativeLocalStorage" } }
   }
   ```
3. **Run Codegen:**
   - Android: `cd android && ./gradlew generateCodegenArtifactsFromSchema` (also runs on every Android build).
   - iOS: `cd ios && bundle install && bundle exec pod install` (Codegen runs as a script phase of the CocoaPods-generated project). The guide documents CocoaPods only.
4. **Android implementation:** a module class extending the generated spec class (Kotlin or Java), a package class extending `BaseReactPackage` that returns `ReactModuleInfo` with `isTurboModule = true`, registered in `MainApplication`'s `getPackages()`.
5. **iOS implementation:** an Objective-C++ (`.mm`) class conforming to the generated spec protocol, implementing `getTurboModule:` to return the generated `...SpecJSI` object and `+ moduleName`. Map it in `ios.modulesProvider`, then re-run `bundle exec pod install`.
6. **Use from JS** through the spec's default export, wrapped in an app-level facade.

Spec typing rules: keep method signatures simple and serialisable; 0.88 adds `ArrayBuffer` support for Java TurboModules (mapped to `com.facebook.react.bridge.ArrayBuffer`), so binary data no longer needs Base64. Source: https://reactnative.dev/blog/2026/10/19/react-native-0.88

## 3. Fabric Native Components (Codegen)

From https://reactnative.dev/docs/fabric-native-components-introduction (verified 2026-12-09):

- Spec file must be named `<Name>NativeComponent.ts` (the suffix is how Codegen finds it). It exports `codegenNativeComponent<NativeProps>('CustomWebView') as HostComponent<NativeProps>`, with props extending `ViewProps` and events typed via `CodegenTypes` (e.g. `BubblingEventHandler`).
- `codegenConfig.type` is `"components"`; iOS maps component names to classes with `ios.componentProvider`.
- Android: Codegen generates a `...ManagerInterface` and `...ManagerDelegate`; implement a view manager (e.g. extending `SimpleViewManager`) and a package extending `BaseReactPackage`, then register it in `MainApplication`.
- iOS: a class extending `RCTViewComponentView` in Objective-C++, implementing the generated props protocol, `updateProps:oldProps:` and `componentDescriptorProvider`.
- Prop names must match exactly between spec and native code (case-sensitive).

## 4. Expo Modules API

Sources: https://docs.expo.dev/modules/overview/ and https://docs.expo.dev/modules/get-started/ (verified 2026-12-09).

- Modules and views are written in **Swift** and **Kotlin**; they use JSI and support the New Architecture.
- Create a local module from the project root: `npx create-expo-module@latest --local` (Yarn/pnpm/Bun: `yarn create expo-module --local`, etc.). It creates `modules/<name>/` with `android/`, `ios/`, `src/`, `expo-module.config.json`, `index.ts`.
- If `ios/`/`android/` do not exist yet, the guide says to run `npx expo prebuild --clean` (approval required if native dirs are committed).
- Local modules are autolinked; rebuild the native app (`npx expo run:ios|android`) after native changes. Expo Go cannot load them; use a development build.

## 5. Legacy modules and the interop layer

- Interop layers remain after 0.82 so many legacy-API modules and view managers still load (https://reactnative.dev/blog/2025/10/08/react-native-0.82). They are a compatibility path, not a target: new code must use the APIs above.
- For each third-party native library, check before adding or upgrading: New Architecture support stated by the maintainer, recent release, open issues mentioning Fabric/TurboModules, and (Expo) presence in the SDK's compatible versions via `npx expo install` / `npx expo-doctor`.
- Libraries that rely on Legacy internals that interop does not cover may fail at runtime, not at build time. Test the screens that use them on both platforms.
- Record each native dependency and its New Architecture status in `docs/audit/DEPENDENCIES.md`.

## 6. Permissions

| Platform | Mechanism | Where |
|---|---|---|
| iOS | Purpose strings `NS*UsageDescription` in `Info.plist`; runtime prompt by the native API | Expo: `ios.infoPlist` in app config or the package's config plugin options. Bare: `ios/<App>/Info.plist` |
| Android | `<uses-permission>` in `AndroidManifest.xml`; dangerous permissions requested at runtime (`PermissionsAndroid` in core, or the library's own API) | Expo: `android.permissions` in app config or plugin options. Bare: `android/app/src/main/AndroidManifest.xml` |

Rules:
- Request at the moment of use, after explaining why; handle denied and "don't ask again" states.
- Purpose strings must describe the real use; delegate review to `mobile:ios-specialist`.
- Remove permissions merged in by libraries that the app does not need (Android manifest merger; check the merged manifest in the build output).
- Every new permission is reflected in privacy declarations (App Privacy, Data safety). See [security.md](security.md).

## 7. Config plugins

- Use the package's own config plugin when it provides one (listed in app config `plugins`, with options).
- Write a custom plugin only when no app config field or package plugin exists. Keep it idempotent; CNG recommends `prebuild --clean` because some plugins are not. Source: https://docs.expo.dev/workflow/continuous-native-generation/
- After changing plugins, regenerate in a throwaway branch and diff `ios/`/`android/` to review the effect, even if the dirs are gitignored.

## 8. iOS dependency manager status

- 0.88: CocoaPods fully supported; SPM experimental and opt-in (`npx react-native spm`); the release post plans SPM as default in 0.89 with a CocoaPods opt-out. Libraries can declare SwiftPM settings in `package.json` under `swiftpmConfig`. Source: https://reactnative.dev/blog/2026/10/19/react-native-0.88
- Do not switch an app to SPM as a side effect of another task: it is a planned, approved change (gate GM or an ADR).

## 9. When to involve specialists

| Situation | Agent |
|---|---|
| Objective-C++/Swift module code, Xcode build settings, entitlements, `Info.plist`, privacy manifest, `SceneDelegate` adoption | `mobile:ios-specialist` |
| Kotlin/Java module code, Gradle/AGP, manifest, R8 rules, Play target API | `mobile:android-specialist` |
| JS facade, Codegen spec, app integration, tests | `mobile:mobile-developer` |
| New permission, storage of sensitive data, WebView, crypto | `mobile:security-reviewer` (review) |
| Choosing between native approaches or adding a native dependency with long-term cost | `mobile:mobile-architect` (ADR) |

## 10. Done checklist for native changes

- [ ] Spec approved; approach recorded (Turbo / Fabric / Expo module / library).
- [ ] Codegen runs clean on both platforms (Gradle task and `pod install` output checked).
- [ ] JS facade typed and mocked in unit tests.
- [ ] Debug and release builds succeed on both platforms (commands and exit codes recorded).
- [ ] Manual or e2e test on at least one real device per platform for hardware-dependent features.
- [ ] Permissions, purpose strings and privacy declarations updated.
- [ ] `docs/audit/DEPENDENCIES.md` / `TECHNICAL-STACK.md` updated.

## Sources

- https://reactnative.dev/docs/turbo-native-modules-introduction
- https://reactnative.dev/docs/fabric-native-components-introduction
- https://reactnative.dev/blog/2025/10/08/react-native-0.82
- https://reactnative.dev/blog/2026/10/19/react-native-0.88
- https://docs.expo.dev/modules/overview/
- https://docs.expo.dev/modules/get-started/
- https://docs.expo.dev/workflow/continuous-native-generation/
