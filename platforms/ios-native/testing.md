# Native iOS: testing

Verified: 2026-12-09 against the sources listed in each section.

Test layers, tools and the commands that produce evidence. Results are reported with PASSED / FAILED / PARTIAL / NOT RUN (`${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`). Write results to `docs/quality/test-reports/` or the task's completion evidence.

## 1. Inspect the existing setup

- Test targets: `xcodebuild -list` (targets ending in `Tests` / `UITests`), `testTarget` entries in `Package.swift`.
- Framework in use: `grep -rlE '^import Testing' --include='*.swift' .` (Swift Testing) and `grep -rlE '^import XCTest' --include='*.swift' .` (XCTest).
- Test plans: `find . -name '*.xctestplan'`; `xcodebuild -showTestPlans -scheme <S>`.
- CI config (`.github/workflows`, `ci_scripts/` for Xcode Cloud, `fastlane/Fastfile` `scan` lanes): reuse the same destinations and plans locally.
- Third-party test libraries in `Package.resolved` / `Podfile.lock` (snapshot, mocking). Adding one is a dependency change (approval).

## 2. Test layers

| Layer | Tool | Runs on | Scope |
|---|---|---|---|
| Unit | Swift Testing (`@Test`, `#expect`, `#require`) or XCTest | Simulator, or macOS for pure packages (`swift test`) | View models, services with test doubles, parsing, business rules |
| Integration | Same, with real persistence (in-memory store) or a local stub server | Simulator | Persistence migrations, networking with `URLProtocol` stubs |
| UI | XCUITest (`XCUIApplication`) | Simulator and device | Critical user flows, deep links, permission prompts |
| Accessibility | `XCUIApplication.performAccessibilityAudit()`, Accessibility Inspector, manual VoiceOver | Simulator (audit), device (VoiceOver) | Labels, contrast, Dynamic Type, hit regions |
| Snapshot (third-party) | e.g. `swift-snapshot-testing` (Point-Free, third-party, not Apple) | Simulator with fixed device and OS | Visual regressions. Only if already in the project or approved |
| Performance | XCTest `measure(metrics:)`, Instruments | Device preferred | See [performance.md](performance.md) |

## 3. Swift Testing

