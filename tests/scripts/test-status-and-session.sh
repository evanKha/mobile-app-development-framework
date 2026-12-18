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
assert_contains "$out" "Phase: Initialisation" "session hook shows phase"
assert_not_contains "$out" "Feature step:" "session hook hides empty feature step"
sed -i.bak 's/^- \*\*Feature step:\*\*.*/- **Feature step:** FEAT-003 step 6\/9/' "$P/tracking/CURRENT-FOCUS.md"
out="$(CLAUDE_PROJECT_DIR="$P" "$ROOT/scripts/hooks/session-context.sh")"
assert_contains "$out" "Feature step: FEAT-003 step 6/9" "session hook shows feature step"

# Knowledge scaffold
[ -f "$P/docs/knowledge/LEARNINGS.md" ] && ok "init creates docs/knowledge/LEARNINGS.md" || nok "init creates docs/knowledge/LEARNINGS.md"
assert_contains "$(cat "$P/.claude/rules/mobile-framework.md")" "docs/knowledge/LEARNINGS.md" "rules read order includes LEARNINGS"

# Milestones, spec tasks and knowledge gaps (fresh project in git)
Q="$TMPD/app2"; cp -R "$FIXTURES/react-native-app" "$Q"
"$ROOT/scripts/init.sh" --target "$Q" --mode brownfield --apply >/dev/null
printf '| TASK-001 | A | P1 | DONE | FEAT-001 | none |\n| TASK-002 | B | P2 | READY | FEAT-001 | none |\n| TASK-003 | C | P2 | IN_PROGRESS | FEAT-002 | none |\n' >> "$Q/tracking/BACKLOG.md"
printf '| M-01 | MVP | FEAT-001, FEAT-002 | 2027-01-15 | ACTIVE | G5 |\n' >> "$Q/tracking/MILESTONES.md"
mkdir -p "$Q/specs/features/FEAT-001-login"
printf '### TASK-001: A\n- **Status:** DONE\n\n### TASK-002: B\n- **Status:** REVIEW\n\n### TASK-004: D\n- **Status:** READY\n' > "$Q/specs/features/FEAT-001-login/tasks.md"
out="$("$ROOT/scripts/status.sh" --target "$Q")"
assert_contains "$out" "READY=2" "spec-only task counted"
assert_contains "$out" "Not in BACKLOG: TASK-004" "spec-only task reported"
assert_contains "$out" "State mismatch: TASK-002 (BACKLOG READY, tasks.md REVIEW)" "state mismatch reported"
assert_contains "$out" "M-01 MVP [ACTIVE] target 2027-01-15: 2 feature(s), tasks 1/4 done (25%)" "milestone progress"
assert_contains "$out" "CODEBASE-MAP.md: missing" "missing codebase map reported"
assert_contains "$out" "FEATURE-INVENTORY.md: missing (1 task(s) DONE)" "missing inventory reported"
assert_contains "$out" "build or test command not recorded" "empty project facts reported"

# Stale technical stack: doc committed before a manifest change
if command -v git >/dev/null 2>&1; then
  G() { git -C "$Q" -c user.email=t@example.com -c user.name=t "$@" >/dev/null 2>&1; }
  mkdir -p "$Q/docs/architecture"; printf '# Stack\n' > "$Q/docs/architecture/TECHNICAL-STACK.md"
  G init; G add -A; GIT_COMMITTER_DATE=2026-10-01T12:00:00 G commit -m base --date=2026-10-01T12:00:00
  printf '{"name":"x","dependencies":{"react-native":"0.89.0"}}\n' > "$Q/package.json"
  G add -A; GIT_COMMITTER_DATE=2026-11-01T12:00:00 G commit -m bump --date=2026-11-01T12:00:00
  out="$("$ROOT/scripts/status.sh" --target "$Q")"
  assert_contains "$out" "TECHNICAL-STACK.md: possibly stale (last commit 2026-10-01; build manifests changed 2026-11-01)" "stale technical stack reported"
fi
finish
