# Mobile App Development Framework — project rules

<!-- Managed by the mobile framework (version {{FRAMEWORK_VERSION}}). If you edit this file, `/mobile:update` will keep your version and write proposals next to it instead of overwriting. -->

## Source of truth
Git-tracked documentation in this repository is authoritative: `docs/`, `specs/`, `plans/`, `tracking/`. Conversation history and auto memory are supplementary. Persist every important decision, spec, status change, blocker and handoff in these files.

## Session read order
1. `tracking/CURRENT-FOCUS.md`
2. `tracking/PROJECT-STATUS.md`
3. `tracking/BLOCKERS.md`
4. `docs/architecture/OVERVIEW.md`, `docs/architecture/TECHNICAL-STACK.md`, and `docs/architecture/CODEBASE-MAP.md` when touching code
5. `docs/knowledge/LEARNINGS.md`: the sections relevant to the task (ACTIVE rows)
6. The spec and plan linked from CURRENT-FOCUS, and `specs/capabilities/<domain>/spec.md` for the capabilities it changes
7. The newest file in `tracking/sessions/`

## Working rules
- Work only on tasks that are `READY` or `IN_PROGRESS`. Feature and bug work needs an approved spec first.
- Task states: `BACKLOG → READY → IN_PROGRESS → REVIEW → TESTING → DONE`, plus `BLOCKED`, `CANCELLED`. `DONE` requires evidence for every acceptance criterion.
- Before ending significant work, update `tracking/CURRENT-FOCUS.md` and add a session file (`/mobile:handoff`).
- Record significant technical decisions as ADRs in `docs/decisions/`.
- `specs/capabilities/` describes how the app behaves today. Change it only through a feature or bug "Capability changes" delta, merged when the work is done (`/mobile:feature` step 9, `/mobile:bugfix`).
- Keep project knowledge current: build, test and lint commands in `CLAUDE.md` "Project facts"; modules in `docs/architecture/CODEBASE-MAP.md`; shipped features in `docs/features/FEATURE-INVENTORY.md`; hard-won facts in `docs/knowledge/LEARNINGS.md`.
- Preserve the existing architecture. Migrations need an approved plan.

## Requires explicit approval in chat (one approval per action)
- Store uploads or submissions (TestFlight external, App Store, any Google Play track), production rollout.
- Any change to signing material, signing configuration, bundle identifier or application ID.
- Dependency additions, removals or upgrades.
- Destructive commands, pushing, publishing, releases.
- Overwriting or deleting existing files.

## Never
- Commit or write secrets anywhere. Refer to them by name only.
- Claim tests, builds or audits passed without running them. Use PASSED / FAILED / PARTIAL / NOT RUN.
- Invent market data, store policies, API behaviour or performance numbers. Cite sources with dates.
