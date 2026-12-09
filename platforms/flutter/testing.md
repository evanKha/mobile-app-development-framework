# Flutter: testing

Verified: 2026-12-09 against the sources listed in each section.

## Test types
Source: https://docs.flutter.dev/testing/overview (verified 2026-12-09).

| Type | Tests | Location | Runs on |
|---|---|---|---|
| Unit | One function, method or class; dependencies faked or mocked | `test/` | Host (Dart VM) |
| Widget | One widget: renders and reacts as expected | `test/` | Host, using `flutter_test` |
| Integration | The whole app or a large part | `integration_test/` | Device, emulator, simulator or desktop |

docs.flutter.dev recommends many unit and widget tests plus enough integration tests to cover important use cases.

## Commands
| Purpose | Command | Notes |
|---|---|---|
| All unit and widget tests | `flutter test` | Read-only |
| One file | `flutter test test/<path>_test.dart` | |
| Coverage data | `flutter test --coverage` | Writes a coverage report into the project; do not commit it unless the repo already does |
| Integration tests (all) | `flutter test integration_test` | Needs a target device; pass `-d <deviceId>` when several are connected |
| One integration test | `flutter test integration_test/app_test.dart` | |
| List devices | `flutter devices` | Read-only |
| Static analysis (run with tests) | `flutter analyze` | |

Record each command with exit code and result word (PASSED / FAILED / PARTIAL / NOT RUN) per `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`. No device available → integration tests are NOT RUN, not PASSED.

## Integration test setup
Source: https://docs.flutter.dev/testing/integration-tests (verified 2026-12-09).
- Dependency: `integration_test` with `sdk: flutter` under `dev_dependencies`, next to `flutter_test`. Adding it changes `pubspec.yaml`; it ships with the SDK but still needs approval in an existing project (safety rule 6).
- Each test file calls `IntegrationTestWidgetsFlutterBinding.ensureInitialized();` at the start of `main()`.
- Limitation: `integration_test` cannot interact with native platform UI (permission dialogs, notifications, platform views). docs.flutter.dev points to `patrol`, an open-source third-party framework, for that. Adding it is a dependency decision (approval required).
- Firebase Test Lab and CI variants are described on the same page; follow the project's existing CI before inventing a new pipeline.

## Widget test practice
- Use `testWidgets`, `WidgetTester.pumpWidget`, `pump` / `pumpAndSettle`, and finders (`find.text`, `find.byKey`, `find.byType`). Prefer `Key`s or semantics over text for elements whose copy may change.
- Wrap the widget under test with the same providers/DI and `MaterialApp`/`CupertinoApp` shell the app uses, with fakes injected.
- Accessibility: assert semantics labels for interactive elements. The SDK offers `meetsGuideline` checks in `flutter_test` (for example tap target size, text contrast); confirm the available guideline names in the installed SDK before relying on them.

## Golden (screenshot) tests
- `matchesGoldenFile` in `flutter_test` compares a rendering with a stored image.
- `flutter test --update-goldens` **rewrites** golden images. Run it only when the visual change is intended and approved; list every rewritten file in the completion report.
- Goldens differ across operating systems and font setups. Generate and compare them on the same platform the project's CI uses.

## Fakes and mocks
- docs.flutter.dev links a recipe using Mockito for mocks. `mockito` and alternatives such as `mocktail` are pub.dev packages; use whatever the project already has. Hand-written fakes of abstract repositories need no dependency and match the architecture recommendations.
- Never call real backends from unit or widget tests. Integration tests against a staging backend must be explicit and documented in `docs/quality/TEST-STRATEGY.md`.

## Platform-side tests
- Native code in `android/` and `ios/` (plugins, Pigeon host implementations) is tested with native tools: see `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/testing.md` and `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/testing.md`.

## What good looks like
- Every ViewModel/repository/service has unit tests; key screens have widget tests; core user journeys have at least one integration test.
- Tests run in CI with the same Flutter version as local development.
- Bug fixes start with a failing test that reproduces the bug (`/mobile:bugfix`).

## Sources
- https://docs.flutter.dev/testing/overview
- https://docs.flutter.dev/testing/integration-tests
- https://docs.flutter.dev/app-architecture/recommendations
