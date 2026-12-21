# FEAT-NNN: <title> — quick change

_Status: Draft · Size: quick · Owner: · Issue:_

<!--
Quick change (ADR-0010): one file instead of requirements + technical-design + acceptance-criteria.
Save it as specs/features/FEAT-NNN-<slug>/requirements.md, next to tasks.md (template feature/tasks.md).
Gate GS still applies. Release gates G4–G8 never change.
If any eligibility answer is "yes", this is not a quick change: use the full /mobile:feature flow.
-->

## Change
<!-- What changes and why, in 2–5 sentences. Link the issue or request. -->

## Eligibility
<!-- Answer each row "no" or "yes". validate-specs.sh rejects a quick change with any "yes". -->
| Check | Answer |
|---|---|
| Adds, removes or upgrades a dependency | |
| Changes permissions, entitlements, native configuration or signing | |
| Changes store declarations (privacy labels, data safety, age rating) | |
| Changes stored data, a schema or a migration | |
| Changes an API contract or another team's interface | |
| Touches authentication, payments, cryptography or personal data handling | |
| Needs more than about one day of work | |

## Capability changes
<!-- Same format as the feature requirements template: ### ADDED: / ### MODIFIED: / ### REMOVED: REQ-<DOMAIN>-NNN <title>,
each with a SHALL/MUST statement and a #### Scenario: (REMOVED needs a "- **Reason:**" line). "None" when behaviour does not change. -->
None

## Acceptance criteria
| ID | Requirement | Criterion (Given / When / Then) | Test type | Test location | Evidence |
|---|---|---|---|---|---|
| AC-1 | | Given …, when …, then … | unit / integration / e2e / manual | | |

## Regression scope
<!-- Start from every MODIFIED and REMOVED requirement; name the screens or flows to re-check. "None" if nothing else is affected. -->

## Approval
<!-- GS decision: date and who approved; also recorded in the PROJECT-STATUS decision log. -->
