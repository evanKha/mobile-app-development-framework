# Native iOS: performance

Verified: 2026-12-09 against the sources listed in each section.

Measure, then change. Never state a performance number that was not measured in this session or read from a dated report (`${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`). Use the project's own targets from the PRD/NFRs; if none exist, record measurements without pass/fail and propose targets for approval.

## 1. What to measure, with which tool

| Concern | Tool | Notes |
|---|---|---|
| CPU hot paths, main-thread work | Instruments **Time Profiler** template | Profile a Release-like build on a device |
| Hangs (main thread blocked) | **Hangs** instrument; Xcode Organizer Hangs; MetricKit diagnostics | Main-thread I/O, synchronous network, lock contention, heavy layout |
| Scrolling / animation hitches | **Animation Hitches** template (Hitches instrument) | Expensive `body`, image decoding on main thread, offscreen rendering |
| Memory growth | **Allocations** template, Xcode memory graph debugger | Mark generations around a repeated action; growth that never returns is a leak or cache without limits |
| Retain cycles | **Leaks** template, memory graph | Closures capturing `self` strongly in long-lived objects, delegate references not `weak` |
| Launch time | **App Launch** template; Organizer Launch Time; `XCTApplicationLaunchMetric` | Measure cold launch on device |
| SwiftUI updates | **SwiftUI** template / instrument | View body evaluations and update causes |
| Swift concurrency | **Swift Concurrency** template | Actor contention, task explosion |
| Energy | **Power Profiler** template; Organizer Energy; MetricKit | Location, timers, polling, background activity |
| Network | **Network** template | Request count, payload size, redundant calls |
| Disk writes | **File Activity** template; Organizer Disk Writes | Excessive writes wear storage and drain battery |

Template and instrument names above are from `xcrun xctrace list templates` / `list instruments` on Xcode 27.1 (2026-12-09).

## 2. Command-line profiling

| Purpose | Command | Notes |
|---|---|---|
| List templates | `xcrun xctrace list templates` | Read-only |
| List devices | `xcrun xctrace list devices` | Read-only |
| Record a launch | `xcrun xctrace record --template 'App Launch' --device '<name or UDID>' --output build/launch.trace --launch -- <path to .app or bundle id>` | Writes a `.trace` file. Open in Instruments for analysis |
| Record attached | `xcrun xctrace record --template 'Time Profiler' --device '<UDID>' --attach '<process name>' --time-limit 30s --output build/tp.trace` | Same |
| Export data | `xcrun xctrace export build/tp.trace --toc` | Lists tables; then `--xpath` to export one. Check `xcrun xctrace help export` |

Profile **Release configuration on a physical device** for numbers you report. Simulator runs use the Mac's CPU and memory and are only useful for relative comparisons and correctness. If no device is available, report device measurements as NOT RUN.

## 3. Launch time

- Keep work before the first frame minimal: no synchronous network, no large database migration, no heavy SDK initialisation on the main thread at launch. Defer with `Task` after the first screen appears, or initialise SDKs lazily.
- Avoid large static initialisers and many dynamic frameworks (each dynamic framework adds load work; static linking or merged libraries help, measure first).
- Show content from cache immediately; refresh in the background.
- Regression test: `XCTApplicationLaunchMetric` in an XCTest UI test target:

```swift
func testLaunchPerformance() throws {
    measure(metrics: [XCTApplicationLaunchMetric()]) {
        XCUIApplication().launch()
    }
}
```

Set a baseline in Xcode only after agreeing the target; record device and OS with the result.

## 4. SwiftUI view invalidation

- With `@Observable` (iOS 17+), a view re-evaluates only when a property it **read** changes. With `ObservableObject`, any `@Published` change re-evaluates every observing view. Large shared `ObservableObject` models are a common cause of excess updates; split them or move to Observation (approved migration).
- Keep `body` cheap and side-effect free: no formatting of large collections, no sorting/filtering of big arrays, no `DateFormatter` creation inside `body`. Precompute in the model.
- Give `ForEach` stable, unique identity (`Identifiable` with a persistent `id`); never use array indices for mutable collections, never `UUID()` generated in `body`.
- Use `LazyVStack` / `List` for long content; avoid `AnyView` in hot paths (it hides structural identity).
- Break big views into smaller subviews that take only the data they need.
- Images: decode and downsample off the main thread to display size; cache.
- Diagnose with the SwiftUI instrument or, in debug, `Self._printChanges()` inside `body` (a debugging aid with an underscore prefix: remove before commit).

