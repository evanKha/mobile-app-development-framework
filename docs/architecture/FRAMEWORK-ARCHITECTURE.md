# Framework architecture

Status: **Phase 1 design, 2026-12-09.** Components marked *planned* do not exist yet. See [IMPLEMENTATION-STATUS.md](../../IMPLEMENTATION-STATUS.md).

## 1. Layers

```mermaid
flowchart TB
  subgraph L1["Layer 1 — Lifecycle workflows (workflows/)"]
    W["new-app · existing-app · idea-to-mvp · new-feature · bug-fix · modernization · app-testing · app-release · app-maintenance"]
  end
  subgraph L2["Layer 2 — Skills (skills/) — invoked as /mobile:&lt;skill&gt;"]
    S["19 command skills + 8 capability skills"]
  end
  subgraph L3["Layer 3 — Agents (agents/)"]
    A["12 specialists, each with explicit allowed / restricted actions"]
  end
  subgraph L4["Layer 4 — Platform adapters (platforms/)"]
    P["capacitor · react-native · ios-native (Tier 1) · flutter · android-native (Tier 2)"]
  end
  subgraph L5["Layer 5 — Project knowledge (in the APP repo, from templates/)"]
    K["docs/ · specs/ · plans/ · tracking/ · CHANGELOG.md · .mobile-framework/"]
  end
  SH["shared/ — protocols referenced by every skill and agent"]
  HK["hooks/ + scripts/hooks/ — enforcement of approval gates"]
  L1 --> L2 --> L3
  L2 --> L4
  L2 --> L5
  L3 --> L5
  SH -.-> L2 & L3
  HK -.-> L2 & L3
```

**Dependency rule:** arrows point one way. Workflows reference skills, skills delegate to agents and read adapters, and everything reads or writes project knowledge. Platform adapters never reference skills. `shared/` references nothing.

## 2. Repository layout (target)

| Path | Purpose |
|---|---|
| `.claude-plugin/plugin.json` | Plugin manifest (`name: mobile`) |
| `.claude-plugin/marketplace.json` | Marketplace that serves this repo as the plugin |
| `skills/<command>/SKILL.md` | Skills. Long detail goes in `skills/<command>/reference/*.md` |
| `agents/*.md` | 12 specialist agents |
| `hooks/hooks.json` | `PreToolUse` guard, `SessionStart` continuity pointer |
| `shared/*.md` | Single source for cross-cutting protocols (approval gates, evidence and verification, documentation duties, task states, completion report, research rules) |
| `platforms/<id>/` | Platform adapters (ADR-0005) |
| `workflows/*.md` | Lifecycle definitions: entry/exit criteria, artifacts, gates, failure handling |
| `templates/` | Files copied into application repositories at init |
| `scripts/` | `init.sh`, `detect-platform.sh`, `validate.sh`, `validate-docs.sh`, `update.sh`, `status.sh`, `validate-specs.sh`, `spec-archive.sh`, `next-id.sh`, `profile.sh`, `hooks/guard.sh` |
| `tests/` | Structural tests, script tests, 6 fixtures |
| `docs/` | Framework documentation (this folder) |
| `examples/` | Illustrative greenfield and brownfield projects (synthetic data) |

There is no `CLAUDE.md` at the repository root (it would not load for plugin users, and `validate` warns about it) and no `bin/` (ADR-0001, capabilities doc §1).

## 3. Framework data vs project data

| Owned by the framework (updated by plugin updates) | Owned by the project (never overwritten) |
|---|---|
| skills, agents, hooks, shared, platforms, workflows, templates, scripts | Everything init generated after the user filled it in: PRD, specs, ADRs, tracking, audit reports |
| `.claude/rules/mobile-framework.md` in the app (managed via checksum, ADR-0006) | `CLAUDE.md`, `AGENTS.md` and other pre-existing files |

## 4. Initialisation flow

```mermaid
flowchart TD
  start["/mobile:project-init"] --> detect["scripts/detect-platform.sh (read-only)"]
  detect --> mode{"Existing app source?"}
  mode -- no --> green["Greenfield: discovery → research → product definition → tech selection → design → architecture → planning"]
  mode -- yes --> brown["Brownfield: repository discovery → stack detection → baseline audit → feature inventory → baseline validation (no fixes)"]
  green --> scaffold
  brown --> scaffold
  scaffold["scripts/init.sh --dry-run → show plan → approval → init.sh --apply (create-only, never overwrite)"] --> report["Report: created / skipped / conflicts"]
```

`init.sh` is **create-only**. An existing file is skipped and reported. Conflicts that need a merge are written as `*.proposed` files and listed for the user.

## 5. Approval gates

Defined once in `shared/approval-gates.md` and referenced everywhere:

| Gate | Passes when |
|---|---|
| G1 Product | PRD and MVP scope approved by the user |
| G2 Design | User flows and UI specs approved |
| G3 Architecture | Architecture overview and ADRs approved |
| G4 Implementation complete | All tasks in scope DONE with evidence |
| G5 QA | Critical tests executed and passing, no open blockers |
| G6 Release readiness | Versioning, signing readiness, privacy declarations, metadata and artifacts verified |
| G7 Store submission | User explicitly confirms the submission in chat |
| G8 Production rollout | Monitoring and rollback plan exist, and the user confirms |

Gates G7 and G8 are also backed by the `PreToolUse` guard (ADR-0004).

## 6. Task states

`BACKLOG → READY → IN_PROGRESS → REVIEW → TESTING → DONE`, plus `BLOCKED` and `CANCELLED`. A task reaches `DONE` only when every acceptance criterion has recorded evidence (command run plus its result, or a reviewed artifact).
