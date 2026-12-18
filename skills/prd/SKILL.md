---
name: prd
description: Write or revise the product definition for a mobile app - vision, PRD, MVP scope, user stories with acceptance criteria, functional and non-functional requirements, and the milestone roadmap - and run approval gate G1. Assigns permanent FEAT-NNN feature IDs. NFR targets come from the user or are written as TBD, never invented. Brownfield projects start from docs/features/FEATURE-INVENTORY.md. Use for "PRD", "requirements", "MVP", "user stories", "scope", "roadmap", "prioritise features".
argument-hint: "[full | mvp | stories | nfr | roadmap | FEAT-NNN]"
---

# /mobile:prd

## Purpose
Turn a validated idea (or a change request for an existing app) into an approved, testable product definition. Gate G1 passes here; design and architecture work on new scope waits for it.

## When to use
- Use: after `/mobile:idea` (and optional `/mobile:research`); when MVP scope or priorities change; to add a new feature area to an existing app's PRD; to update the roadmap.
- Do not use: idea validation (`/mobile:idea`); evidence gathering (`/mobile:research`); flows and screens (`/mobile:design`); a single small feature whose requirements fit in a feature spec (`/mobile:feature` writes `requirements.md` directly).

## Inputs
- `$ARGUMENTS`: `full` (default: vision, PRD, roadmap), `mvp` (scope cut only), `stories`, `nfr`, `roadmap`, or a `FEAT-NNN` to revise one feature's requirements.
- `docs/product/IDEA-BRIEF.md`, `docs/product/MARKET-RESEARCH.md` (if any), user constraints (budget, team, deadline, platforms, regions, compliance).
- Brownfield: `docs/features/FEATURE-INVENTORY.md`, `docs/audit/BASELINE.md`.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, `${CLAUDE_PLUGIN_ROOT}/shared/task-lifecycle.md` (ID rules).
2. Templates: `${CLAUDE_PLUGIN_ROOT}/templates/product/VISION.md`, `${CLAUDE_PLUGIN_ROOT}/templates/product/PRD.md`, `${CLAUDE_PLUGIN_ROOT}/templates/product/ROADMAP.md`.
3. `${CLAUDE_SKILL_DIR}/reference/prd-checklist.md` (story quality, NFR categories, mobile product concerns, prioritisation methods).
4. Existing `docs/product/*`, `plans/roadmap/ROADMAP.md`, `tracking/MILESTONES.md`, `tracking/PROJECT-STATUS.md` decision log.
5. Platform adapters only if a platform is already chosen and a feasibility question arises: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md`.

## Workflow
1. **Establish the starting point.**
   - Greenfield: read the idea brief. If it does not exist or its recommendation is "stop", say so and ask whether to continue anyway.
   - Brownfield: read the feature inventory. Existing features keep their `FEAT-NNN` IDs and are listed in the PRD as "existing" with their confidence. New scope is added on top. Do not describe existing behaviour beyond what the inventory states.
2. **Agree the prioritisation method** with the user (MoSCoW, RICE, Kano, value/effort; see reference). Write the method and its inputs into the PRD. Scores without inputs are not allowed.
3. **Delegate drafting** to `mobile:product-manager`: vision (personas only from evidence, otherwise labelled Assumption), goals and non-goals, features, user stories, functional requirements, NFRs, product-level acceptance criteria, risks and assumptions.
4. **Assign feature IDs.** Start from `"${CLAUDE_PLUGIN_ROOT}/scripts/next-id.sh" --target . FEAT` (it scans the project and every branch) and count up. IDs are permanent: a dropped feature keeps its ID with status "dropped"; it is never reused or renumbered.
5. **Cut the MVP.** The smallest slice that tests the core hypothesis. Write an explicit out-of-scope list. Check mobile-specific concerns from the reference (offline, permissions timing, account deletion if accounts exist, store review risk, parity, tablets).
6. **Set NFRs.** Ask the user for each target. Unknown targets are written `TBD — to be decided with <owner>`. Never invent numbers for startup time, crash-free rate, size, latency or supported OS versions. Supported OS versions may be proposed from the platform adapter's verified minimums, labelled "proposed".
7. **Roadmap.** Group features into milestones `M-NN` with dependencies and exit criteria in `plans/roadmap/ROADMAP.md`. No calendar promises unless the user gives dates.
8. **Self-check** against the Validation list, then **ask for G1** per the gate format: scope approved (features in MVP, out-of-scope list, NFR targets and TBDs), what approval unlocks (`/mobile:design`, `/mobile:architect` for this scope), evidence links. Phased approval is fine: G1 can cover one milestone.
9. **Record** the decision in the PRD approval table and the decision log. If rejected, revise and ask again; do not advance.

## Agent delegation
- `mobile:product-manager`: drafting all product documents and the G1 question.
- `mobile:market-researcher`: only for a specific evidence gap that blocks a scope decision (or suggest `/mobile:research`).
- `mobile:mobile-architect`: only for a quick feasibility opinion on a candidate MVP feature; no stack decision here.

## Artifacts
- `docs/product/VISION.md`, `docs/product/PRD.md` (MVP scope lives in PRD §4).
- `plans/roadmap/ROADMAP.md`, `tracking/MILESTONES.md` rows.
- `tracking/BACKLOG.md`: one row per MVP feature only if the user wants them tracked before specs exist.

## Validation
- Every MVP feature has a permanent `FEAT-NNN`, at least one user story and product-level acceptance criteria in Given/When/Then form.
- Every story is testable (see reference); vague words ("fast", "easy", "intuitive") are replaced or flagged.
- Out-of-scope list exists. Prioritisation method and inputs are written down.
- Every NFR has a user-set target or `TBD — <owner>`. No invented numbers.
- Brownfield: no existing `FEAT-NNN` was renumbered; existing features are marked as such.
- G1 is recorded as approved, or the outcome is `NEEDS APPROVAL (G1)`.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Specific to this skill: never invent user research, metrics or market data; never present a proposed scope or priority as decided; do not start design or architecture for new scope before G1; brownfield PRD work changes no code.

## Documentation updates
- The artifacts above.
- `tracking/PROJECT-STATUS.md`: phase "Product defined (G1)" and the decision log row.
- `tracking/CURRENT-FOCUS.md`: next action (`/mobile:design`, `/mobile:architect`, or first feature spec).

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include the feature list with IDs (MVP vs later), the NFR table with TBD count, the prioritisation method, the gate state, and the next step.
