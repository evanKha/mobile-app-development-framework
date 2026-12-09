# Native iOS: architecture

Verified: 2026-12-09 against the sources listed in each section.

How to read, extend and (with approval) restructure a Swift/SwiftUI app. For an existing app, document what the code does first (`docs/architecture/OVERVIEW.md`, `CODEBASE-MAP.md`) and follow its pattern. Restructuring an existing app is safety rule 7 and needs gate GM.

## 1. Inspect first

| Question | Where to look |
|---|---|
| UI stack | `@main struct ...: App` (SwiftUI) vs `UIApplicationDelegate` / `UISceneDelegate` / storyboards (UIKit). `@UIApplicationDelegateAdaptor` = SwiftUI with an AppDelegate for push, URL or SDK setup |
| Deployment target | `IPHONEOS_DEPLOYMENT_TARGET` per target (`xcodebuild -showBuildSettings`), `platforms:` in `Package.swift`. It decides which APIs are allowed (`@Observable` and SwiftData need iOS 17) |
| Language mode | `SWIFT_VERSION` per target, `swift-tools-version` and `swiftLanguageModes` in `Package.swift`, `SWIFT_STRICT_CONCURRENCY` |
| State pattern | `@Observable`, `ObservableObject` + `@Published`, `@State`/`@StateObject`, The Composable Architecture (`import ComposableArchitecture`), Combine pipelines, RxSwift |
| Module boundaries | Local packages (`Packages/*/Package.swift`), framework targets, folder-only grouping |
| Persistence | `import SwiftData`, `NSPersistentContainer` (Core Data), `FileManager`, `UserDefaults`, GRDB/Realm/SQLite |
| Networking | `URLSession` usage, third-party clients (Alamofire), generated clients (OpenAPI generator) |
| Navigation | `NavigationStack`/`NavigationSplitView`, `NavigationView` (deprecated), `UINavigationController`, coordinators |

## 2. App structure (SwiftUI)

```swift
@main
struct ShopApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate // only if push/SDK hooks need it
    @State private var env = AppEnvironment.live()                            // composition root
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(env.session)          // @Observable objects
        }
        .onChange(of: scenePhase) { _, phase in env.handle(phase) }
    }
}
```

- One **composition root** (the `App` struct or a small `AppEnvironment`) creates services and passes them down. Avoid global singletons for anything that needs a test double.
- `ScenePhase` (`.active`, `.inactive`, `.background`) replaces most `applicationDidBecomeActive` hooks. UIKit apps use `UISceneDelegate` (`sceneDidBecomeActive`, `sceneDidEnterBackground`).
- Do not start long work in `init` of views. Use `.task { }` (cancelled automatically when the view disappears).

## 3. State and Observation

| Pattern | Use when | Notes |
|---|---|---|
| `@Observable` class (Observation) | Deployment target iOS 17+ | Views re-render only for properties they read. Own with `@State`, inject with `.environment(_:)`, read with `@Environment(Type.self)`, bind with `@Bindable` |
| `ObservableObject` + `@Published` | Target below iOS 17, or existing code | Own with `@StateObject`, pass with `@ObservedObject` / `@EnvironmentObject`. Any `@Published` change invalidates every observing view |
| `@State` / `@Binding` | View-local value state | Keep small and private |
| TCA, Redux-style stores | Already in the project | Follow the existing library; do not introduce one without an ADR |

