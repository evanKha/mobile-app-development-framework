# Test fixtures

Synthetic projects used by `tests/` to exercise detection, initialisation and update. They contain no real code, credentials or private data. They are **not** buildable apps: building them would need the real SDKs, which the tests do not require.

| Fixture | Platform | Pre-existing files that must be preserved |
|---|---|---|
| `empty-greenfield` | none | `README.md` |
| `capacitor-app` | Capacitor 9 + React | `CLAUDE.md` |
| `react-native-app` | React Native 0.88 | `AGENTS.md` (must keep loading via import) |
| `flutter-app` | Flutter | — |
| `ios-native-app` | Swift / SwiftUI | `docs/existing-notes.md` |
| `android-native-app` | Kotlin / Compose | `tracking/BACKLOG.md` |
| `cordova-app` | Cordova (no adapter; reported as `unsupported`) | — |
| `maui-app` | .NET MAUI (no adapter; reported as `unsupported`) | — |
| `kmp-app` | Kotlin Multiplatform (native hosts detected, shared module reported as `unsupported`) | — |
| `monorepo-app` | npm workspaces with a Capacitor app under `apps/mobile` | — |
