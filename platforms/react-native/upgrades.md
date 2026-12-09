# React Native: upgrades

Verified: 2026-12-09 against the sources listed in each section.

How to plan and run React Native and Expo SDK upgrades. Every upgrade changes dependencies (safety rule 6) and often native projects (safety rule 8). Work on a dedicated git branch, with an approved plan (run through `/mobile:migrate`, gate GM), and record the decision in an ADR.

## 1. Current targets

| Item | Value | Source (verified 2026-12-09) |
|---|---|---|
| React Native | 0.88 (React 19.3.0) | https://reactnative.dev/blog/2026/10/19/react-native-0.88 |
| Expo SDK | 58 (aligned with RN 0.88) | https://docs.expo.dev/versions/latest/ |
| Architecture | New Architecture only since 0.82; 0.81 / SDK 54 were the last with Legacy | https://reactnative.dev/blog/2025/10/08/react-native-0.82 |
| Node | 22.11.0+ | https://reactnative.dev/docs/set-up-your-environment |
| 0.87 → 0.88 | No user-facing breaking changes; deprecations listed in the post | https://reactnative.dev/blog/2026/10/19/react-native-0.88 |
| Next | 0.89 plans SPM as the default iOS dependency manager (CocoaPods opt-out) | Same post (a plan, not a released fact) |

## 2. Before starting (read-only)

1. Record current versions: `react-native`, `react`, `expo` (declared and resolved), Node, Xcode, JDK, AGP/Gradle, iOS deployment target, Android `minSdk`/`compileSdk`/`targetSdk`.
2. Read release notes for **every** version between current and target (React Native blog, Expo SDK changelogs). List breaking changes and deprecations that touch the code.
3. Inventory native dependencies (`package.json` + `ios/Podfile.lock` + Gradle) and check each for:
   - New Architecture support (mandatory when crossing 0.82 / SDK 55).
   - Support for the target RN / Expo SDK version (maintainer docs, releases, issue tracker).
   - Expo: what `npx expo-doctor` reports for the target SDK (run after the bump, read-only).
4. Check the build baseline: tests, lint, type check and both platform builds pass **before** the upgrade (record results). An upgrade started on a red baseline cannot be verified.
5. Write the plan: target version, steps, libraries to bump or replace, test plan, rollback. Get approval.

## 3. Expo projects

Source: https://docs.expo.dev/workflow/upgrading-expo-sdk-walkthrough/ (verified 2026-12-09)

- Upgrade **one SDK version at a time** to isolate breakages.

