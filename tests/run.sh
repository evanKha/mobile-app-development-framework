#!/usr/bin/env bash
# Run every test file. Usage: tests/run.sh [--no-claude]
# Set MOBILE_FW_NO_CLAUDE=1 (or pass --no-claude) where the claude CLI is unavailable (e.g. CI).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
[ "${1:-}" = "--no-claude" ] && export MOBILE_FW_NO_CLAUDE=1
failed=0; total=0
for t in "$ROOT"/tests/plugin/*.sh "$ROOT"/tests/scripts/*.sh; do
  total=$((total + 1))
  printf '\n▶ %s\n' "${t#$ROOT/}"
  if bash "$t"; then :; else failed=$((failed + 1)); fi
done
printf '\n%d test file(s), %d failed\n' "$total" "$failed"
[ "$failed" -eq 0 ]
