# Plugin architecture research

How the requirements map onto **verified** Claude Code mechanisms. Each claim about Claude Code links back to [claude-code-capabilities.md](claude-code-capabilities.md) (verified 2026-12-09). Decisions are recorded as ADRs in [`docs/architecture/decisions/`](../architecture/decisions/).

## 1. Requirement → mechanism

| Requirement | Mechanism chosen | Why (verified basis) |
|---|---|---|
| Reusable across many projects, updated centrally | One Claude Code **plugin** distributed from a marketplace in this repo | Plugins are installed once per user/project scope and versioned. One repo can be both marketplace and plugin (`"source": "./"`). |
| Command namespace `/mobile:<command>` | Plugin `name: "mobile"`. Each user-facing command is a **skill whose directory name equals the command** | Plugin skills are `/<plugin>:<dir>`. The `name` override is avoided (ADR-0002). |
| Specialist roles with boundaries | 12 plugin **agents** in `agents/` | Agents have their own context and tool restrictions (`tools`, `disallowedTools`). |
| Hard safety rules (no store submit, no signing changes, no secret commits) | Plugin **hooks** (`PreToolUse` on `Bash`/`Write`/`Edit`) plus explicit instructions | Agent frontmatter cannot carry hooks (ignored in plugin agents). Hooks are the only enforcement point. |
| Platform knowledge loaded only when relevant | `platforms/<platform>/*.md` reference files, read by skills **after** detection | Progressive disclosure: `SKILL.md` stays under 500 lines and references files on demand. |
| Shared instructions not duplicated | `shared/*.md` (protocols: approval gates, evidence rules, doc-update rules, report format), referenced as `${CLAUDE_PLUGIN_ROOT}/shared/...` | `${CLAUDE_PLUGIN_ROOT}` is substituted in skill and agent bodies. |
| Project docs as source of truth | Project-side tree (`docs/`, `specs/`, `plans/`, `tracking/`) generated from `templates/` into the **application repo** | Auto memory is per machine and not in git, so it cannot be the source of truth. |
| Session continuity | `tracking/CURRENT-FOCUS.md` and `tracking/sessions/`, plus a read order defined in the project instructions file and a `SessionStart` hook that points to them | A `SessionStart` hook can add context at session start. |
| Brownfield must not overwrite `CLAUDE.md` | Framework instructions go to **`.claude/rules/mobile-framework.md`** (always loaded, no `paths:`). `CLAUDE.md` is created only if absent; if `AGENTS.md` exists, the new `CLAUDE.md` imports `@AGENTS.md` | `.claude/rules/` loads every session. Creating `CLAUDE.md` would otherwise stop `AGENTS.md` loading. |
| Framework version separate from app version | `VERSION` + `plugin.json` `version` for the framework. The project records the framework version it was initialised with in `.mobile-framework/manifest.json`. | Separate files, separate lifecycles. |
| Safe update of project files | `scripts/update.sh`: three-way comparison using template checksums recorded at init (unchanged → may update; customised → never overwritten, proposal written to `.mobile-framework/updates/`); backups under `.mobile-framework/backups/<timestamp>/` | Plugin updates replace plugin files only. Project files need their own mechanism. |
| Self-testing | `scripts/validate.sh` wraps `claude plugin validate --strict` + repo checks (frontmatter, required sections, links, shell syntax); `tests/` fixtures for 6 project types | `validate` is the authoritative manifest check. The rest is plain shell. |

## 2. Rejected alternatives

| Alternative | Rejected because |
|---|---|
| Template repository only (clone per project) | Skills/agents get copied into each app and drift. No central update. |
| `commands/` directory for the 18 commands | Legacy format per docs. Skills support supporting files and auto-invocation. |
| Relying on frontmatter `name` to rename skills | The documented behaviour and the validator listing disagree. Not verified at runtime. |
| Putting framework rules in the project `CLAUDE.md` | Violates "never overwrite CLAUDE.md" in brownfield. CLAUDE.md should stay under 200 lines. |
| Encoding safety in agent `permissionMode`/`hooks` | Ignored for plugin agents. |
| A top-level `bin/` for scripts | Blocks claude.ai/Cowork installs. Scripts live in `scripts/` and are called by path. |
| Model-specific instructions | Must stay model-independent. Agents use `model: inherit` unless justified. |

## 3. Open points to verify later

1. End-to-end runtime invocation of `/mobile:*` skills (blocked on 2026-12-09 by expired CLI auth on this machine).
2. Whether a `SessionStart` hook from a plugin should inject continuity context automatically, or only print a pointer. The choice is a context-cost trade-off, decided in Phase 2.
