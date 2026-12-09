# Monitoring data sources, thresholds and incident severity

Facts below were read on 2026-12-09. Store consoles change: when a number or metric name matters for a decision, re-read the source page and record the date in the monitoring report.

## 1. Rule for every number
| Field | Required |
|---|---|
| Value and unit | as shown by the source, not recomputed unless the formula is stated |
| Source | console page or tool, first-party or third-party |
| Filters | app version, build, platform, country/device filters |
| Date range | absolute dates |
| Denominator | users, sessions, installs or daily active users, if the source shows it |
| Label | `Reported` (from a console/tool), `Verified` only for numbers the skill computed from raw data it has, with the method |

Different tools count differently. Android vitals counts issues per daily active user, while Crashlytics counts per session (Google's example: one crash in three sessions on one day is a 100% vitals crash rate and a 33% Crashlytics rate). Never compare rates from different tools as if they were the same metric. Source: https://developer.android.com/topic/performance/vitals (verified 2026-12-09).

## 2. First-party sources

### Google Play — Android vitals (Play Console)
Source: https://developer.android.com/topic/performance/vitals (verified 2026-12-09).
- Data comes from devices whose users allowed it, only certified devices and apps installed from Google Play. Available in the Play Console Android vitals dashboard and through the Google Play Developer Reporting API.
- **Core vitals:** user-perceived crash rate, user-perceived ANR rate, excessive partial wake locks, memory usage (Anonymous RSS + Swap), bitmap memory usage; excessive battery usage for watch face apps.
- **Bad behaviour thresholds** (exceeding them may reduce visibility on Google Play and Play may show a warning on the store listing):

| Metric | Overall | Per phone model | Per watch model |
|---|---|---|---|
| User-perceived crash rate | 1.09% | 8% | 4% |
| User-perceived ANR rate | 0.47% | 8% | 5% |
| Excessive battery usage | 1% | — | 1% |
| Excessive partial wake locks | 5% | — | — |

- Memory usage thresholds differ by device RAM tier, app state and apps vs games; read the table on the source page when needed. The page states that apps exceeding the memory, bitmap memory or code optimization thresholds may see store visibility impact starting February 2027.
- Play assesses quality on the last 28 days of data, checked daily. "Emerging issues" flags crash/ANR problems affecting devices for over 7 days.
- Other vitals named on the page: excessive wakeups, stuck partial wake locks, excessive background Wi-Fi scans, excessive background network usage, app startup time, slow rendering, slow sessions, low memory killers, permission denials.
- These are Play's visibility thresholds, not the project's release thresholds. A rollback plan may use stricter values; the skill compares against the rollback plan first and cites the store thresholds as context.

### Apple — Xcode Organizer and App Store Connect
Sources: https://developer.apple.com/documentation/xcode/diagnosing-issues-using-crash-reports-and-device-logs and https://developer.apple.com/documentation/xcode/analyzing-the-performance-of-your-shipping-app (read via the `tutorials/data/documentation/...json` form, verified 2026-12-09).
- TestFlight and the App Store collect crash reports per submitted version; view them in the **Crashes organizer** in Xcode. App Store users are included only if they share diagnostic and usage information; TestFlight testers share crash reports automatically.
- The Crashes organizer does not include watchdog events, invalid code-signature crashes, thermal events or jetsam events; those come from device reports.
- Crash reports are symbolicated when symbol information was included at submission and the Xcode archive was kept.
- Organizer metrics named on the performance page include **Hang Rate**, **Launch Time**, **Memory**, disk writes, battery usage, and storage (**Documents & Data**, **App Size**). Use the labels exactly as shown in the user's Organizer.
- MetricKit (on-device diagnostics the app may collect itself): see `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/performance.md`.
- Apple publishes no bad-behaviour thresholds comparable to Android vitals in the pages read. Do not invent any.

### Ratings and reviews
- App Store Connect and Play Console show ratings and reviews. Ask the user for an export or pasted text with date range, version and country filters.
- Report counts, average for the period if the source shows it, and recurring themes with the number of reviews per theme. Quote short excerpts only, without reviewer names.
- Unverified: exact export formats and rating-reset behaviour in either console. Check the console help before relying on them.

## 3. Detecting integrated tools (third-party)
Search dependencies, not source file names. Candidates (not exhaustive):
```sh
grep -inE 'crashlytics|sentry|bugsnag|datadog|instabug|embrace|newrelic|appdynamics|raygun|rollbar' \
  package.json ios/Podfile.lock ios/App/Podfile.lock pubspec.yaml \
  $(git ls-files '*.gradle' '*.gradle.kts' 'gradle/libs.versions.toml' '*Package.resolved' 'Package.swift' 2>/dev/null) 2>/dev/null
```
- Record each match with `file:line`, the resolved version from the lockfile, and label it **third-party** (the vendor receives app data; check that it appears in the App Privacy and Data safety declarations — if not, flag it for `/mobile:security`).
- Look for an existing upload step for symbols in CI files and build phases (for example a "Run Script" phase or a Gradle plugin). Report presence only; do not add one.
- The skill uses a vendor CLI only if the project already configures it, the command only reads, and credentials already exist outside the repo. Otherwise ask the user for an export.

## 4. Symbolication prerequisites (point to adapters; do not duplicate)
| Platform | Needed per build | Where documented |
|---|---|---|
| iOS native and iOS hosts | dSYMs from the archive (`DEBUG_INFORMATION_FORMAT = dwarf-with-dsym`), archive retained | `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md` §6 |
| Android native and Android hosts | R8 `mapping.txt` of the released build | `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md` §4 |
| React Native (Hermes) | JS source map from the exact commit (iOS off by default), plus dSYMs and R8 mapping | `${CLAUDE_PLUGIN_ROOT}/platforms/react-native/build-release.md` §6 |
| Flutter | `--split-debug-info` symbol files per platform and build; `flutter symbolize` | `${CLAUDE_PLUGIN_ROOT}/platforms/flutter/build-release.md` |
| Capacitor | Native: as iOS/Android above. Web layer: source maps only if the team keeps them privately (not shipped in `webDir`) | `${CLAUDE_PLUGIN_ROOT}/platforms/capacitor/build-release.md`, `${CLAUDE_PLUGIN_ROOT}/platforms/capacitor/security.md` |
Missing artefact for a released build → record it in the report and as a follow-up task; the crash cannot be attributed to code until symbolicated.

## 5. Incident severity
Incidents reuse the bug severity scale (`${CLAUDE_PLUGIN_ROOT}/skills/bugfix/reference/severity-and-root-cause.md`), applied to production impact:
| Severity | Production signal (examples) | Default recommendation |
|---|---|---|
| S1 | Rollback-plan halt threshold breached; crash on launch or core path; data loss; security or privacy exposure | Halt via `/mobile:deploy` (G8) and hotfix; open INC and BUG now |
| S2 | Core feature broken for a significant group; hotfix threshold breached; sharp rise in negative reviews on one theme | Hold rollout; hotfix decision with the user |
| S3 | Non-core regression; metric worse than previous version but within thresholds | Continue or hold; fix in next release |
| S4 | Cosmetic issues reported in reviews | Backlog |
The user decides; record the decision and who made it in the incident timeline.

## 6. Incident record rules
- ID `INC-NNN`, never reused; next number from existing files in `docs/operations/incidents/`.
- Timeline in absolute dates and times with time zone.
- Link every related `BUG-NNN`, monitoring report, release version and G8 decision.
- Close only when the fix is released and the metric is back within threshold for the period the user chose, with the monitoring report as evidence. Post-incident actions become BACKLOG tasks.
