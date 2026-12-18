# PRD checklist

Reference for `/mobile:prd`. General product practice; no sourced facts here except where a link is given.

## Testable user stories
A story is ready for the PRD when:
- It names a real segment from the vision, not "the user" in general.
- The goal is observable (an action completes, data appears, a notification arrives).
- It has at least one acceptance criterion in Given / When / Then form, including one failure or edge case (offline, invalid input, permission denied) where relevant.
- It fits one feature (`FEAT-NNN`). Large stories are split.
- Vague words are replaced with something checkable, or the target is `TBD — <owner>`:
  "fast" → NFR row; "easy" → task-completion criterion for usability testing; "secure" → NFR mapped to a MASVS group.

## NFR categories to cover
Each row gets a user-set target or `TBD — <owner>`. Do not fill targets from memory or "industry standards".

| Category | Questions to ask the user |
|---|---|
| Performance | Cold-start expectation? Acceptable wait for the main screen data? Scrolling on low-end devices? |
| Reliability | Crash-free target? Behaviour on server outage? |
| Offline | Which features must work offline? Conflict handling expectation? |
| Supported devices | Minimum OS versions (propose from the chosen platform adapter, labelled "proposed")? Tablets, foldables, landscape? |
| Accessibility | WCAG 2.2 level (AA is the common target; W3C Recommendation, https://www.w3.org/TR/WCAG22/, verified 2026-12-09)? Screen reader and font-scaling support? |
| Security and privacy | Data classification? Accounts? Regulated data (health, finance, children)? Map to MASVS groups (STORAGE, CRYPTO, AUTH, NETWORK, PLATFORM, CODE, RESILIENCE, PRIVACY; https://mas.owasp.org/MASVS/, verified 2026-12-09). |
| Localisation | Languages, right-to-left, regional formats? |
| App size and data use | Constraints from the audience (low storage, metered data)? |
| Observability | Crash reporting and analytics allowed? Consent requirements? |
| Compliance | Regions and laws the user names. Do not infer legal obligations; flag them for the user to confirm. |

## Mobile product concerns
- **Permissions:** which features need camera, location, notifications, contacts, health, tracking? When is each requested (in context, not at launch)? What happens when denied?
- **Accounts:** if users can create accounts, account deletion inside the app is needed for the App Store (App Review Guideline 5.1.1(v), https://developer.apple.com/app-store/review/guidelines/, verified 2026-12-09 in the framework research notes). Re-verify at release time.
- **Onboarding:** what is the shortest path to first value?
- **Offline and poor network:** expected behaviour per feature.
- **Push notifications:** value to the user vs permission cost.
- **Store review risk:** payments for digital goods, user-generated content moderation, login requirements, kids audience. Flag for `/mobile:research feasibility`; do not state rules from memory.
- **Platform parity:** iOS and Android identical, or allowed to differ? Tablet support?

## Prioritisation methods
| Method | Inputs that must be written down |
|---|---|
| MoSCoW | Category per feature and the reason |
| RICE | Reach, Impact, Confidence, Effort per feature, each with its source or "estimate by <who>" |
| Kano | Category per feature and the evidence (survey, interviews) or "Assumption" |
| Value / effort | Value and effort scores and who gave them |

## Feature ID rules
- Next ID = `"${CLAUDE_PLUGIN_ROOT}/scripts/next-id.sh" --target . FEAT` (highest `FEAT-NNN` in the working tree and on every branch, + 1). For several features, take one and count up from it.
- Never reuse or renumber. Dropped features stay listed with status "dropped" and the reason.
- Brownfield inventory IDs are kept as they are.
