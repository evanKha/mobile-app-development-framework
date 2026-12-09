# Test report — <scope: FEAT-NNN | TASK-NNN | BUG-NNN | release x.y.z | full>

_Date: YYYY-MM-DD · Commit: <sha> (branch <name>, working tree clean | dirty) · Build: <debug/release, version/build number> · Tester: <session / person>_

**Overall:** PASSED | FAILED | PARTIAL | NOT RUN
<!-- PASSED only if every check below is PASSED. Result words follow shared/evidence-and-verification.md. -->

## 1. Environment
| Item | Value | Source |
|---|---|---|
| Toolchain versions | | printed by command / file |
| Simulators / emulators | name, OS version | |
| Real devices | model, OS version | |
| Backend environment | non-production name | |

## 2. Results
| # | Check | Command / method | Platform / device | Result | Counts | Evidence |
|---|---|---|---|---|---|---|
| 1 | Unit tests | `<exact command>` | | PASSED | 128/128 | exit 0, output excerpt / CI URL |
| 2 | iOS UI tests | `<exact command>` | iPhone simulator, iOS x | NOT RUN | — | reason |

## 3. Acceptance-criteria traceability
| Criterion | Test (file or manual step) | Result | Evidence |
|---|---|---|---|

## 4. Failures
<!-- One block per failure. -->
### F-1: <title>
- **Check:** #
- **Steps to reproduce:**
- **Expected / actual:**
- **Output excerpt:**
- **Tracked as:** BUG-NNN | not tracked (reason)

## 5. Not run and partial
| Check | Result | Reason | Who / when it will run |
|---|---|---|---|

## 6. Coverage gaps
<!-- Matrix rows, scenarios or criteria not covered by this run. Simulator results do not cover real devices. -->

## 7. Gate G5 (release scope only)
- Critical tests from TEST-STRATEGY §8: all PASSED? yes / no (list)
- Open BLOCKED items in scope: none / list
- Decision: pending | approved YYYY-MM-DD (see tracking/PROJECT-STATUS.md)
