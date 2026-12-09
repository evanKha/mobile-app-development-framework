#!/usr/bin/env bash
# status.sh and the SessionStart context hook.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
mk_tmp
P="$TMPD/app"; cp -R "$FIXTURES/react-native-app" "$P"
"$ROOT/scripts/status.sh" --target "$P" >/dev/null 2>&1; assert_eq "$?" 2 "status: uninitialised → exit 2"
CLAUDE_PROJECT_DIR="$P" out="$("$ROOT/scripts/hooks/session-context.sh")"; assert_eq "$out" "" "session hook silent when not initialised"

"$ROOT/scripts/init.sh" --target "$P" --mode brownfield --apply >/dev/null
printf '| TASK-001 | A | P1 | IN_PROGRESS | none | none |\n| TASK-002 | B | P2 | BLOCKED | none | none |\n| TASK-003 | C | P2 | DONE | none | none |\n' >> "$P/tracking/BACKLOG.md"
printf '| BLK-001 | TASK-002 | waiting for API key | team | 2026-12-09 | OPEN | |\n' >> "$P/tracking/BLOCKERS.md"
out="$("$ROOT/scripts/status.sh" --target "$P")"
assert_contains "$out" "IN_PROGRESS=1" "status counts IN_PROGRESS"
assert_contains "$out" "BLOCKED=1" "status counts BLOCKED"
assert_contains "$out" "DONE=1" "status counts DONE"
assert_contains "$out" "Open blockers:  1" "status counts open blockers"
assert_contains "$out" "Baseline audit of the existing app" "status shows current task"
out="$(CLAUDE_PROJECT_DIR="$P" "$ROOT/scripts/hooks/session-context.sh")"
assert_contains "$out" "Current task: Baseline audit" "session hook shows current task"
assert_contains "$out" "Open blockers: 1" "session hook shows blockers"
finish
