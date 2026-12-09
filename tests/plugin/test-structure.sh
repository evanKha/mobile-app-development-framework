#!/usr/bin/env bash
# Structural validation of the plugin (wraps scripts/validate.sh).
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
args=""; [ -n "${MOBILE_FW_NO_CLAUDE:-}" ] && args="--no-claude"
out="$("$ROOT/scripts/validate.sh" $args 2>&1)"; rc=$?
printf '%s\n' "$out" | grep -vE '^PASSED' | sed 's/^/  /'
assert_eq "$rc" 0 "scripts/validate.sh"
for d in agents skills shared templates workflows; do [ -d "$ROOT/$d" ] && ok "dir $d" || nok "dir $d"; done
finish