## 5. UIKit specifics

- Table/collection views: diffable data sources, cell reuse, prefetching (`UICollectionViewDataSourcePrefetching`), image downsampling.
- Avoid `layoutIfNeeded` loops and expensive `draw(_:)`; check offscreen rendering (shadows without `shadowPath`, masks).

## 6. Memory

- `[weak self]` in escaping closures stored by long-lived objects (timers, notification observers, Combine sinks). Structured concurrency (`.task`) cancels automatically; unstructured `Task {}` in an object needs cancellation on teardown.
- Bound caches (`NSCache`, size limits on `URLCache`).
- Respond to memory warnings (`UIApplication.didReceiveMemoryWarningNotification`) by purging caches.
- Extensions (widgets, notification service) have much lower memory limits than the app; test them on device.

## 7. Field data: MetricKit and Xcode Organizer

**MetricKit** delivers on-device metrics and diagnostics: metric reports cover the previous 24 hours and arrive at most once per day; diagnostic reports (crashes, hangs and others) arrive immediately on iOS 15 and later. In iOS 27 and later, `MetricManager` delivers `MetricReport` and `DiagnosticReport` values through asynchronous sequences; earlier OS versions use the `MXMetricManager` API with a subscriber (https://developer.apple.com/documentation/metrickit, verified 2026-12-09). Choose the API by deployment target and guard with `if #available`.

- Upload payloads to your own backend or crash/analytics service. Payloads can contain app-specific data: cover them in App Privacy details and the privacy manifest if they leave the device.
- **Xcode Organizer** (Window → Organizer → Metrics / Reports) shows aggregated metrics from users who share analytics: launch time, hangs, memory, energy, disk writes, battery, scrolling, plus crash and energy reports. Use it before and after a release to spot regressions. Reading Organizer data needs the developer account; the agent cannot open it, so ask the user for exported numbers or screenshots and label them **Reported** with date.

## 8. Energy

- Location: lowest accuracy that works, stop updates when not needed, significant-change or visits monitoring for background use.
- No polling timers; use push, background tasks or `URLSession` background transfers.
- Batch network requests; respect Low Power Mode (`ProcessInfo.processInfo.isLowPowerModeEnabled`) for optional work.
- Background modes only for real needs ([architecture.md](architecture.md#12-background-work)).

## 9. App size

App size report: archive, export with app thinning set to all compatible device variants, and read `App Thinning Size Report.txt` in the export folder (compressed and uncompressed size per variant). From the command line, export with an export options plist that contains the `thinning` key set to `<thin-for-all-variants>` (angle brackets escaped in XML) (https://developer.apple.com/documentation/xcode/reducing-your-app-s-size, verified 2026-12-09). The export step is gated like any export: writing `ExportOptions.plist` asks for approval (safety rule 2), and a plist with `destination` = `upload` would upload (gate G7). For size analysis use `method` = `release-testing` or `debugging` and `destination` = `export`.

Reduce size by: asset catalogs (enables thinning), removing unused assets and localisations, on-demand resources or Background Assets for large content, checking binary size contributions of dependencies (a dependency removal is still a dependency change needing approval). `-enableCodesizeProfile YES` (xcodebuild, Xcode 27.1) generates code-size profiling records for deeper analysis.

## 10. Reporting

A performance report states: build configuration, device model and OS, tool and template, scenario steps, measured values with units, comparison with baseline or target, and the trace file path. Keep `.trace` files out of git unless the project stores them deliberately (they are large).

## Sources

- https://developer.apple.com/documentation/metrickit
- https://developer.apple.com/documentation/xcode/reducing-your-app-s-size
- https://developer.apple.com/documentation/xcode/improving-your-app-s-performance
- https://developer.apple.com/documentation/xctest/xctapplicationlaunchmetric
- https://developer.apple.com/documentation/observation
- `xcrun xctrace list templates`, `xcrun xctrace list instruments`, `xcrun xctrace help record`, `xcodebuild -help` (Xcode 27.1, run locally 2026-12-09)
