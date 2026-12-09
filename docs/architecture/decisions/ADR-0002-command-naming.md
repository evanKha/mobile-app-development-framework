# ADR-0002: Command naming — plugin `mobile`, directory = command

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
Plugin skills are invoked as `/<plugin>:<skill>`. The user chose the short namespace `/mobile:`. The original structure has 22 descriptively named skill directories, but the command list uses short names (`idea`, `prd`, `architect`, ...).

## Problem
The docs say a frontmatter `name` replaces the last segment of a plugin skill's command name, but `claude plugin validate` lists plugin skills by directory name. Runtime behaviour could not be tested on 2026-12-09 (CLI auth expired).

## Considered options
1. Keep descriptive directories and rely on `name:` to expose short commands.
2. Add `commands/*.md` wrappers that call the skills.
3. **Name each command skill's directory exactly as the command. Keep capability skills under descriptive names.**

## Decision
Option 3. The plugin `name` is `mobile`. Each command skill sets `name` equal to its directory, so both mechanisms agree. The mapping is in `docs/research/technical-decisions.md`.

## Rationale
- No dependence on unverified behaviour.
- Commands are the legacy format, so option 2 was rejected.
- A single source per command means no duplication.

## Consequences
- Some original skill names (e.g. `idea-validation`) become commands (`idea`). The mapping table documents this.
- Renaming a command later is a breaking change (MAJOR version).