Observation is available from iOS 17.0 (https://developer.apple.com/documentation/observation, verified 2026-12-09). Migrating a model from `ObservableObject` to `@Observable` changes ownership wrappers in every view that uses it; do it per feature with tests.

## 4. Feature modules and MVVM

A common modular layout (one option, not a mandate):

```
Packages/
  Core/          # models, utilities, no UI
  Networking/    # API client protocol + URLSession implementation
  Persistence/   # storage protocols + SwiftData/Core Data implementation
  FeatureCart/   # views + view models, depends on Core/Networking protocols only
App target       # composition root wiring live implementations
```

- **View model** (`@Observable @MainActor final class CartModel`): holds screen state, calls services through protocols, exposes intent methods (`func addItem(_:) async`). Views stay declarative.
- **Dependencies point inward**: features depend on protocols in `Core`, never on each other. Shared navigation goes through a router or callbacks owned by the app target.
- Local packages give compile-time boundaries and faster incremental builds. Adding one changes the project structure: in an existing app it needs approval (safety rule 7).
- Expose only what other modules need (`public`); keep the rest `internal`.

## 5. Navigation

- `NavigationStack(path:)` with a typed path (`[Route]` where `Route: Hashable`) and `.navigationDestination(for:)` gives programmatic and deep-link navigation. `NavigationSplitView` for iPad/sidebar layouts. `NavigationView` is deprecated; replace only as part of an approved change.
- Keep the path in an `@Observable` router owned by the scene, so deep links and push notifications can set it.
- Sheets and full-screen covers: drive with optional item state (`.sheet(item:)`) rather than several booleans.
- UIKit: `UINavigationController` with coordinators is common; bridge SwiftUI screens with `UIHostingController`.

## 6. Dependency injection

- Constructor injection for services into view models (`init(api: CartAPI)`).
- SwiftUI environment for cross-cutting objects (`.environment(session)`), or custom `EnvironmentValues` entries.
- Provide a `.live` and a `.preview`/`.test` implementation of each service protocol so previews and tests do not hit the network.
- Third-party DI containers: follow existing use; do not add one without an ADR and dependency approval.

## 7. Swift 6 strict concurrency

Swift 6 language mode enforces data-race safety at compile time; it is opt-in per module (`SWIFT_VERSION = 6`, or `swiftLanguageMode(.v6)` / `swiftLanguageModes` in SwiftPM). Checking can also be raised in Swift 5 mode with `SWIFT_STRICT_CONCURRENCY = complete` (`-strict-concurrency=complete`) (https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/enabledataracesafety, verified 2026-12-09).

Rules for code you write:
- **UI state is `@MainActor`.** Mark view models and UI-facing services `@MainActor`. SwiftUI `View` bodies already run on the main actor.
- **Shared mutable state lives in an `actor`** (caches, token refresh coordination) or is confined to one actor.
- **Values crossing isolation boundaries are `Sendable`**: prefer `struct`/`enum` models with `Sendable` members; `final class` with immutable `let` properties can be `Sendable`.
- **No `DispatchQueue` + shared `var`** in new code; use `async`/`await`, `Task`, `TaskGroup`, `AsyncStream`.
- **Cancellation**: long loops check `Task.isCancelled` / `try Task.checkCancellation()`; `.task` cancels when the view goes away.
- **Escape hatches** (`@unchecked Sendable`, `nonisolated(unsafe)`, `@preconcurrency import`, `MainActor.assumeIsolated`) only with a comment explaining why it is safe, and listed in the task's notes for later removal.
- Migration of an existing module: see [upgrades.md](upgrades.md#3-swift-6-language-mode-migration).

## 8. Persistence

| Option | Use for | Notes |
|---|---|---|
| SwiftData (`@Model`, `ModelContainer`, `ModelContext`, `@Query`) | New apps with target iOS 17+ | iOS 17.0+ (https://developer.apple.com/documentation/swiftdata, verified 2026-12-09). Schema changes need a migration plan (`VersionedSchema`, `SchemaMigrationPlan`) before release |
| Core Data (`NSPersistentContainer`) | Existing apps, or targets below iOS 17 | Keep model versions; lightweight migration only when changes allow |
| Files (`FileManager`, `Codable`) | Documents, caches, exports | Application Support for app data, Caches for re-creatable data. Set file protection (see [security.md](security.md)) |
| `UserDefaults` | Small, non-sensitive preferences | **Unencrypted** plist in the app container. Never tokens, passwords, personal data. Its use is a required-reason API (privacy manifest) |
| Keychain | Tokens, credentials, keys | See [security.md](security.md) |
| SQLite libraries (GRDB, etc.) | Existing use | Dependency changes need approval |

Any change to a persisted schema on a released app is a migration: write the migration and a test that opens a store created by the previous version.

## 9. Networking

```swift
protocol CartAPI: Sendable { func cart() async throws -> Cart }

struct LiveCartAPI: CartAPI {
    let session: URLSession
    let baseURL: URL
    func cart() async throws -> Cart {
        let (data, response) = try await session.data(from: baseURL.appending(path: "cart"))
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw APIError.badStatus((response as? HTTPURLResponse)?.statusCode)
        }
        return try JSONDecoder().decode(Cart.self, from: data)
    }
}
```

- `URLSession` async/await (`data(from:)`, `data(for:)`, `upload`, `download`, `bytes`). Configure timeouts and caching in `URLSessionConfiguration`; reuse sessions.
- Map transport, HTTP status and decoding errors into a typed error the UI can show.
- Auth headers come from a token provider backed by the Keychain; coordinate refresh in an `actor` so parallel requests do not refresh twice.
- HTTPS only (ATS). Exceptions are a security decision ([security.md](security.md)).
- Background transfers: `URLSessionConfiguration.background(withIdentifier:)` plus the app delegate's background-session completion handler.

## 10. Offline behaviour

- Decide per feature: read-only cache, queued writes, or full sync. Record the decision in the feature's technical design.
- Use `NWPathMonitor` (Network framework) to observe connectivity for UI hints; do not use it to block requests (requests can still fail or succeed).
- Queued writes need idempotency keys and conflict rules agreed with the backend (delegate to `mobile:backend-specialist`).

## 11. Deep links

| Kind | Setup | Handling |
|---|---|---|
| Universal Links | Associated Domains entitlement `com.apple.developer.associated-domains` with `applinks:<domain>`; file `https://<domain>/.well-known/apple-app-site-association` (no extension, HTTPS, valid certificate, no redirects). iOS fetches it via an Apple-managed CDN | SwiftUI `.onOpenURL { url in ... }`; UIKit `scene(_:continue:)` with `NSUserActivityTypeBrowsingWeb` |
| Custom URL scheme | `CFBundleURLTypes` in Info.plist | `.onOpenURL`; UIKit `scene(_:openURLContexts:)` |

Source: https://developer.apple.com/documentation/xcode/supporting-associated-domains and https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.associated-domains (verified 2026-12-09).

- Parse URLs into a typed `Route`; reject unknown paths. Treat all URL input as untrusted (no auth bypass, no direct state mutation without validation).
- Custom schemes can be claimed by other apps; never send tokens or OAuth codes through them without PKCE.
- Test: `xcrun simctl openurl booted "https://<domain>/path"` and custom-scheme URLs. The AASA CDN means a changed file may not be visible immediately.

## 12. Background work

- `BGTaskScheduler` (`BGAppRefreshTask`, `BGProcessingTask`): identifiers must be listed in Info.plist `BGTaskSchedulerPermittedIdentifiers` (iOS 13+, https://developer.apple.com/documentation/bundleresources/information-property-list/bgtaskschedulerpermittedidentifiers, verified 2026-12-09) and the matching `UIBackgroundModes` value enabled. Register handlers before the app finishes launching. The system decides when, or whether, tasks run.
- Silent push (`content-available`) and background URL sessions are the other common triggers.
- Every background mode in `UIBackgroundModes` needs a real use; unused modes are a review risk. Test on device; simulator behaviour differs.

## 13. App and scene lifecycle checklist

- Save user work on `.background` / `sceneDidEnterBackground`; the app may be terminated without further callbacks.
- Restore UI state with `@SceneStorage` (non-sensitive only) or UIKit state restoration.
- Handle cold start from a deep link or notification: the router must accept a route before the root view appears.
- Multiple scenes (iPad): avoid per-app singletons holding per-window state.

## Sources

- https://developer.apple.com/documentation/observation
- https://developer.apple.com/documentation/swiftdata
- https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/enabledataracesafety
- https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/migrationstrategy
- https://developer.apple.com/documentation/xcode/supporting-associated-domains
- https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.associated-domains
- https://developer.apple.com/documentation/bundleresources/information-property-list/bgtaskschedulerpermittedidentifiers
- https://developer.apple.com/documentation/swiftui
