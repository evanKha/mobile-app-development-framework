# Technology selection method

Reference for `/mobile:architect select`. Fill `${CLAUDE_PLUGIN_ROOT}/templates/architecture/TECH-SELECTION.md`.

## Candidates and adapters
| Option | Adapter |
|---|---|
| Capacitor (web UI in a native shell) | `${CLAUDE_PLUGIN_ROOT}/platforms/capacitor/ADAPTER.md` |
| React Native (Expo or bare) | `${CLAUDE_PLUGIN_ROOT}/platforms/react-native/ADAPTER.md` |
| Flutter | `${CLAUDE_PLUGIN_ROOT}/platforms/flutter/ADAPTER.md` |
| Native iOS (Swift / SwiftUI) | `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/ADAPTER.md` |
| Native Android (Kotlin / Compose) | `${CLAUDE_PLUGIN_ROOT}/platforms/android-native/ADAPTER.md` |

Read only the adapters of candidates that pass the knock-out step. Adapter facts carry their own verification date; re-open the source URL for every fact you score on.

## Steps
1. **Requirements → criteria.** Each criterion row in the matrix names the PRD IDs that create it (FR-, NFR-, constraint). A criterion without a source requirement is removed or justified as a user preference.
2. **Weights.** The user sets 1–5 per criterion. Propose weights only as a starting point and label them "proposed".
3. **Knock-outs (hard requirements).** Examples: "iOS only" removes cross-platform options only if the user wants that; "must reuse the existing React web app" favours Capacitor; "heavy custom native UI or platform-exclusive APIs on day one" weighs toward native or a stack with a mature module system. Write each knock-out with its reason.
4. **Scoring.** Each cell 1–5 with a one-line justification that cites a requirement, an adapter fact (URL + date) or a stated team fact. No cell is scored from reputation or popularity.
5. **Totals and sensitivity.** Weighted total per option. Then check: would changing the top two weights by ±1 change the winner? If yes, say the decision is weight-sensitive and show which weight decides it.
6. **Recommendation.** The winner, the runner-up, why the others lost, and the risks of the winner with mitigations. The user decides.
7. **ADR.** `docs/decisions/ADR-NNNN-technology-selection.md` with the matrix linked, status Proposed until the user agrees, then Accepted.

## Criteria guidance
| Criterion | What to look at |
|---|---|
| Native integration needs | Capabilities required by the PRD; availability of maintained plugins / modules; need for custom native code |
| Performance needs | NFR targets (only those the user set); UI complexity (lists, animation, maps, camera) |
| Team expertise | What the team states it knows; hiring constraints |
| Platform coverage | iOS, Android, web, tablets, desktop needs |
| Development cost | Shared code proportion; number of codebases |
| Maintenance cost | Upgrade cadence and effort (adapter `upgrades.md` where it exists), number of toolchains |
| Ecosystem maturity | Official docs, release activity, support policy (sourced) |
| Vendor lock-in | Proprietary services or build systems required; exit path |
| Reuse of existing code / web assets | Existing web app, design system, backend SDKs |

## Re-verification record
In the Sources table of TECH-SELECTION.md:
`| Capacitor current major is 9 | https://capacitorjs.com/docs/updating/9-0 | 2026-12-09 |` — one row per fact used, with the date it was opened in this run.

## Things not to do
- Pick a stack because it is the default of the framework, the last project, or popular.
- Score with numbers from benchmarks that were not run for this app.
- Recommend a stack the user's team cannot staff without saying so.
