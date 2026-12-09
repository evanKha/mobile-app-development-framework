# ADR-0003: Inject framework rules via `.claude/rules/`, never overwrite CLAUDE.md

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
Brownfield initialisation must not overwrite `CLAUDE.md`. Verified facts (memory docs, 2026-12-09):
- `.claude/rules/*.md` without a `paths:` field load every session.
- `AGENTS.md` is read **only when no `CLAUDE.md` exists**. Creating a `CLAUDE.md` silently disables an existing `AGENTS.md` unless the new file imports it.
- `CLAUDE.md` should stay under 200 lines.

## Decision
- The always-on framework rules (session read order, approval gates, doc-update duties) go to `.claude/rules/mobile-framework.md`, which the framework owns.
- If `CLAUDE.md` (or `.claude/CLAUDE.md`) exists, it is left untouched. Init only **proposes** an optional pointer line and applies it after approval.
- If no `CLAUDE.md` exists, init creates a short one from the template. If `AGENTS.md` exists, the new `CLAUDE.md` starts with `@AGENTS.md`.
- If `.claude/rules/mobile-framework.md` already exists and differs from the template, it is treated as customised (ADR-0006).

## Consequences
- Existing project instructions keep their meaning and position.
- The framework's rules are isolated in one file it can update safely.
