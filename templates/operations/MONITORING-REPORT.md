# Monitoring report — <version> — <app name>

_Date: YYYY-MM-DD HH:MM <time zone> · Scope: release | crashes | vitals | reviews · Previous report: <path or "none">_

**Verdict:** <Within thresholds | Breached: <metrics> | No thresholds defined | Insufficient data>
**Recommendation:** <continue (next step needs G8 in /mobile:deploy) | hold | halt via /mobile:deploy (G8) | hotfix via /mobile:bugfix → /mobile:release | server-side mitigation> — <one-line evidence>

## 1. Release under observation
| Store | Version | Build / versionCode | Track | Stage | Rollout % | Live since |
|---|---|---|---|---|---|---|
| App Store | | | | | | |
| Google Play | | | | | | |

## 2. Thresholds
<!-- Copy from docs/release/ROLLBACK-PLAN.md for this version. If none exist, write "No thresholds defined" and list proposals marked "proposed — awaiting approval". Never invent values. -->
| Metric | Halt threshold | Hotfix threshold | Source |
|---|---|---|---|

## 3. Data sources
<!-- First-party: Play Console Android vitals, Xcode Organizer, App Store Connect. Third-party: SDKs found in dependencies (file:line). -->
| Source | First/third-party | Evidence of integration | Retrieved how (export, screenshot, read-only CLI) | Retrieved on | Symbolicated? |
|---|---|---|---|---|---|

## 4. Metrics
<!-- Label every value Reported (from console/tool) or Verified (computed here, with method). State denominators and sample size. Do not compare rates across tools that count differently. -->
| Metric | Platform | Value | Denominator / sample | Date range | Filters | Source | Threshold | Previous version | Verdict | Label |
|---|---|---|---|---|---|---|---|---|---|---|
| Crash-free users | | | | | | | | | Within threshold / Breached / No threshold / No data | Reported |
| Crash-free sessions | | | | | | | | | | |
| User-perceived crash rate (Android vitals) | Android | | | | | | | | | |
| User-perceived ANR rate (Android vitals) | Android | | | | | | | | | |
| Hang Rate (Xcode Organizer) | iOS | | | | | | | | | |
| Launch time | | | | | | | | | | |
| Backend error rate | | | | | | | | | | |
| Rating (period average) | | | | | | | | | | |

## 5. Top issues
<!-- New in this version first. No user identifiers or tokens. -->
| # | Issue (signature) | Platform | Users / events affected | New in this version? | Symbolicated? | Linked BUG / INC |
|---|---|---|---|---|---|---|

## 6. Reviews
| Theme | Reviews in period | Stores | Example excerpt (short, no names) |
|---|---|---|---|

## 7. Gaps
<!-- Missing data, missing symbol files (dSYMs, R8 mapping, Hermes source maps, Flutter split-debug-info), low sample size. -->

## 8. Actions recommended (not performed)
| Action | Executed by | Gate | Evidence |
|---|---|---|---|

## 9. Next check-in
- Proposed: YYYY-MM-DD HH:MM <time zone> — reason
