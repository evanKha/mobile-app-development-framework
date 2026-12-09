# Maintenance report — <mode> — <app name>

_Date: YYYY-MM-DD · Commit: <sha> · Platforms: <ids> · Previous report: <path or "none">_

**Summary:** <counts: outdated packages, advisories by severity, policy items checked, expiries within 60 days, debt items new/resolved>
**Highest risk:** <item, date if any, proposed route>

## 1. Commands run
<!-- Read-only commands only. Result words: PASSED / FAILED / PARTIAL / NOT RUN (reason). -->
| Command | Exit code | Result | Tracked files changed? | Notes |
|---|---|---|---|---|

## 2. Dependencies
<!-- Resolved versions from lockfiles; "declared range only" otherwise. Advisory IDs with URL. -->
| Ecosystem | Package | Resolved | Latest | Gap (patch/minor/major) | Native? | Advisory (ID, severity, URL) | Maintenance signal | Proposed route |
|---|---|---|---|---|---|---|---|---|

## 3. Platform and store policy
<!-- Every row re-verified today at the official source, or labelled Unverified. -->
| Requirement | Current rule | Deadline | Project value | Compliant? | Source URL | Verified on |
|---|---|---|---|---|---|---|
| Google Play target API | | | `targetSdk` = | yes / no / unknown | https://developer.android.com/google/play/requirements/target-sdk | YYYY-MM-DD |
| App Store Connect Xcode/SDK | | | Xcode used = | | https://developer.apple.com/news/upcoming-requirements/ | YYYY-MM-DD |

### New announcements and deprecations
<!-- Facts with URL and date. -->

### Framework facts out of date
<!-- Differences between today's sources and the plugin's adapters/research doc. Reported to the user; the plugin is not edited from here. -->

## 4. Expiry (dates only)
<!-- Never include key material, passwords or profile contents beyond name, team, identifier and date. -->
| Item | Name / identifier | Expires | Days left | Source (command or user record) | Blocks next release? |
|---|---|---|---|---|---|

## 5. Technical debt
| ID / item | Status (still present / resolved / risk changed) | Evidence | Proposed route |
|---|---|---|---|

## 6. Proposed actions
<!-- One route per item. BACKLOG rows only for items the user accepted. No upgrade was performed. -->
| Item | Route | Gate | Accepted? | Task ID |
|---|---|---|---|---|

## 7. Next check
- Suggested: YYYY-MM-DD — reason (cadence, upcoming deadline or expiry)
