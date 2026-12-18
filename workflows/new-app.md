# Workflow: new app (greenfield)

**Entry command:** `/mobile:project-init greenfield`. The detailed steps are in `skills/project-init/reference/greenfield.md`.

## Entry criteria
- The target repository has no app source code (`detect-platform.sh` suggests `greenfield`, with `unsupported: none` and `monorepo: no`), or the user confirms a new app.
- The user can answer basic questions about the idea, or will provide them over time.

## Steps
```mermaid
flowchart TD
  GI{{"GI: approve scaffold"}} --> D[Discovery: IDEA-BRIEF]
  D --> R[Research: MARKET-RESEARCH, as needed]
  R --> P[Product definition: VISION, PRD, MVP, ROADMAP]
  P --> G1{{"G1: product approval"}}
  G1 --> T[Technology selection: TECH-SELECTION, ADR-0001]
  T --> DS[Design: flows, navigation, design system, UI specs]
  DS --> G2{{"G2: design approval"}}
  G2 --> A[Architecture: OVERVIEW, TECHNICAL-STACK, ADRs]
  A --> G3{{"G3: architecture approval"}}
  G3 --> PL[Planning: milestones, feature specs, tasks]
  PL --> GS{{"GS: spec approval per feature"}}
  GS --> DEV[Development via new-feature workflow]
```
Gates may be passed per slice (phased approval). Technology selection may run in parallel with design when the user prefers.

## Approval gates
GI, G1, G2, G3, GS (one per feature spec). Project scaffolding commands that install packages need explicit approval (safety rule 6).

## Required artifacts
| Phase | Artifact |
|---|---|
| Discovery | `docs/product/IDEA-BRIEF.md` |
| Research | `docs/product/MARKET-RESEARCH.md` (or an explicit "research skipped: <reason>" note in the brief) |
| Product | `docs/product/VISION.md`, `docs/product/PRD.md`, `plans/roadmap/ROADMAP.md` |
| Technology | `docs/architecture/TECH-SELECTION.md`, `docs/decisions/ADR-0001-technology-selection.md` |
| Design | `docs/design/USER-FLOWS.md`, `docs/design/DESIGN-SYSTEM.md`, `docs/design/ui-specifications/*` |
| Architecture | `docs/architecture/OVERVIEW.md`, `docs/architecture/TECHNICAL-STACK.md`, ADRs |
| Planning | `tracking/MILESTONES.md`, `specs/features/FEAT-*/`, `plans/implementation/PLAN-*`, `tracking/BACKLOG.md` rows |

## Exit criteria
- The first milestone has approved specs (GS) and `READY` tasks.
- `tracking/CURRENT-FOCUS.md` points to the first task.
- The decision log lists GI, G1, G2 and G3 for the slice.

## Failure handling
| Situation | Action |
|---|---|
| User cannot answer a discovery question | Record it as an assumption with an owner. Continue if it does not block the next phase |
| Research cannot verify a key claim | Label it Unverified. Ask whether to proceed on the hypothesis or investigate further |
| Gate rejected | Revise the artifact. Record the feedback in the decision log. Do not advance |
| Requirements conflict with platform limits | Raise a blocker (`BLK-NNN`), propose alternatives, and revisit technology selection if needed |
| Session ends mid-phase | Run `/mobile:handoff`. The next session resumes from CURRENT-FOCUS |
