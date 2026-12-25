# Project knowledge layout

Created in the **application repository** by `/mobile:project-init`. Git-tracked project documentation is the source of truth. Conversation history and Claude auto memory are supplementary only.

```
<app repo>/
├── CLAUDE.md                     # created only if absent; short; imports AGENTS.md if present
├── .claude/rules/mobile-framework.md   # framework-managed rules (always loaded)
├── .claude/rules/project.md      # project-owned context and rules per area (always loaded; never updated by the framework)
├── .mobile-framework/            # framework bookkeeping: config, managed-files.tsv, backups, proposals
├── docs/
│   ├── product/                  # VISION, IDEA-BRIEF, MARKET-RESEARCH, PRD, MVP, reviews/
│   ├── architecture/             # OVERVIEW, TECHNICAL-STACK, CODEBASE-MAP, DATA-FLOW, API-CONTRACTS, DATABASE
│   ├── design/                   # USER-FLOWS, NAVIGATION, DESIGN-SYSTEM, ui-specifications/FEAT-NNN-<screen>.md
│   ├── audit/                    # BASELINE, DEPENDENCIES, TECHNICAL-DEBT, SECURITY (brownfield)
│   ├── features/                 # FEATURE-INVENTORY (brownfield baseline; both modes after each shipped feature)
│   ├── quality/                  # TEST-STRATEGY, test-reports/, code-reviews/, performance/
│   ├── release/                  # RELEASE-PLAN-<version>, IOS-CHECKLIST, ANDROID-CHECKLIST, STORE-LISTING, PRIVACY-DECLARATIONS, RELEASE-HISTORY, ROLLBACK-PLAN
│   ├── operations/               # monitoring/, incidents/INC-NNN-*, maintenance/
│   ├── decisions/                # ADR-NNNN-*.md
│   └── knowledge/                # LEARNINGS (build, tests, platform quirks, recurring root causes)
├── specs/
│   ├── capabilities/<domain>/spec.md  # living specs: how the app behaves today (REQ-<DOMAIN>-NNN + scenarios)
│   ├── features/FEAT-NNN-<slug>/ # requirements (with Capability changes delta), technical-design, acceptance-criteria, tasks
│   ├── bugs/BUG-NNN-<slug>.md
│   └── technical/                # cross-cutting technical specs
├── plans/
│   ├── roadmap/ROADMAP.md
│   └── implementation/PLAN-NNN-<slug>.md   # migrations: PLAN-NNN-migrate-<slug>.md
├── tracking/
│   ├── PROJECT-STATUS.md  CURRENT-FOCUS.md  BACKLOG.md
│   ├── focus/<handle>.md         # team mode only: one focus file per person (team-workflow.md)
│   ├── MILESTONES.md  BLOCKERS.md  RELEASE-STATUS.md
│   └── sessions/YYYY-MM-DD-<topic>.md
└── CHANGELOG.md
```

## Session read order
At the start of a session, read in this order and stop when you have enough context for the task:
1. `CLAUDE.md`, `.claude/rules/mobile-framework.md` and `.claude/rules/project.md` (loaded automatically). Apply the section of `project.md` that matches the work (Specs, Tasks, Code, Tests, Review, Release, Documentation) on top of the framework rules; it may add or tighten, never remove a gate, safety rule or evidence requirement
2. `tracking/CURRENT-FOCUS.md`, or in team mode (`tracking/focus/` exists) your `tracking/focus/<handle>.md` ([team-workflow.md](team-workflow.md))
3. `tracking/PROJECT-STATUS.md`
4. `tracking/BLOCKERS.md`
5. `docs/architecture/OVERVIEW.md` and `docs/architecture/TECHNICAL-STACK.md` (and `CODEBASE-MAP.md` when touching code)
6. `docs/knowledge/LEARNINGS.md`, sections relevant to the task
7. The spec and plan referenced by the current focus, and `specs/capabilities/<domain>/spec.md` for the capabilities it changes
8. The latest file in `tracking/sessions/`

## Document templates
Templates for every document live in the plugin under `${CLAUDE_PLUGIN_ROOT}/templates/`. If `.mobile-framework/config` has `preset=<dir>` (relative paths are from the project root; `MOBILE_FW_PRESET` overrides it) and `<dir>/templates/<same path>` exists, use the preset's file instead. Copy the template structure and fill it. Delete guidance comments (`<!-- … -->`) once a section is filled. Keep sections that do not apply, with "N/A — <reason>".

## Project rules
`.claude/rules/project.md` is created once by `/mobile:project-init` and then belongs to the project: `/mobile:update` never changes it (policy "seed"). It holds a Context section and rules per area. Skills read the matching section in their step that loads context, and the completion report names any project rule that changed what they did. A project rule that would remove or weaken an approval gate, a safety rule or the evidence requirement is ignored, and the skill says so.

## Working in a team
See [team-workflow.md](team-workflow.md): team mode, per-person focus files, task Owner, `scripts/next-id.sh` for IDs on parallel branches, renumbering, and merge conflicts in `tracking/` and `specs/capabilities/`.
