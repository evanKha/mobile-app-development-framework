# Claude Code capabilities relevant to this framework

Verified on **2026-12-09** against the official documentation at `https://code.claude.com/docs/en/` and against the locally installed CLI (`claude --version` → `2.1.327 (Claude Code)`).

Legend: **[V-doc]** verified in official docs · **[V-cli]** verified by running the CLI on this machine · **[UNVERIFIED]** not confirmed.

## 1. Plugins

| Fact | Status | Source |
|---|---|---|
| Manifest lives at `.claude-plugin/plugin.json`; every other component lives at the plugin root, not inside `.claude-plugin/`. | V-doc | plugins-reference (manifest reference) |
| `name` is the only required manifest field. It must be kebab-case with no spaces, `@`, `:` or path separators. | V-doc | manifest reference → `name` |
| Every component is namespaced under the plugin `name` (agent `reviewer` in plugin `deploy-tools` → `deploy-tools:reviewer`). | V-doc | manifest reference → `name` |
| Names starting with `claude-`, `anthropic-`, `cc-plugin-` are reserved (error). | V-doc | manifest reference → `name` |
| `version` is a free string (not checked against semver). Setting it pins users to it until it changes. | V-doc | manifest reference → `version` |
| Default component locations: `skills/<name>/SKILL.md`, `commands/*.md` (legacy), `agents/*.md`, `hooks/hooks.json`, `.mcp.json`, `.lsp.json`, `output-styles/`, `workflows/*.js`, `monitors/monitors.json`, `bin/`. | V-doc | manifest reference → Standard layout |
| `workflows/` is scanned for **`.js`** workflow files. A `workflows/` folder holding only `.md` files passes `claude plugin validate --strict` with no warning. | V-cli | test plugin in scratchpad, 2026-12-09 |
| A `CLAUDE.md` at the plugin root is **not** loaded as context, and `validate` warns about it. | V-doc | manifest reference → Standard layout |
| A top-level `bin/` makes claude.ai and Cowork refuse to install the plugin. | V-doc | manifest reference → Standard layout |
| Path variables: `${CLAUDE_PLUGIN_ROOT}` (installed version; changes on update; never write state there), `${CLAUDE_PLUGIN_DATA}` (persists across updates), `${CLAUDE_PROJECT_DIR}`. They are substituted inside skill, command and agent Markdown bodies. | V-doc | manifest reference → Environment variables |
| Those variables are **not** in the environment of commands Claude runs through the Bash tool. A skill must write the `${...}` reference in its body so it is substituted when the skill loads. | V-doc | manifest reference → Where each variable resolves |
| `claude plugin validate <path> [--strict]` is the authoritative check. `--strict` turns warnings into failures. | V-doc, V-cli | manifest reference → Validate the manifest |
| `claude --plugin-dir <path>` loads a plugin from disk for local testing. | V-doc | manifest reference (`--plugin-dir`) |
| `userConfig` lets a plugin prompt for values. `sensitive: true` values go to secure storage. | V-doc | manifest reference → User configuration |

## 2. Skills

| Fact | Status | Source |
|---|---|---|
| A skill is a `SKILL.md` in its own directory under `skills/`. | V-doc | components, skills |
| Plugin skill command name is `/<plugin>:<skill>`. | V-doc | skills → How a skill gets its command name |
| The docs say a frontmatter `name` replaces the last segment of the command name. `claude plugin validate` lists the skill by **directory name**. Because the two disagree, **this framework always makes the directory name equal to the intended command name** and never depends on the override. | V-doc + V-cli; override behaviour UNVERIFIED at runtime | components → Skills; validate output |
| Frontmatter fields: `name`, `description`, `when_to_use`, `argument-hint`, `arguments`, `disable-model-invocation`, `user-invocable`, `allowed-tools`, `disallowed-tools`, `model`, `effort`, `context` (`fork`), `agent`, `background`, `hooks`, `paths`, `shell`, plus informational `metadata`, `license`, `compatibility`. Unknown fields are ignored silently. | V-doc | skills → frontmatter |
| `description` + `when_to_use` are truncated at **1,536 characters** in the listing. | V-doc | skills |
| Keep `SKILL.md` **under 500 lines**. Move detail to supporting files referenced from `SKILL.md` (progressive disclosure). | V-doc | skills |
| After auto-compaction, each invoked skill keeps its first 5,000 tokens. | V-doc | skills |
| Substitutions: `$ARGUMENTS`, `$N`, named `$arg`, `${CLAUDE_SKILL_DIR}`, `${CLAUDE_SESSION_ID}`, `${CLAUDE_PROJECT_DIR}`. | V-doc | skills → String substitutions |
| `` !`cmd` `` injects command output before the skill is sent. **A failing command aborts the whole skill**, so append `|| true`. | V-doc | skills → Dynamic context injection |
| Commands (`commands/*.md`) are the legacy format. Skills are preferred for new work. | V-doc | components → Commands |