| Step | Command | Approval / effect |
|---|---|---|
| 1. Bump Expo | `npm install expo@^<SDK>.0.0` (or `yarn add` / `pnpm add` / `bun install` equivalent) | **Approval** (dependency change; guarded) |
| 2. Align packages | `npx expo install --fix` | **Approval** (guarded). Rewrites dependency versions |
| 3. Diagnose | `npx expo-doctor` | Read-only |
| 4a. CNG projects | Regenerate native dirs: the guide says delete `android`/`ios` and let `npx expo prebuild` / `npx expo run:ios` / EAS regenerate them | Native dirs are generated output; deleting them is fine **only** if they are not committed with custom changes |
| 4b. Non-CNG (committed native dirs) | `npx pod-install` for iOS, then apply native changes from the Native project upgrade helper (https://docs.expo.dev/bare/upgrade/) | Review every native diff |
| 5. Release notes | Apply the SDK changelog's "Upgrading your app" steps | Code changes under the plan |

The guide mentions Expo's own agent skill (`expo-upgrade`) and says to review any proposed changes before accepting them; the same applies to changes made under this framework.

## 4. Bare / community CLI projects

Source: https://reactnative.dev/docs/upgrading (verified 2026-12-09)

1. Open the **Upgrade Helper** (https://react-native-community.github.io/upgrade-helper/), choose the current and target versions.
2. Apply `package.json` changes first: `npm install react-native@<VERSION>` and `npm install react@<REACT_VERSION>` (or `yarn add`). **Approval** (dependency change).
3. Apply the generated-file diffs (iOS project, Podfile, AppDelegate/SceneDelegate, Gradle files, `MainApplication`) by hand. Do not overwrite files wholesale; merge.
4. Reinstall pods: `cd ios && bundle install && bundle exec pod install`.
5. Rebuild both platforms. If the app still runs the old version, clear caches (see [troubleshooting.md](troubleshooting.md)); the upgrading page points to `react-native-clean-project` for that.

Delegate iOS native diffs to `mobile:ios-specialist` and Android Gradle/AGP diffs to `mobile:android-specialist`.

## 5. Library compatibility

- Interop layers let many legacy-API libraries load under the New Architecture, but they are not a guarantee. Libraries that use Legacy internals may fail at runtime. https://reactnative.dev/blog/2025/10/08/react-native-0.82
- For each blocking library: upgrade (approval), replace with a maintained alternative (ADR), fork/patch (record in `docs/audit/TECHNICAL-DEBT.md`), or postpone the upgrade.
- 0.88 deprecations to search for: `InitializeCore` (use `'react-native/setup-env'`), `experimental_backgroundSize/Position/Repeat` (use unprefixed names), `InputAccessoryView` (iOS), `ReactFragment.fabricEnabled`, `ReactImageManager` `String?` overloads. Code that reaches into RN event internals may break with the `EventTarget` event model. https://reactnative.dev/blog/2026/10/19/react-native-0.88
- Patch files (`patches/` with patch-package or equivalent) must be re-checked against the new versions.

## 6. Toolchain changes that often come with upgrades

- Node version (`.nvmrc`, `engines`, CI image).
- Xcode version and iOS deployment target; adopting `SceneDelegate` for Xcode 27 builds (0.88).
- JDK / AGP / Gradle wrapper / `compileSdk` / `targetSdk` (Expo SDK 58: compileSdk 37, targetSdk 36). Gradle version bumps need approval (safety rule 6).
- CocoaPods → SPM (0.89 plan): a separate, planned change, not part of a version bump unless approved.

## 7. Test plan

Minimum after each step (each SDK / each minor RN version):

- [ ] `npm ci` (or equivalent) from the new lockfile succeeds.
- [ ] `npx tsc --noEmit`, lint, `npx jest`: compare counts with the baseline.
- [ ] `npx expo-doctor` clean (Expo).
- [ ] Debug build runs on iOS simulator and Android emulator.
- [ ] Release build on both platforms (commands and exit codes recorded).
- [ ] E2E critical flows on release builds.
- [ ] Manual check of screens using native libraries (camera, maps, payments, auth, push, deep links, WebViews).
- [ ] Startup and a key interaction measured and compared with the baseline (see [performance.md](performance.md)).
- [ ] Crash reporting and source maps still work.

Results go to `docs/quality/test-reports/` with PASSED / FAILED / PARTIAL / NOT RUN.

## 8. Rollback

- All upgrade work happens on a branch (e.g. `upgrade/rn-0.88`); the base branch stays releasable.
- Rollback = abandon or revert the branch. Do not delete branches or reset history without approval (safety rule 4).
- If an upgraded binary has shipped: store rollback means shipping a new build from the previous code with a higher build number; OTA updates must match the binary's `runtimeVersion` (an upgraded native runtime cannot receive updates built for the old one, and vice versa). Coordinate with `/mobile:deploy`.
- Keep the pre-upgrade lockfile and `Podfile.lock` in git history for reference.

## 9. Documentation updates

- `docs/architecture/TECHNICAL-STACK.md` (versions, toolchain).
- ADR for the upgrade decision and for any library replacement.
- `docs/audit/DEPENDENCIES.md` (New Architecture status per native library).
- `CHANGELOG.md` → `Unreleased` if user-visible behaviour changed.

## Sources

- https://reactnative.dev/docs/upgrading
- https://react-native-community.github.io/upgrade-helper/
- https://reactnative.dev/blog/2026/10/19/react-native-0.88
- https://reactnative.dev/blog/2025/10/08/react-native-0.82
- https://reactnative.dev/docs/set-up-your-environment
- https://docs.expo.dev/workflow/upgrading-expo-sdk-walkthrough/
- https://docs.expo.dev/bare/upgrade/
- https://docs.expo.dev/versions/latest/
