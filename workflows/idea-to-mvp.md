# Workflow: idea to MVP

**Entry command:** `/mobile:idea`. Each step is a separate skill run; this workflow fixes their order and gates. Project setup (scaffold, gate GI) follows [new-app.md](new-app.md); this workflow continues past it to the first store release of the MVP.

Idea → Research → Product definition → Technology selection → Design → Architecture → Features → QA → Release → Deploy.

## Entry criteria
- Greenfield: no app source code yet, and the project is initialised per [new-app.md](new-app.md) (`tracking/` exists, GI recorded).
- The user has an idea or problem statement, however rough.

## Steps
```mermaid
flowchart TD
  I["mobile:idea: IDEA-BRIEF"] --> D{{"Continue / pivot / stop"}}
  D -->|continue| R["mobile:research"]
  D -->|pivot| I
  R --> P["mobile:prd: VISION, PRD, MVP, ROADMAP"]
  P --> G1{{"G1: product"}}
  G1 --> S["mobile:architect select"]
  S --> DS["mobile:design"]
  DS --> G2{{"G2: design"}}
  G2 --> A["mobile:architect design"]
  A --> G3{{"G3: architecture"}}
  G3 --> F["mobile:feature per MVP feature, GS each"]
  F --> G4{{"G4: implementation complete"}}
  G4 --> T["mobile:test: G5"]
  T --> RL["release: G6"]
  RL --> DP["deploy: G7, G8"]
```

| # | Step | Command | Owner (agent) | Output |
|---|---|---|---|---|
| 1 | Validate the idea; riskiest assumptions; continue / pivot / stop | [`/mobile:idea`](../skills/idea/SKILL.md) | product-manager | `docs/product/IDEA-BRIEF.md` |
| 2 | Market, competitor and feasibility research, as needed | [`/mobile:research`](../skills/research/SKILL.md) | market-researcher | `docs/product/MARKET-RESEARCH.md` or "research skipped: <reason>" |
| 3 | Vision, PRD, MVP scope with `FEAT-NNN` IDs, roadmap; **G1** | [`/mobile:prd`](../skills/prd/SKILL.md) | product-manager | `VISION.md`, `PRD.md`, `ROADMAP.md` |
| 4 | Technology selection (weighted matrix) | [`/mobile:architect select`](../skills/architect/SKILL.md) | mobile-architect | `TECH-SELECTION.md`, `ADR-0001` |
| 5 | Flows, navigation, design system, MVP screen specs; **G2** | [`/mobile:design`](../skills/design/SKILL.md) | ui-ux-designer | `docs/design/*` |
| 6 | Architecture; **G3** | [`/mobile:architect design`](../skills/architect/SKILL.md) | mobile-architect | `OVERVIEW.md`, `TECHNICAL-STACK.md`, `DATA-FLOW.md`, ADRs |
| 7 | Each MVP feature through [new-feature.md](new-feature.md) (GS per feature) | [`/mobile:feature`](../skills/feature/SKILL.md) | mobile-developer, specialists | Specs, code, tests, task evidence |
| 8 | **G4** when every MVP task is `DONE` with evidence | — | product-manager | Decision-log row |
| 9 | Test strategy and release-candidate QA; **G5** ([app-testing.md](app-testing.md)) | [`/mobile:test`](../skills/test/SKILL.md) | qa-engineer | `TEST-STRATEGY.md`, test report |
| 10 | Release preparation; **G6** ([app-release.md](app-release.md)) | `/mobile:release` | release-manager | RELEASE-PLAN, store listing, privacy declarations |
| 11 | Upload, beta, submission, rollout; **G7**, **G8** | `/mobile:deploy` | release-manager | RELEASE-STATUS, RELEASE-HISTORY |

Steps 4 and 5 may run in parallel if the user prefers. A security review (`/mobile:security release`) runs inside step 10.

## Approval gates
G1, G2, G3, GS (one per MVP feature), G4, G5, G6, G7 (each upload or submission), G8 (each release or rollout increase). Gates may be passed per slice (phased approval, `shared/approval-gates.md`).

## Required artifacts
Everything listed in [new-app.md](new-app.md), plus the feature folders for every MVP `FEAT-NNN`, `docs/quality/TEST-STRATEGY.md`, a release-candidate test report, `docs/release/RELEASE-PLAN-<version>.md`, `docs/release/ROLLBACK-PLAN.md`, store listing and privacy declarations, `CHANGELOG.md` version section.

## Exit criteria
- Every MVP feature is `DONE` with evidence and G4–G6 are recorded.
- The MVP build is available to its intended audience (TestFlight / testing track or production), as approved at G7/G8.
- RELEASE-STATUS shows the current stage; monitoring is running per [app-maintenance.md](app-maintenance.md).

## Failure handling
| Situation | Action |
|---|---|
| Idea brief recommends stop or pivot | Present the reasons. Do not start research or PRD until the user decides |
| Key claim cannot be verified | Label it Unverified; ask whether to proceed on the hypothesis |
| Gate rejected | Revise the artifact, record the feedback, do not advance |
| MVP scope grows during development | New items go to BACKLOG as post-MVP; changing MVP scope needs G1 again |
| Platform limit blocks a requirement | `BLK-NNN`, propose alternatives, revisit step 4 if needed |
| G5 fails | Back to step 7 via [bug-fix.md](bug-fix.md); never release on a failed G5 |
| Store rejects the submission | Follow [app-release.md](app-release.md) failure handling |
