# ADR-0001: Plugin + project templates in one repository

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
The framework must be reused by many mobile apps, updated centrally, and keep each app's documentation and progress inside that app's own git repository.

## Problem
Where do shared behaviour (skills, agents, hooks) and per-project knowledge (docs, specs, tracking) live, and how does an update avoid destroying project data?

## Considered options
1. Template repository copied into every app.
2. Claude Code plugin only, generating project files ad hoc.
3. **Plugin + versioned project templates in the same repository.**

## Decision
Option 3. The repository is a Claude Code plugin (`.claude-plugin/plugin.json`), a marketplace for it (`.claude-plugin/marketplace.json`, `"source": "./"`), and the source of `templates/` that `/mobile:project-init` writes into an application repository.

## Rationale
- Plugins install and update centrally. Templates are versioned with the skills that use them.
- Project data lives in the app repository, so a plugin update never touches it.
- Both manifests pass `claude plugin validate --strict` (verified 2026-12-09).

## Consequences
- The project side needs its own safe update mechanism (ADR-0006).
- Template changes must be recorded in `CHANGELOG.md` because they affect existing projects.
