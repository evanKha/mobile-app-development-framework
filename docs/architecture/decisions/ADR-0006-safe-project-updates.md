# ADR-0006: Safe updates of framework-managed project files

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
A plugin update replaces plugin files only. Files that init wrote into an application repository (rules file, templates of tracking files) may later be customised by the team and must never be silently overwritten.

## Decision
- At init, `.mobile-framework/manifest.json` records the framework version and, for each file the framework created, its template id and SHA-256 at creation time.
- `scripts/update.sh` classifies each managed file:
  - **unchanged** (current hash = recorded hash): eligible for update.
  - **customised** (hash differs): never overwritten. The new template is written to `.mobile-framework/updates/<version>/<path>.proposed` for manual merge.
  - **missing**: reported, never recreated silently.
- Default mode is **dry-run**. `--apply` requires explicit consent, backs up to `.mobile-framework/backups/<UTC timestamp>/` first, and `--rollback <timestamp>` restores.
- Project content files (PRD, specs, tracking entries, ADRs) are **never** managed by update. Only framework-owned scaffolding is.

## Consequences
- Requires `shasum`/`sha256sum` (present on macOS and Linux).
- The manifest must be committed in the app repository.
