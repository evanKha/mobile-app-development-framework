# Test strategy — <app name>

_Status: Draft | Approved (YYYY-MM-DD, gate decision in tracking/PROJECT-STATUS.md) · Updated: YYYY-MM-DD · Platforms: <ids>_

## 1. Scope and risks
<!-- What the app does that can fail in ways users notice. Rank the top risks; each risk names the test layer that covers it. -->
| Risk | Impact | Covered by (layer) |
|---|---|---|

## 2. Test pyramid per platform
<!-- Tools and commands must match the project's existing setup or the platform adapter's testing.md. Mark proposed (not yet present) tools as "proposed — needs approval". -->
| Layer | Tool / framework | Location in repo | Command | Runs in CI? |
|---|---|---|---|---|
| Unit | | | | |
| Component / widget | | | | |
| Integration | | | | |
| End-to-end / UI (iOS) | | | | |
| End-to-end / UI (Android) | | | | |
| Manual device checks | checklist in this file §5 | — | — | no |

## 3. Device and OS matrix
<!-- Minimum OS from build files, not assumptions. Kind = Simulator, Emulator or Real device. -->
| Platform | OS version | Device / class | Kind | Why this row |
|---|---|---|---|---|

## 4. Mobile scenarios
<!-- From skills/test/reference/mobile-test-cases.md. Mark N/A with a reason. -->
| Area | Cases in scope | Layer | Automated? |
|---|---|---|---|
| Network (offline, slow, errors, token expiry) | | | |
| Permissions (grant, deny, revoke, limited) | | | |
| Deep links and push taps | | | |
| Lifecycle (background, process death, interruptions) | | | |
| Upgrade from previous version, data migration | | | |
| Locale, RTL, dark mode, font scaling, screen sizes | | | |

## 5. Manual device checklist
- [ ] <check> — device/OS — expected result

## 6. Accessibility
| Check | Platform | Tool or method | Automated? | WCAG 2.2 criterion (if mapped) |
|---|---|---|---|---|

## 7. Test data and environments
<!-- Non-production environments only. Name secrets by variable name and location, never values. -->
| Environment | Base URL / project | Test accounts (where stored) | Reset procedure |
|---|---|---|---|

## 8. Entry and exit criteria
- **Entry to TESTING:** code reviewed, builds on CI, …
- **Exit (task DONE):** every acceptance criterion has PASSED evidence.
- **Critical tests for G5:** <list the suites and manual checks that must be PASSED before release preparation>
- **Allowed NOT RUN at G5:** <none, or items with an approved reason>

## 9. Flaky and quarantined tests
| Test | Bug | Approved by / date | Exit condition |
|---|---|---|---|
