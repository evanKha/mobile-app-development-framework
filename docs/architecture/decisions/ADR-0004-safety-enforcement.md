# ADR-0004: Safety enforcement — approval gates plus PreToolUse hooks

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
The framework must never submit to stores, deploy to production, change production signing, commit secrets, or run destructive operations without explicit approval. Plugin agents ignore `permissionMode` and `hooks` frontmatter (verified 2026-12-09).

## Decision
Two layers:
1. **Instruction layer:** every skill that reaches an irreversible step stops at a named approval gate (`shared/approval-gates.md`) and asks the user.
2. **Enforcement layer:** a plugin `PreToolUse` hook (`hooks/hooks.json` → `scripts/hooks/guard.sh`) returns `permissionDecision: "ask"` for high-risk Bash commands (store upload tools such as `xcrun altool`, `iTMSTransporter` and the fastlane upload actions, `git push`, recursive deletes, keystore/certificate operations; the exact list lives in the guard script and its tests) and for writes to signing/secret files.

## Rationale
- Hooks are the only enforcement point a plugin controls.
- `ask` keeps the human in the loop without blocking legitimate work. The hook never auto-allows.

## Consequences
- The hook script must be fast, dependency-free (ADR-0007) and covered by tests.
- Pattern lists can miss novel commands. The instruction layer remains required, and the limitation is documented.
