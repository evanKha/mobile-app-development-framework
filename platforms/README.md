# Platform adapters

Platform knowledge, loaded on demand (ADR-0005). A skill first identifies the app's platforms, then reads only the matching adapters:

```bash
"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .
```

The project's recorded choice is in `.mobile-framework/config` (`platforms=`).

Stacks the detector recognises but has no adapter for are listed under `unsupported:` (`cordova`, `dotnet-maui`, `xamarin`, `dotnet`, `nativescript`, `kotlin-multiplatform`). They mark the repository as an existing app; skills must not load an adapter for them or guess stack-specific commands. A workspace root (npm/pnpm workspaces, Nx, Turborepo, Lerna, Melos) reports `monorepo: yes` and candidate app directories; run the detector again with `--target <app dir>`.

| Platform id | Stack | Tier | Files |
|---|---|---|---|
| `capacitor` | Capacitor (web app in a native shell) | 1 | ADAPTER, architecture, native-integration, testing, security, performance, build-release, upgrades, troubleshooting |
| `react-native` | React Native (Expo or bare) | 1 | same as above |
| `ios-native` | Swift / SwiftUI / UIKit | 1 | same as above |
| `flutter` | Flutter / Dart | 2 | ADAPTER, architecture, testing, security, build-release |
| `android-native` | Kotlin / Jetpack Compose | 2 (Google Play release: Tier 1 depth) | ADAPTER, architecture, testing, security, build-release |

**Tier 1** means full topic coverage. **Tier 2** means correct and essential coverage.

## Which adapters to load

| Detected | Load |
|---|---|
| `capacitor` | `capacitor/` + `ios-native/build-release.md` and `security.md` for the iOS host + `android-native/build-release.md` and `security.md` for the Android host |
| `react-native` | `react-native/` + the same host files as Capacitor |
| `flutter` | `flutter/` + the same host files as Capacitor |
| `ios-native` | `ios-native/` |
| `android-native` | `android-native/` |

Start with `ADAPTER.md` and open topic files only when the task needs them.

## Facts expire
Every version number and store policy in these files carries a source URL and a verification date. Before a real release, or before a decision that depends on a version fact, re-check the source and record the new date in the project's documentation. Items listed under **Unverified** must not be stated as fact.

## Adding a platform
1. Create `platforms/<id>/` with at least the Tier 2 file set.
2. Add a detection rule to `scripts/detect-platform.sh` and a fixture under `tests/fixtures/`.
3. Add the id to the tier lists in `scripts/validate.sh`.
