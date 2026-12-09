# Flutter: architecture

Verified: 2026-12-09 against the sources listed in each section.

## What to inspect first
1. `pubspec.yaml` dependencies: they reveal state management, DI, routing, networking, persistence and code generation choices.
2. `lib/` top-level folders: layer-first (`data/`, `domain/`, `ui/`) or feature-first (`features/<name>/...`). Record which one, do not convert.
3. Entrypoints: `lib/main*.dart`. Several entrypoints usually mean per-flavor configuration.
4. Native code: `android/app/src/main/kotlin|java/`, `ios/Runner/`. Any `MethodChannel`, `EventChannel` or Pigeon definition files (often `pigeons/*.dart`).
5. Generated code and generator config: `build.yaml`, `*.g.dart`, `*.freezed.dart`. Generated files are outputs; change the source and re-run the generator.

Record findings in `docs/architecture/OVERVIEW.md` and `TECHNICAL-STACK.md` with file references.

## State management: detect, do not impose
State management is a project decision. Identify the existing approach from dependencies and code, follow it, and propose a change only through an ADR at gate G3.

| Signal in `pubspec.yaml` or code | Likely approach (heuristic, confirm in code) |
|---|---|
| `ChangeNotifier`, `ValueNotifier`, `Listenable`, no state package | SDK-only (first-party Flutter SDK types) |
| `provider` | Provider (third-party package) |
| `flutter_riverpod`, `riverpod`, `hooks_riverpod` | Riverpod (third-party) |
| `flutter_bloc`, `bloc` | BLoC / Cubit (third-party) |
| `get` | GetX (third-party) |
| `mobx`, `flutter_mobx` | MobX (third-party) |

Several may coexist in older codebases. Report the mix as found; do not consolidate without approval (safety rule 7).

## Reference architecture (for greenfield or when the project asks)
docs.flutter.dev publishes architecture recommendations (https://docs.flutter.dev/app-architecture/recommendations, verified 2026-12-09). Summary of the items it marks "strongly recommend":
- Separate a UI layer (Views and ViewModels, MVVM) from a data layer (Repositories and Services). A domain layer is conditional: only for complex or repeated logic.
- No business logic in widgets. Unidirectional data flow. Immutable data models.
- Repository pattern with abstract repository classes; dependency injection.
- Test components separately and together; use fakes.

Items it marks "recommend" (not mandatory): `Command` objects for user events, `freezed` or `built_value` for immutable models, `go_router` for navigation, consistent naming (`HomeViewModel`, `UserRepository`). The page suggests `provider` for DI; `provider`, `freezed` and `built_value` are pub.dev packages, so adding any of them needs approval (safety rule 6).

Use this as the default proposal for new apps at gate G3, not as a rule to retrofit existing apps.

## Platform interop
- Platform channels (`MethodChannel`, `EventChannel`, `BasicMessageChannel`) pass messages between Dart and the host. `MethodChannel` is not type-safe: method names and argument types are strings and maps checked at runtime.
- **Pigeon** generates type-safe Dart and host-side code (Kotlin/Java, Swift/Objective-C) from a Dart definition file and is the approach docs.flutter.dev recommends (https://docs.flutter.dev/platform-integration/platform-channels, verified 2026-12-09).
- For new interop: define the API in Pigeon, commit the definition and the generated output, and record the regeneration command in the repo docs.
- Existing hand-written channels: keep them; when touching one, validate every argument on the native side (types, nulls, ranges) because the channel is a trust boundary for data coming from Dart and from deep links.
- Native code written for a plugin or channel follows the ios-native and android-native adapters (`${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/native-integration.md` for Swift; the android-native adapter for Kotlin).
- Platform method calls arrive on the platform's main thread; long work there blocks the UI. Move it off the main thread on the native side.

## Flavors and environments
Source: https://docs.flutter.dev/deployment/flavors (verified 2026-12-09; the page covers Android; iOS setup is linked from it).
- Run and build with `flutter run --flavor <name>`, `flutter build apk|appbundle --flavor <name>`.
- Android: flavors map to Gradle `productFlavors` with a `flavorDimensions` entry in `android/app/build.gradle.kts`; a typical setup uses `applicationIdSuffix` per flavor.
- iOS: flavors map to Xcode schemes and build configurations (see the Flutter iOS flavors guide linked from the page).
- Dart: `appFlavor` (from `package:flutter/services.dart`) is a `String?` equal to the `--flavor` value, or `null` when none was given.
- `pubspec.yaml` supports per-flavor assets (`assets` with a `flavors` subfield) and `default-flavor`.
- Changing application IDs or bundle identifiers of an existing flavor is safety rule 3: approval required.
- Environment values per flavor (API base URLs) are configuration, not secrets. Secrets never go into flavors, `--dart-define` or assets.

## Review checklist
- [ ] Layers or features have one-directional dependencies (UI → data, never data → UI).
- [ ] Widgets do not call HTTP clients, databases or platform channels directly.
- [ ] Platform interop is behind a Dart interface that tests can fake.
- [ ] Generated files are not hand-edited; generator config is committed.
- [ ] Flavor configuration is consistent across Android, iOS and Dart.
- [ ] Architectural changes have an ADR in `docs/decisions/` and passed gate G3.

## Sources
- https://docs.flutter.dev/app-architecture/recommendations
- https://docs.flutter.dev/platform-integration/platform-channels
- https://docs.flutter.dev/deployment/flavors
- https://docs.flutter.dev/tools/pubspec
