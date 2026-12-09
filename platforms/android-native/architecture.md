# Native Android: architecture

Verified: 2026-12-09 against the sources listed in each section.

## What to inspect first
1. `settings.gradle(.kts)`: module list. Single `:app` module, or `:feature:*`, `:core:*`, `:data` modules.
2. `gradle/libs.versions.toml` and module build files: Compose, Navigation, Hilt/Dagger/Koin or manual DI, Room/SQLDelight/other persistence, Retrofit/Ktor/OkHttp, coroutines, serialization.
3. `AndroidManifest.xml`: activity count (single-activity or many), services, receivers, providers, intent filters.
4. Package layout inside modules: layer-first (`ui/`, `data/`, `domain/`) or feature-first.
5. UI toolkit split: Compose screens vs `res/layout/` + Fragments/ViewBinding/DataBinding.

Record findings in `docs/architecture/OVERVIEW.md`, `TECHNICAL-STACK.md` and `CODEBASE-MAP.md` with file references. Do not restructure modules without gate G3 and, for existing apps, safety rule 7.

## Recommended architecture (developer.android.com)
Source: https://developer.android.com/topic/architecture/recommendations (verified 2026-12-09). The page calls these recommendations, not requirements. Items marked **Strongly recommended**:
- A clearly defined **data layer** that exposes data through **repositories** (even with one data source). UI components and ViewModels do not touch data sources (databases, DataStore, SharedPreferences, network, location providers) directly.
- A clearly defined **UI layer**; Compose is the recommended toolkit for new apps.
- **Coroutines and flows** between layers.
- **Unidirectional data flow**: ViewModels expose UI state (observer pattern) and receive actions through method calls. Do not send one-off events from the ViewModel to the UI; turn them into state.
- **AAC ViewModels** at screen level, independent of lifecycle types (no `Activity`, `Context`, `Resources` dependencies). Plain state holder classes for reusable UI components.
- Lifecycle-aware collection: `collectAsStateWithLifecycle` in Compose; lifecycle effects instead of overriding `Activity` callbacks for UI work.
- **Single-activity** apps, with Navigation 3 for multi-screen navigation and deep links.
- **Dependency injection**, mainly constructor injection.
- Testing: unit tests for ViewModels and the data layer, UI navigation tests, Macrobenchmark; prefer fakes to mocks.
- Performance: R8 in full mode; Baseline Profiles and Startup Profiles.

**Recommended** (not strongly): domain layer with use cases in big apps; Hilt for DI in non-trivial apps (manual DI is fine for simple apps); `ViewModel` rather than `AndroidViewModel`; a single `uiState` `StateFlow` per ViewModel; one model per layer in complex apps.

Apply these as the default proposal for greenfield apps at gate G3. For existing apps, record deviations as technical debt; do not refactor them as a side effect of a feature.

## UI toolkit
- **Compose**: state hoisting, stateless composables taking state and lambdas, `Modifier` as the first optional parameter, previews for key states. Use semantics (`contentDescription`, `Modifier.semantics`, `testTag` where needed) for accessibility and tests.
- **Views**: Fragments/Activities with ViewBinding; keep logic in ViewModels. A separate Views recommendations page exists (https://developer.android.com/topic/architecture/views/recommendations-views).
- **Interop**: `ComposeView` inside Views, `AndroidView` inside Compose. Migrate screen by screen only with an approved plan.

## Persistence
- Room is recommended over raw SQLite. Current Room is **3.0.3** in `androidx.room3`, and **KSP is required** (https://developer.android.com/training/data-storage/room, verified 2026-12-09).
- Existing Room 2.x (`androidx.room`) projects: moving to Room 3 is a migration (gate GM) because packages and annotation processing change; plan schema export and migration tests first.
- Every schema change needs a migration and a migration test; never ship destructive migration fallback for user data without approval.
- Key-value settings: DataStore or SharedPreferences for non-sensitive values only. Secrets follow security.md.

## Background work and threading
- No disk or network I/O on the main thread. Use coroutines with appropriate dispatchers, or WorkManager for deferrable, guaranteed work.
- Apps targeting Android 12+ cannot start foreground services from the background except in listed cases (https://developer.android.com/about/versions/12/behavior-changes-12); prefer WorkManager expedited work.

## Modularisation
- Multi-module projects: dependencies point from feature modules to core modules, never between unrelated features. Check with `./gradlew :<module>:dependencies` when unsure.
- Convention plugins (`build-logic/`) centralise Gradle config if present; change them there, not per module.

## Review checklist
- [ ] ViewModels hold no `Context`/`Activity` references and expose state, not events.
- [ ] Composables/Fragments do not call repositories or data sources directly.
- [ ] Repositories are the only entry to data sources; fakes exist for tests.
- [ ] No main-thread I/O (StrictMode in debug builds helps detect it).
- [ ] Database schema changes ship with migrations and tests.
- [ ] Architecture changes have an ADR in `docs/decisions/` and passed gate G3.

## Sources
- https://developer.android.com/topic/architecture/recommendations
- https://developer.android.com/topic/architecture/views/recommendations-views
- https://developer.android.com/training/data-storage/room
- https://developer.android.com/develop/ui/compose/documentation
- https://developer.android.com/about/versions/12/behavior-changes-12
