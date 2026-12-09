# Performance measurement method

Tool names and exact commands for each platform are in `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/performance.md` (Tier 1) or the Tier 2 `ADAPTER.md`. This file defines **what** to measure and **how to keep runs comparable**. It names no numeric targets: budgets come from the project.

## Conditions to hold constant
Record each, and repeat exactly for a comparison run:
- Commit, build type (release / profiling / debug), version and build number.
- Device model, OS version, free storage, battery level and charging state, low-power mode off.
- Network: Wi-Fi or cellular, any throttling profile, backend environment (non-production).
- App state: fresh install, or upgraded with a named data set; signed in or out; caches cleared or warm.
- Number of runs (at least 5 for timing metrics, unless the user agrees otherwise). Report median and min–max.
- Background apps closed; device rebooted for cold-start series if the tool requires it.

Simulator and emulator numbers are recorded as "simulator" and are not compared against budgets.

## Areas
| Area | Metrics | Typical evidence |
|---|---|---|
| Startup | Cold start and warm start time to first meaningful screen (define the end marker in the report); for hybrid and JS apps, also time until the web view or JS bundle is ready | Profiler trace, OS launch metrics, timestamps logged by a profiling build |
| Rendering / jank | Dropped or slow frames during named scenarios (scroll a long list, open a screen, run an animation); main-thread / JS-thread blocking | Frame timeline traces; hitch or jank reports |
| Memory | Peak and steady-state memory for named scenarios, growth after repeating a flow N times (leak signal), out-of-memory terminations | Allocation and leak profilers, memory graph, OS reports |
| Network | Requests per scenario, payload sizes (compressed), duplicate requests, time to first byte and total time on a named network profile, caching hits | Network profiler, proxy logs on a non-production environment |
| Battery / energy | Energy impact of named scenarios (idle in background, location tracking, sync); wake-ups, background work frequency | Energy profilers, OS battery usage views, store vitals (Reported) |
| App size | Download and install size per device variant; contribution by asset, native library, JS bundle, framework | Store console size reports (Reported), bundle/archive analysis tools |

## Tool families by platform
Names only, to orient the search in the adapter. Exact commands, templates and versions come from the adapter's performance file; if the adapter and this table disagree, the adapter wins.
| Platform | Tool families |
|---|---|
| iOS (native, and iOS shells of Capacitor / React Native / Flutter apps) | Xcode Instruments (time, allocations, leaks, energy templates), Xcode Organizer metrics, MetricKit |
| Android (native, and Android shells) | Android Studio profilers, Perfetto system traces, Jetpack Macrobenchmark, Android vitals in Play Console (Reported) |
| Capacitor web layer | Browser developer tools attached to the app's WebView (Safari Web Inspector, Chrome DevTools remote debugging) |
| React Native | React Native DevTools and the JS profiler, plus the native tools above |
| Flutter | Flutter DevTools (performance and memory views) in profile mode |

## Scenario definition
Each scenario has: name, start state, steps, end marker, repetitions. Example: "Feed scroll — signed in with data set A, open Feed, fling 10 times, stop at last item loaded; 5 runs".

## Reporting rules
- A value without conditions is not reported.
- Before/after deltas smaller than the run-to-run spread are reported as "no measurable change".
- Store-console data is labelled "Reported by <console>, <date range>" and not mixed with lab measurements in one figure.
- Proposed budgets are labelled "proposed" until the user approves them.
