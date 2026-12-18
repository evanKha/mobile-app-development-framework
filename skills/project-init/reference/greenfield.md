# Greenfield initialisation: new application

Work in phases. Each phase ends with its artifacts saved and `tracking/CURRENT-FOCUS.md` updated, so the user can stop and resume in another session. Do not require the whole product to be specified before the first slice starts (phased approval, see `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`).

Ask only for information needed for the current phase. Offer sensible defaults, mark them as assumptions, and let the user correct them.

## Phase 1: Product discovery
Run `/mobile:idea`. It performs the steps below.
- Collect: idea, problem, target audience, primary use cases, value proposition, business model (if any), platform targets, constraints (budget, skills, deadline, compliance, offline), success criteria.
- Write `docs/product/IDEA-BRIEF.md` from `${CLAUDE_PLUGIN_ROOT}/templates/product/IDEA-BRIEF.md`.
- Label everything the user did not state as **Assumption**.
- Exit: the user confirms the brief reflects their intent.

## Phase 2: Research (only what is needed)
Run `/mobile:research` with the chosen scope (`market`, `competitors`, `technology` or `feasibility`).
- Decide with the user which questions matter: competitors and similar apps, technologies and APIs, platform limits, feasibility, risks.
- Delegate to `mobile:market-researcher` with the specific questions. It returns labelled findings (Verified / Reported / Assumption / Unverified, with URL and date).
- Write `docs/product/MARKET-RESEARCH.md` from `${CLAUDE_PLUGIN_ROOT}/templates/product/MARKET-RESEARCH.md`.
- Never invent statistics. If nothing can be verified, say so and continue with labelled hypotheses.
- Exit: research questions answered or explicitly parked.

## Phase 3: Product definition (gate G1)
Run `/mobile:prd`.
- Delegate to `mobile:product-manager`: `docs/product/VISION.md`, `docs/product/PRD.md` (MVP scope, user stories, functional and non-functional requirements, acceptance criteria) and `plans/roadmap/ROADMAP.md`, using the templates under `${CLAUDE_PLUGIN_ROOT}/templates/product/`.
- Assign feature IDs (`FEAT-001`, …) in the PRD. They are permanent.
- NFR targets come from the user. Unknown targets are written as "TBD" with an owner, never invented.
- **G1:** ask the user to approve the PRD and MVP scope. Record it in the decision log.

## Phase 4: Technology selection
Run `/mobile:architect` (technology selection step).
- Delegate to `mobile:mobile-architect` with the PRD requirements and constraints.
- Fill `${CLAUDE_PLUGIN_ROOT}/templates/architecture/TECH-SELECTION.md` → `docs/architecture/TECH-SELECTION.md`. Evaluate only options that fit: Capacitor + React, React Native (Expo or bare), Flutter, native iOS + native Android. Weigh native integration needs, performance, team expertise, platform coverage, development and maintenance cost, ecosystem maturity and lock-in.
- Read the candidates' `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md` for current versions and constraints, and re-verify version facts at their source URLs (record the date).
- Never pick a technology by default. The recommendation must trace back to weighted requirements.
- Record the decision as `docs/decisions/ADR-0001-technology-selection.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/architecture/ADR.md`) once the user agrees. Update `.mobile-framework/config` `platforms=` and `tracking/PROJECT-STATUS.md` Platforms.

## Phase 5: Design (gate G2)
Run `/mobile:design`.
- Delegate to `mobile:ui-ux-designer`: `docs/design/USER-FLOWS.md`, navigation structure, `docs/design/DESIGN-SYSTEM.md` and UI specifications for MVP screens in `docs/design/ui-specifications/`, including accessibility requirements (templates under `${CLAUDE_PLUGIN_ROOT}/templates/design/`).
- Do not claim visual validation unless screens were actually rendered and inspected.
- **G2:** the user approves flows and UI specs for the slice to be built.

## Phase 6: Architecture (gate G3)
Run `/mobile:architect` (architecture step). Use `/mobile:database-design` and `/mobile:api-design` for the data model and API contracts.
- Delegate to `mobile:mobile-architect` (and `mobile:backend-specialist` when the app has or needs a backend, first determining whether a custom backend, a BaaS or no backend is right).
- Produce `docs/architecture/OVERVIEW.md` (modules, data flow, state, navigation, persistence and offline, API integration, authentication, native integrations, security considerations), `docs/architecture/TECHNICAL-STACK.md`, and ADRs for each significant decision.
- **G3:** the user approves the architecture for the slice.

## Phase 7: Development planning
Run `/mobile:feature` for each feature of the first milestone. It writes the spec, asks for gate GS and creates the tasks.
- For the first milestone: create `specs/features/FEAT-NNN-<slug>/` (requirements, technical-design, acceptance-criteria, tasks) from `${CLAUDE_PLUGIN_ROOT}/templates/specification/feature/`, and `plans/implementation/PLAN-NNN-<slug>.md`.
- Create tasks per `${CLAUDE_PLUGIN_ROOT}/shared/task-lifecycle.md`, mirror them in `tracking/BACKLOG.md`, and fill `tracking/MILESTONES.md`.
- Each spec needs gate **GS** before its tasks become `READY`.

## Phase 8: Start development
- Only after G1, G2 and G3 for the slice and GS for its specs.
- Project scaffolding (e.g. `npm create`, `npx cap init`, Xcode project creation, `npx create-expo-app`) installs dependencies and creates files, so ask for approval first, showing the exact commands and versions, verified against official docs on the day.
- After scaffolding is applied: create `docs/architecture/CODEBASE-MAP.md` from `${CLAUDE_PLUGIN_ROOT}/templates/architecture/CODEBASE-MAP.md` and fill `CLAUDE.md` "Project facts" with the build, test, lint and run commands of the new project, each run once with its result word.
- Set `tracking/CURRENT-FOCUS.md` to the first `READY` task. Implementation follows the feature workflow (`${CLAUDE_PLUGIN_ROOT}/workflows/new-feature.md`).

## Exit criteria for greenfield initialisation
- Scaffold applied (gate GI).
- Phases completed are recorded in `tracking/PROJECT-STATUS.md`. Phases not completed are listed as next actions.
- Every approval given is in the decision log.
