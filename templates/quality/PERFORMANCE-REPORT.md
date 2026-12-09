# Performance report — <scope: full | area> — <app name>

_Date: YYYY-MM-DD · Commit: <sha> · Build: <release | profiling | debug>, version <x.y.z> (<build>) · Compare with: <previous report path or "none">_

**Overall:** <areas within budget / over budget / measured without budget / not run>

## 1. Conditions
<!-- Every field must be repeated exactly in a comparison run. -->
| Item | Value |
|---|---|
| Device(s) | model, OS version, real or simulator |
| Power | battery %, charging, low-power mode |
| Network | Wi-Fi / cellular / throttling profile; backend environment (non-production) |
| App state | fresh install / upgraded; signed in; cache cold / warm; data set |
| Runs per scenario | |

## 2. Budgets
<!-- Source: PRD NFR section, user decision (date), or "TBD". Proposed budgets are marked "proposed". -->
| Metric | Budget | Source |
|---|---|---|

## 3. Results
| Area | Scenario | Metric | Tool (version) / command | Median | Min–max | Budget | Result | Evidence (trace / file) |
|---|---|---|---|---|---|---|---|---|
| Startup | Cold start to <end marker> | ms | | | | | PASSED / FAILED / Measured, no budget / NOT RUN | |
| Rendering | | | | | | | | |
| Memory | | | | | | | | |
| Network | | | | | | | | |
| Battery | | | | | | | | |
| App size | | | | | | | | |

## 4. Store and field data (Reported)
| Source | Metric | Value | Date range |
|---|---|---|---|

## 5. Findings and causes
<!-- One block per issue. Label causes Verified (measured) or Assumption. -->
### P-1: <title>
- **Area / scenario:**
- **Evidence:**
- **Cause:** Verified | Assumption —
- **Recommendation:** <change> — expected effect is a hypothesis to measure
- **Tracked as:** TASK-NNN | not tracked

## 6. Comparison (compare mode only)
| Metric | Before | After | Delta | Exceeds spread? | Same conditions? |
|---|---|---|---|---|---|

## 7. Not run
| Area | Reason | Follow-up |
|---|---|---|