Swift Testing ships with the toolchain and integrates with SwiftPM and Xcode (https://developer.apple.com/documentation/testing, verified 2026-12-09).

```swift
import Testing
@testable import Cart

@Suite("Cart totals")
struct CartTotalsTests {
    @Test func emptyCartIsZero() {
        #expect(Cart().total == 0)
    }

    @Test(arguments: [1, 2, 5])
    func totalScalesWithQuantity(qty: Int) throws {
        let item = try #require(Catalog.sample.first)   // stops the test if nil
        #expect(Cart(items: [item], qty: qty).total == item.price * Decimal(qty))
    }

    @Test @MainActor func loadShowsItems() async throws {
        let model = CartModel(api: StubCartAPI(cart: .sample))
        await model.load()
        #expect(model.items.count == Cart.sample.items.count)
    }
}
```

- `#expect` records a failure and continues; `#require` throws and stops the test (https://developer.apple.com/documentation/testing/migratingfromxctest, verified 2026-12-09).
- A single source file can contain both XCTest and Swift Testing tests (import both) (same source). Migrate incrementally; do not rewrite passing XCTest suites without a task.
- Suites are structs; each test gets a fresh instance (use `init` for setup).
- Tests run in parallel by default. Tests that share global state need isolation or the `.serialized` trait.
- UI tests and `XCTMetric` performance tests stay in XCTest (`XCUIApplication` and `measure` are XCTest APIs).

## 4. XCTest

- `XCTestCase` subclasses, methods prefixed `test`, `XCTAssert*`, `async throws` test methods, `XCTestExpectation` / `fulfillment(of:timeout:)` for callbacks.
- Mark UI-touching tests `@MainActor`.
- `setUp`/`tearDown` must reset shared state; avoid order dependence.

## 5. Test doubles and determinism

- Inject protocols (see [architecture.md](architecture.md)); provide stubs/fakes in the test target. Avoid hitting real services.
- Network: a custom `URLProtocol` subclass registered on a test `URLSessionConfiguration`.
- SwiftData: `ModelConfiguration(isStoredInMemoryOnly: true)`. Core Data: an in-memory store (`/dev/null` URL or `NSInMemoryStoreType`).
- Time, UUIDs, locale: inject clocks and generators. Pin locale/region for formatting tests (`-testLanguage`, `-testRegion` flags exist on `xcodebuild`).
- No `sleep`-based waiting. In UI tests use `waitForExistence(timeout:)`.

## 6. UI tests (XCUITest)

```swift
import XCTest

final class CheckoutUITests: XCTestCase {
    @MainActor
    func testCheckoutHappyPath() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing"]          // app switches to stub services
        app.launch()
        app.buttons["cart.checkout"].tap()               // accessibilityIdentifier
        XCTAssertTrue(app.staticTexts["checkout.success"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testAccessibilityAudit() throws {
        let app = XCUIApplication()
        app.launch()
        try app.performAccessibilityAudit()
    }
}
```

- Query by `accessibilityIdentifier`, not by visible text (localisation breaks text queries).
- Launch arguments / environment switch the app to stub data; the switch must be compiled out or inert in Release.
- `performAccessibilityAudit()` checks the current screen; call it on each key screen. It accepts audit types and an issue handler to filter known issues; document every filtered issue (https://developer.apple.com/videos/play/wwdc2023/10035/, verified 2026-12-09 via the research doc).
- System alerts (permissions): `addUIInterruptionMonitor`, or pre-grant with `xcrun simctl privacy booted grant <service> <bundle id>` before the run.
- Keep UI tests few and focused on critical flows; they are slow and flaky by nature. Use `-retry-tests-on-failure` only to measure flakiness, never to hide it.

## 7. Commands

| Purpose | Command | Notes |
|---|---|---|
| Choose a simulator | `xcrun simctl list devices available` | Use a name and OS from this list |
| All tests of a scheme | `xcodebuild test -scheme <S> -destination 'platform=iOS Simulator,name=<Device>,OS=<x.y>' -resultBundlePath build/Test.xcresult` | Writes DerivedData and the result bundle. Delete an old bundle path first or use a new one (xcodebuild refuses an existing path) |
| Specific test plan | add `-testPlan <PlanName>` | Plans from `-showTestPlans` |
| One test / class | `-only-testing:<TestTarget>/<Class>/<method>` (XCTest); for Swift Testing use `<TestTarget>/<SuiteType>/<testFunction()>` | Identifier format can be listed with `-enumerate-tests` |
| Skip a test | `-skip-testing:<TestTarget>/<Class>` | Record why in the report |
| Coverage | add `-enableCodeCoverage YES` | Then `xcrun xccov view --report build/Test.xcresult` (add `--json`, `--only-targets`) |
| Build once, test many | `xcodebuild build-for-testing ...` then `xcodebuild test-without-building ...` | CI speed-up; same destination family |
| Sanitizers | `-enableThreadSanitizer YES` or `-enableAddressSanitizer YES` | Debug runs for concurrency or memory bugs; not together |
| Package tests (macOS-capable) | `swift test` (`--filter <pattern>`) | iOS-only packages: `xcodebuild test -scheme <Package> -destination ...` |
| Parallel control | `-parallel-testing-enabled NO` | When diagnosing order-dependent failures |

All flags above appear in `xcodebuild -help` for Xcode 27.1 (checked 2026-12-09).

## 8. Reading results (`.xcresult`)

`xcresulttool` subcommands checked against Xcode 27.1 (`xcrun xcresulttool help`, 2026-12-09):

| Purpose | Command |
|---|---|
| Pass/fail summary, failures, destinations | `xcrun xcresulttool get test-results summary --path build/Test.xcresult` |
| All tests with status | `xcrun xcresulttool get test-results tests --path build/Test.xcresult` |
| One test's details | `xcrun xcresulttool get test-results test-details --test-id '<id>' --path build/Test.xcresult` |
| Build warnings and errors | `xcrun xcresulttool get build-results --path build/Test.xcresult` |
| Logs | `xcrun xcresulttool get log --path build/Test.xcresult --type action` (`build`, `action` or `console`; default `build`) |
| Attachments (screenshots) | `xcrun xcresulttool export attachments --path build/Test.xcresult --output-path build/attachments --only-failures` (writes files plus `manifest.json`) |
| Compare with a baseline run | `xcrun xcresulttool compare` (see its help) |

`get object`, `export object` and `graph` are deprecated in favour of the `test-results` / `build-results` forms. Output is JSON (`--compact` available). In a report, quote the totals and each failing test's name and message, and give the bundle path.

## 9. Simulator and device matrix

Define the matrix in `docs/quality/TEST-STRATEGY.md`. A reasonable default to propose (not a rule):

| Run | Destination | When |
|---|---|---|
| Unit + UI | Newest simulator runtime installed, one phone size | Every change |
| Unit | Simulator at the deployment-target OS (install runtime with `xcodebuild -downloadPlatform iOS -buildVersion <x.y>` if approved; it downloads several GB) | Before release |
| UI smoke | Small phone and largest phone or iPad if supported | Before release |
| Manual | Physical device: push, Keychain groups, background tasks, camera, biometrics, performance, VoiceOver | Before release; record NOT RUN if no device |

Simulator differences to remember: no real push delivery (use `simctl push`), no camera, different performance and memory limits, biometrics simulated through the Simulator menu.

Other simulator helpers: `xcrun simctl boot <udid>`, `xcrun simctl install booted <App>.app`, `xcrun simctl launch booted <bundle id>`, `xcrun simctl openurl booted <url>`, `xcrun simctl ui booted appearance dark`, `xcrun simctl erase <udid>` (wipes that simulator's data; ask first if it is the user's everyday simulator).

## 10. Definition of done for iOS tests

- New logic has unit tests; bug fixes have a regression test that failed before the fix.
- Critical flows have a UI test or a documented manual check with device and OS.
- Accessibility audit runs on new or changed screens; open issues are listed, not filtered silently.
- The report states command, destination, result bundle path, totals and PASSED/FAILED/PARTIAL/NOT RUN.

## Sources

- https://developer.apple.com/documentation/testing
- https://developer.apple.com/documentation/testing/migratingfromxctest
- https://developer.apple.com/documentation/xctest
- https://developer.apple.com/documentation/xctest/user-interface-tests
- https://developer.apple.com/videos/play/wwdc2023/10035/
- https://github.com/pointfreeco/swift-snapshot-testing (third-party)
- `xcodebuild -help`, `xcrun xcresulttool help`, `xcrun xccov help`, `xcrun simctl help` (Xcode 27.1, run locally 2026-12-09)
