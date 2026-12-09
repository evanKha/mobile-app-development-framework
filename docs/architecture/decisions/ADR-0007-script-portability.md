# ADR-0007: Script portability

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
Developers run macOS (bash 3.2 at `/bin/bash`) and Linux CI. Extra dependencies raise adoption cost. `shellcheck` is not installed on the reference machine.

## Decision
- Scripts use `#!/usr/bin/env bash` and `set -euo pipefail`, and avoid bash ≥4 features (associative arrays, `mapfile`, `${var,,}`).
- Required tools: POSIX utilities, `git` (optional for some checks), `shasum` or `sha256sum`. `jq` is used when present, with a plain-text fallback.
- Every script is safe by default: no destructive default, dry-run where it writes, quoted paths, refuses to run outside the target directory.
- Validation runs `bash -n` on every script. `shellcheck` runs when available, and its absence is reported, not hidden.

## Consequences
- Some parsing (JSON, YAML) is deliberately shallow. Deep analysis is left to Claude inside skills.
