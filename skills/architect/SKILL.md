---
name: architect
description: Technology selection and architecture design for a mobile app, with approval gate G3. Selection uses a weighted evaluation matrix (TECH-SELECTION) over Capacitor, React Native, Flutter and native iOS/Android, reading the candidates' platform adapters and re-verifying version facts at their source URLs on the day. Architecture covers modules, data flow, state, navigation, persistence and offline, API, auth, native integrations, security and observability, recorded in OVERVIEW, TECHNICAL-STACK, DATA-FLOW and ADRs. Brownfield changes respect the baseline; large changes route to /mobile:migrate. Use for "choose a stack", "Capacitor or React Native", "architecture", "ADR", "data flow", "offline design".
argument-hint: "[select | design | adr <title> | review]"
---

# /mobile:architect

## Purpose
Decide how the app is built, trace every decision to requirements, and get the user's approval (gate G3) before implementation depends on it.

## When to use
- Use: greenfield stack choice after G1; architecture for a new slice; a significant technical decision that needs an ADR; reviewing whether architecture docs still match the code (`review`).
- Do not use: endpoint-level API contracts or BaaS setup (`mobile:backend-specialist` within this skill or a feature spec); restructuring an existing app (`/mobile:migrate`, gate GM); security review of code (`/mobile:security`); implementing tasks (`/mobile:feature`).

## Inputs
- `$ARGUMENTS`: `select` (technology selection), `design` (default: architecture for the approved scope), `adr <title>` (one decision), `review` (read-only consistency check).
- Approved PRD with NFRs (G1); design artifacts where they constrain architecture (offline flows, deep links, navigation).
- Constraints from the user: team skills, budget, timeline, existing web code or backend, target OS versions.
- Brownfield: `docs/audit/*`, `docs/architecture/*` baseline, `.mobile-framework/config` `mode=` and `platforms=`.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`.
2. Templates: `${CLAUDE_PLUGIN_ROOT}/templates/architecture/TECH-SELECTION.md`, `${CLAUDE_PLUGIN_ROOT}/templates/architecture/OVERVIEW.md`, `${CLAUDE_PLUGIN_ROOT}/templates/architecture/TECHNICAL-STACK.md`, `${CLAUDE_PLUGIN_ROOT}/templates/architecture/DATA-FLOW.md`, `${CLAUDE_PLUGIN_ROOT}/templates/architecture/ADR.md`.
3. `${CLAUDE_SKILL_DIR}/reference/selection-method.md` (`select` only).
4. `${CLAUDE_SKILL_DIR}/reference/architecture-checklist.md` (`design`, `review`).
5. Platform adapters, and only these:
   - `select`: each candidate's `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md` (candidates that survive the knock-out step).
   - `design` / `review`: the chosen or detected platforms' `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md` and `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/architecture.md`; topic files (`native-integration.md`, `security.md`, `performance.md`) when the area is being designed.
6. Existing `docs/architecture/*`, `docs/decisions/ADR-*.md`, `docs/product/PRD.md`, `docs/design/NAVIGATION.md`.

## Workflow
**select**
1. Check G1. Extract the requirements that drive the choice (native capabilities, performance, offline, platforms, team skills, existing code) with their PRD IDs, and agree weights 1–5 with the user.
2. Knock out options that fail a hard requirement, with the reason. Read the adapters of the remaining candidates.
3. **Re-verify** every version, minimum-OS and support fact you will use by opening its source URL today. Record URL and "verified YYYY-MM-DD" in the Sources table. Facts you cannot re-verify are labelled Unverified and not scored.
4. Delegate scoring to `mobile:mobile-architect`: each cell has a score and a one-line justification tied to a requirement or source. Compute weighted totals.
5. Present the recommendation, the runner-up and the risks. The user decides. Record `docs/decisions/ADR-NNNN-technology-selection.md`; update `.mobile-framework/config` `platforms=` and `tracking/PROJECT-STATUS.md` Platforms only after the user agrees.

**design**
1. Check G1 (and G2 where UI drives architecture). Brownfield: read the baseline first; design must extend what exists.
2. Walk every area in `reference/architecture-checklist.md`. Each area gets a decision, "N/A — <reason>", or an open question with an owner.
3. Write `docs/architecture/OVERVIEW.md`, `TECHNICAL-STACK.md` and `DATA-FLOW.md` with Mermaid diagrams. Versions in TECHNICAL-STACK are exact for brownfield (lockfiles) and "proposed, verified YYYY-MM-DD at <URL>" for greenfield.
4. Write one ADR per significant decision (state management, persistence, offline sync, auth, navigation library, backend choice). Never edit an Accepted ADR; supersede it.
5. List dependencies the design needs as proposals. Adding them is a separate approved step (safety rule 6).
6. **Brownfield guard.** If the design requires moving modules, replacing a library, changing navigation or state architecture, or changing the storage format, stop and route it to `/mobile:migrate` (gate GM). Small additive decisions stay here.
7. Ask for **G3** per the gate format: docs and ADRs for the slice, what approval unlocks, risks, open questions. Record it in the decision log and set approved ADRs to Accepted.

**adr** writes one ADR from the template with options and consequences, status Proposed until the user approves. **review** compares docs with code read-only and reports drift; fixes go through `design` or `/mobile:migrate`.

## Agent delegation
- `mobile:mobile-architect`: matrix scoring, architecture design, ADR drafting, the G3 question.
- `mobile:backend-specialist`: backend need (custom, BaaS or none), API contracts, auth server side.
- `mobile:market-researcher`: external evidence for a selection question (SDK support, service limits).
- `mobile:security-reviewer`: review of the auth, storage and network design against MASVS before G3, for apps handling personal or sensitive data.
- `mobile:ios-specialist` / `mobile:android-specialist`: native integration feasibility.

## Artifacts
- `docs/architecture/TECH-SELECTION.md` (select).
- `docs/architecture/OVERVIEW.md`, `docs/architecture/TECHNICAL-STACK.md`, `docs/architecture/DATA-FLOW.md` (design).
- `docs/decisions/ADR-NNNN-<slug>.md`, numbered from the highest existing ADR.

## Validation
- Every stack choice traces to weighted requirements; every matrix cell has a justification.
- Every version or support fact has a URL and a verification date from this run; unverifiable facts are labelled Unverified and not scored.
- Every checklist area is decided, N/A with reason, or an open question with an owner.
- Tokens and credentials are designed into Keychain / Keystore-backed storage, never plain preferences.
- Docs and ADRs are consistent; brownfield docs match the code read.
- G3 recorded as approved, or outcome `NEEDS APPROVAL (G3)` (or `NEEDS APPROVAL (GM)` after routing to migrate).

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Specific to architecture: no default stack; no dependency added, removed or upgraded; no build, native or signing configuration changed; no restructuring of an existing app without an approved migration plan (GM); project scaffolding commands are proposed with exact commands and need approval.

## Documentation updates
- The artifacts above.
- `tracking/PROJECT-STATUS.md`: Platforms (after selection), decision log rows for the selection decision and G3.
- `tracking/CURRENT-FOCUS.md`: next action (first feature spec via `/mobile:feature`, or `/mobile:migrate`).

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include the matrix totals and decision (select), the areas covered and open questions (design), ADRs created with status, facts re-verified with URLs, items left Unverified, and the gate state.
