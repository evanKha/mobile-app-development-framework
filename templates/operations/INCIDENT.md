# INC-NNN: <title>

_Status: OPEN | MITIGATED | RESOLVED | CLOSED · Severity: S1–S4 · Opened: YYYY-MM-DD HH:MM <time zone> · Owner: <name or role>_

## Summary
<!-- Two or three sentences: what users experience, since when, which versions and platforms. Facts only. -->

## Detection
- **Detected by:** monitoring report <path> / alert from <tool> / user reports / store reviews
- **First signal:** YYYY-MM-DD HH:MM <time zone>
- **Affected versions / builds:**
- **Platforms / devices / OS versions:**

## Impact
<!-- Label each value Reported (source, date range) or Assumption. No invented numbers. -->
| Measure | Value | Source and date range | Label |
|---|---|---|---|
| Users or sessions affected | | | |
| Feature(s) affected | | | |
| Data loss or corruption | yes / no / unknown | | |
| Security or privacy exposure | yes / no / unknown | | |

## Thresholds
- Rollback plan: `docs/release/ROLLBACK-PLAN.md` — which threshold was breached, value vs threshold.

## Timeline
<!-- Absolute times with time zone. Include every decision and who made it (e.g. "user, in session"). -->
| Time | Event / decision | By | Evidence |
|---|---|---|---|

## Mitigation
| Action | Route (skill / owner) | Gate | Approved (date) | Status |
|---|---|---|---|---|
| Halt rollout | `/mobile:deploy` | G8 | | |
| Server-side flag / config | backend owner | — | | |
| Hotfix | `/mobile:bugfix` → `/mobile:release` | GS, G6–G8 | | |

## Root cause
- Linked bug(s): BUG-NNN — root cause summary with `file:line` from the bug spec (confirmed / hypothesis).

## Resolution
- Fixed in version / build:
- Evidence that metrics are back within threshold: monitoring report <path>, period YYYY-MM-DD to YYYY-MM-DD

## Follow-up actions
<!-- Become BACKLOG tasks (TASK-NNN). Include monitoring, symbolication or alerting gaps found. -->
| Task | Description | Priority |
|---|---|---|

## Related
- Release: <version> · Monitoring reports: <paths> · Decision log entries: <dates>