## 3. Subagents (plugin agents)

| Fact | Status | Source |
|---|---|---|
| Each `agents/*.md` file defines one agent. The frontmatter names it, and the body is its system prompt. | V-doc | components → Agents |
| Plugin agent name is `<plugin>:<name>`. It can be invoked explicitly with `@agent-<plugin>:<name>`. | V-doc | components → Agents |
| Fields **supported** in plugin agents: `name`, `description`, `model`, `effort`, `maxTurns`, `autoCompactWindow`, `tools`, `disallowedTools`, `skills`, `memory`, `background`, `omitClaudeMd`, `isolation` (`"worktree"` only), `color`, `experimental.cacheTtl`. | V-doc | components → Frontmatter fields in plugin agents |
| Fields **ignored** in plugin agents: `permissionMode`, `hooks`, `mcpServers`, `initialPrompt`. Safety that must always hold therefore cannot live in agent frontmatter. | V-doc | same |
| `name` may not contain `:`. Only `name` and `description` are required. | V-doc | sub-agents |
| `model` accepts `sonnet`, `opus`, `haiku`, `fable`, a full model ID, or `inherit`. | V-doc | sub-agents |
| `skills` preloads the full content of the listed skills into the agent at startup. It does not restrict which skills the agent can use. | V-doc | sub-agents → skills field |
| Subagents can spawn subagents up to 3 layers deep by default. | V-doc | sub-agents → Nested subagents |
| Claude decides to delegate from `description`. Combined custom-agent descriptions over 15,000 tokens trigger a startup warning. | V-doc | sub-agents → Delegation |

## 4. Hooks

| Fact | Status | Source |
|---|---|---|
| Plugin hooks live in `hooks/hooks.json` under a top-level `"hooks"` key. They register when the plugin loads and fire on every matching event, not only during the plugin's skills. | V-doc | components → Hooks |
| Relevant events: `SessionStart`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `Stop`, `SubagentStop`, `PreCompact`, `SessionEnd` (plus others). | V-doc | hooks → Hook events |
| Exit code `2` blocks on blocking events such as `PreToolUse`. Stderr is the reason. | V-doc | hooks → Exit codes |
| `PreToolUse` JSON: `hookSpecificOutput.permissionDecision` ∈ `allow`/`deny`/`ask`/`defer`, plus `permissionDecisionReason`. | V-doc | hooks |
| `SessionStart` may return `hookSpecificOutput.additionalContext`, which is inserted at session start. Values over 10,000 characters are saved to a file instead. | V-doc | hooks |
| Shell-form hook commands must quote `"${CLAUDE_PLUGIN_ROOT}"`. | V-doc | manifest reference → Quoting |

## 5. Project instructions and memory

| Fact | Status | Source |
|---|---|---|
| Project instructions: `./CLAUDE.md` or `./.claude/CLAUDE.md`. Target **under 200 lines**. | V-doc | memory |
| `@path` imports: relative to the importing file, recursive up to **4 hops**. Imports outside the working directory need a one-time approval. Imports reduce clutter but **not** context cost. | V-doc | memory → Import additional files |
| `.claude/rules/*.md` are discovered recursively. A rule with a `paths:` frontmatter loads only when matching files are touched. | V-doc | memory → Organize rules |
| **`AGENTS.md` is read only when there is no `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md`.** Creating a `CLAUDE.md` in a repository that relied on `AGENTS.md` silently stops `AGENTS.md` from loading unless the new `CLAUDE.md` imports it. | V-doc | memory → AGENTS.md |
| Auto memory is written by Claude, stored per repository on the user's machine, and loaded up to the first 200 lines / 25 KB of `MEMORY.md`. It is **not** shared through git. | V-doc | memory |

## 6. Distribution

| Fact | Status | Source |
|---|---|---|
| A marketplace is `.claude-plugin/marketplace.json` with required `name`, `owner.name` and `plugins[]`. | V-doc | marketplace-reference |
| A plugin entry with `"source": "./"` (marketplace root) is valid, so one repository can be both the marketplace and the plugin. | V-doc, V-cli | marketplace-reference; `validate` passed 2026-12-09 |
| Install flow: `claude plugin marketplace add <owner>/<repo>`, then `claude plugin install <plugin>@<marketplace>` (or `/plugin marketplace add` and `/plugin install` inside a session). | V-doc | marketplace-reference, manifest reference |
| When both `plugin.json` and the entry set `version`, `plugin.json` wins. | V-doc | marketplace-reference |

## 7. Not verified / limitations

- **Runtime invocation** of skills (`/mobile:<skill>`) was not executed end to end: the headless CLI on this machine returned an authentication-expired error on 2026-12-09. Structural validation passed. End-to-end invocation still needs to be checked by a signed-in user (see `docs/architecture/VALIDATION.md` when it exists).
- Exact behaviour of the frontmatter `name` override for plugin skills (see §2) is avoided by design rather than relied on.
