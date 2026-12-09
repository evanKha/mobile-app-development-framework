# Migration types

Per-type notes for planning. Facts carry a source and verification date. Re-verify them against the official guide before the plan is approved, and record the date you verified in the plan. The adapter's `upgrades.md` has the detailed, platform-specific steps.

## Capacitor major upgrade (e.g. 8 → 9)
Adapter: `${CLAUDE_PLUGIN_ROOT}/platforms/capacitor/upgrades.md`.
Verified 2026-12-09 (from `docs/research/mobile-platform-research.md`, source https://capacitorjs.com/docs/updating/9-0):
- Capacitor 9 requires Node 24+, Xcode 27+, Android Studio 2026.1.4+.
- Capacitor 9 targets iOS deployment target 16.0; Android minSdk 26, compileSdk 37, targetSdk 37.
- Breaking changes include: SwiftUI `App` entry point on iOS, R8 by default for Android release builds, edge-to-edge on Android, `cap run --url` replacing `-l/--host/--port`, `ACCESS_LOCAL_NETWORK` for apps targeting API 37.
- In v9, SPM builds Capacitor from source in `node_modules/@capacitor/ios`, so `npm install` then `npx cap sync ios` before Xcode resolves packages.
Capacitor 8 baseline (source https://capacitorjs.com/docs/updating/8-0, verified 2026-12-09): iOS 15.0, minSdk 24, compile/target 36, Xcode 26+, Node 22+.
Planning notes:
- Raising minimum OS drops users on older OS versions: this is a product decision for the user, recorded in the plan.
- Check every `@capacitor/*` and third-party plugin for a version that supports the target major before step 1. A plugin without one is a blocker or needs a replacement step.
- Typical step order: toolchain check → core packages → official plugins → third-party plugins → iOS project changes → Android project changes → app code for breaking APIs. The adapter and official guide decide the exact order.

## CocoaPods → Swift Package Manager (Capacitor iOS)
Verified 2026-12-09 (source https://capacitorjs.com/docs/updating/9-0): SPM is the default for new Capacitor projects since v8 and CocoaPods is opt-in. CocoaPods Trunk is expected to become read-only on 2 Dec 2026, and the guide suggests moving to SPM.
Planning notes: inventory every pod and whether an SPM package exists for it; plugins without SPM support block the switch. Keep the switch in its own step(s), separate from a framework major upgrade, so either can be rolled back alone. Record an ADR.

## React Native version upgrade
Adapter: `${CLAUDE_PLUGIN_ROOT}/platforms/react-native/upgrades.md`.
Verified 2026-12-09:
- Upgrade Helper (https://react-native-community.github.io/upgrade-helper/) shows the template diff between versions. Source: https://reactnative.dev/docs/upgrading.
- The New Architecture is the only architecture since 0.82; `newArchEnabled=false` / `RCT_NEW_ARCH_ENABLED=0` are ignored. Source: https://reactnative.dev/blog/2025/10/08/react-native-0.82.
- Current stable 0.88 (19 Oct 2026). Source: https://reactnative.dev/blog/2026/10/19/react-native-0.88.
Planning notes: an upgrade that crosses 0.82 from a Legacy-Architecture app requires every native module to work on the New Architecture (interop layers remain, per the 0.82 post); audit native modules first. Framework recommendation (Assumption, not an official rule): smaller version jumps make regressions easier to attribute.

## Expo SDK upgrade
Verified 2026-12-09 (source https://reactnative.dev/docs/upgrading): Expo projects upgrade one SDK version at a time. Plan one step group per SDK version. Expo SDK 58 corresponds to React Native 0.88 and requires iOS 16.4+, Xcode 26.4+ (source https://docs.expo.dev/versions/latest/).

## Swift 6 language mode (native iOS, or native code in hybrid apps)
Adapter: `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/upgrades.md` (exact build settings and diagnostics live there).
Planning notes (framework approach): migrate target by target or package by package, starting with leaf modules; address concurrency diagnostics before switching the language mode for a module; record warning counts per step; never silence diagnostics with unchecked annotations without a recorded justification. No version facts are stated here; take them from the adapter or https://www.swift.org/.

## Cordova → Capacitor
Verified 2026-12-09 (source https://capacitorjs.com/docs/cordova/migrating-from-cordova-to-capacitor):
- Work on a separate branch.
- Build the web app, then `npx cap init` using the app name from `config.xml` and the bundle ID from the `<widget>` element's `id`.
- `npx cap add ios` and `npx cap add android`; Capacitor installs compatible Cordova plugins listed in `package.json` into the new native projects.
- Replace Cordova plugins with Capacitor equivalents one at a time, removing the old one and running `npx cap sync`.
- Capacitor can run alongside Cordova; remove `config.xml` and the `platforms` and `plugins` folders only after testing.
Planning notes: adding Capacitor packages and removing plugins are dependency changes (approval per command). The bundle ID and signing must stay identical to the store listing; verify before the first build. One plugin replacement per step.

## Architecture modernisation
Examples: state management replacement, navigation library change, module extraction, UIKit → SwiftUI screens, offline layer introduction.
Planning notes: requires an ADR (G3) before GM. Use incremental replacement: introduce the new structure next to the old one, move one feature or screen per step, keep both working until the last step, then remove the old path. Add characterisation tests for each moved feature before moving it.

## Tier 2 platforms (Flutter, native Android)
No `upgrades.md` exists for these. Use the official guides (Flutter release notes and upgrade docs; Android Gradle Plugin release notes and upgrade assistant documentation) and verify each fact before planning.
