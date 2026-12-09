# Native Android: testing

Verified: 2026-12-09 against the sources listed in each section.

## Test locations and types
Source: https://developer.android.com/training/testing/fundamentals (verified 2026-12-09).

| Kind | Source set | Runs on | Typical content |
|---|---|---|---|
| Local (host-side) tests | `src/test/` | JVM on the development machine or CI | ViewModels, repositories, use cases, mappers; Robolectric tests |
| Instrumented tests | `src/androidTest/` | Emulator or physical device | UI tests (Compose, Espresso), database integration, framework behaviour |

Scope (small/unit, medium/integration, big/end-to-end) is separate from where a test runs: Robolectric gives big local tests; a Room DAO test on a device is a small instrumented test.

## Commands
| Purpose | Command | Notes |
|---|---|---|
| All local tests, all variants | `./gradlew test` | Read-only |
| Local tests for one variant/module | `./gradlew :app:testDebugUnitTest` | Variant task names come from `./gradlew tasks` |
| Instrumented tests | `./gradlew connectedAndroidTest` | Needs exactly the intended device/emulator connected (`adb devices`). NOT RUN if none |
| Lint | `./gradlew lint` | Includes checks such as missing `PendingIntent` mutability flags |
| Test reports | HTML/XML reports under each module's `build/reports/` and `build/test-results/` | Attach paths or summaries as evidence; read the actual folder names from the build output |

Record each command with exit code and result word per `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.

## Unit tests (local)
- JUnit 4 is what the official samples use; follow what the project uses.
- Test ViewModels through their public state (`uiState` `StateFlow`): assert on `value` where possible (https://developer.android.com/topic/architecture/recommendations).
- Use `kotlinx-coroutines-test` (test dispatchers) for coroutine code if the project already depends on it; replacing `Dispatchers.Main` is required for ViewModel tests that use `viewModelScope`.
- **Prefer fakes to mocks** (strongly recommended on developer.android.com). Name fakes `Fake<Interface>`.

## Compose UI tests
Source: https://developer.android.com/develop/ui/compose/testing (verified 2026-12-09).
- Dependencies: `androidTestImplementation("androidx.compose.ui:ui-test-junit4")` and, for `createComposeRule()`, `debugImplementation("androidx.compose.ui:ui-test-manifest")`. Adding them is a dependency change (approval in existing projects).
- Rules: `createComposeRule()` to set content directly; `createAndroidComposeRule<YourActivity>()` when the test needs an activity.
- Pattern: `composeTestRule.setContent { ... }`, find with `onNodeWithText` / `onNodeWithTag` / `onNodeWithContentDescription`, act with `performClick()` etc., assert with `assertIsDisplayed()` and similar.
- Tests rely on semantics: add `contentDescription` for meaningful images and icons and `Modifier.testTag` only where no user-visible label exists.

## View-based UI tests
- Espresso (`onView(withId(...)).perform(...)` / `.check(matches(...))`) for Views; UI Automator for cross-app or system UI interaction.
- Do not rely on `Thread.sleep`; use idling resources or Compose synchronization.

## Robolectric
Source: https://developer.android.com/training/testing/local-tests/robolectric (verified 2026-12-09).
- developer.android.com describes Robolectric as an open-source framework maintained by Google that runs tests in a simulated Android environment on the JVM (API 21+).
- Configure with `testOptions { unitTests { isIncludeAndroidResources = true } }` and a `testImplementation` dependency on `org.robolectric:robolectric` (version per the project; adding it needs approval).
- UI tests (Espresso or Compose) placed in `src/test/` run on Robolectric.
- Guidance from the page: for unit tests, use Robolectric as a last resort (legacy code, framework-dependent APIs); prefer a testable architecture. It suits isolated UI behaviour tests. Device tests are still needed for system UI (edge-to-edge, picture-in-picture) and unsupported features such as `WebView`. Screenshot testing with Robolectric needs a third-party library.

## Accessibility testing
Source: https://developer.android.com/guide/topics/ui/accessibility/testing (plugin research doc, verified 2026-12-09).
- Manual: TalkBack, Switch Access, Voice Access.
- Analysis: Accessibility Scanner, Compose UI Check, Play pre-launch report.
- Automated: Compose testing APIs (semantics assertions).

## Release-build verification
- R8 can remove or rename code that tests never exercise in debug. Before a release, install and smoke-test the minified release build (or a release-like variant signed with a test key) on a device.
- Performance: Macrobenchmark for startup and rendering if the project has a benchmark module.

## What good looks like
- Local tests cover ViewModels and the data layer; at least one UI navigation test per core flow runs in CI.
- Database migrations have tests.
- Bug fixes start with a failing test (`/mobile:bugfix`).
- Failing or flaky tests are reported as FAILED, never skipped silently.

## Sources
- https://developer.android.com/training/testing/fundamentals
- https://developer.android.com/develop/ui/compose/testing
- https://developer.android.com/training/testing/local-tests/robolectric
- https://developer.android.com/topic/architecture/recommendations
- https://developer.android.com/guide/topics/ui/accessibility/testing
