# PLAN-NNN: Migrate <from> → <to>

_Type: framework upgrade | SDK step | language mode | dependency manager | Cordova → Capacitor | architecture · Status: Draft | Approved (GM, YYYY-MM-DD) | In progress | Done | Aborted · Date: YYYY-MM-DD · Branch: `migrate/<slug>` · ADR: <link or N/A>_

## Goal and scope
- **Why:** <!-- e.g. store target-SDK requirement, end of support, security, CocoaPods Trunk read-only -->
- **In scope:**
- **Out of scope:**

## Current and target state
| Item | Current (resolved) | Target | Source (URL, verified date) |
|---|---|---|---|
| Framework | | | |
| iOS deployment target | | | |
| Android minSdk / compileSdk / targetSdk | | | |
| Toolchain (Xcode, Node, JDK, AGP, Gradle) | | | |

## Breaking changes that affect this app
| Change | Where it affects us (file:line or module) | Handled in step |
|---|---|---|

## Dependency compatibility
| Dependency | Current | Version supporting target | Action (keep / upgrade / replace / remove) | Approved |
|---|---|---|---|---|

## Baseline validation
_Commit `<sha>`, date YYYY-MM-DD, machine/toolchain:_
| Check | Command | Result |
|---|---|---|
| Lint | | PASSED / FAILED / PARTIAL / NOT RUN — reason |

## Steps
<!-- Each step: small, leaves the app buildable, verifiable, reversible. Status: TODO / IN_PROGRESS / DONE / BLOCKED / ROLLED_BACK. -->
| # | Step | Commands | Files | Risk (L/M/H) | Verification | Rollback | Status | Commit |
|---|---|---|---|---|---|---|---|---|
| 1 | | | | | Same checks as baseline + <step-specific> | `git revert <commit>` | TODO | |

## Step results
<!-- One block per completed step: baseline vs after, with result words and deltas. -->

## Store and release impact
- Minimum OS / device support change (users affected, product decision):
- Target SDK / upload requirements:
- Privacy declarations (App Privacy, privacy manifest, Data safety) affected:
- Release notes entry:

## Device test matrix
| Device / simulator | OS | Required? | Result |
|---|---|---|---|

## Risks and abort criteria
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
- **Abort if:**

## Approval (gate GM)
- **Approved changes:** <!-- list of dependency and native config changes covered -->
- **Step commits agreed:** yes / no
- **Decision:** <!-- date, approver; also in tracking/PROJECT-STATUS.md decision log -->

## Final validation and outcome
| Check | Baseline | Final | Delta |
|---|---|---|---|
- **Docs updated:** TECHNICAL-STACK, DEPENDENCIES, ADR, CHANGELOG
