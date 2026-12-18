#!/usr/bin/env bash
# ADR-0009: next-id.sh, team mode (focus files, owners, duplicate IDs) and project-owned rules.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
mk_tmp
N="$ROOT/scripts/next-id.sh"
P="$TMPD/app"; cp -R "$FIXTURES/react-native-app" "$P"
"$ROOT/scripts/init.sh" --target "$P" --mode brownfield --apply >/dev/null
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
g() { git -C "$P" "$@"; }

# ---------- next-id.sh ----------
assert_eq "$("$N" --target "$P" FEAT 2>/dev/null)" "FEAT-001" "no IDs yet → FEAT-001"
assert_eq "$("$N" --target "$P" ADR 2>/dev/null)" "ADR-0001" "ADR width 4"
assert_eq "$("$N" --target "$P" M 2>/dev/null)" "M-01" "milestone width 2"
mkdir -p "$P/specs/features/FEAT-002-login"
printf '# FEAT-002\n### TASK-004: a\nREQ-AUTH-003 and URL-090 L-002\n' > "$P/specs/features/FEAT-002-login/tasks.md"
assert_eq "$("$N" --target "$P" FEAT 2>/dev/null)" "FEAT-003" "working tree scanned"
assert_eq "$("$N" --target "$P" REQ-AUTH 2>/dev/null)" "REQ-AUTH-004" "requirement IDs per domain"
assert_eq "$("$N" --target "$P" L 2>/dev/null)" "L-003" "L-NNN not confused with URL-NNN"
"$N" --target "$P" WHAT >/dev/null 2>&1; assert_eq "$?" 1 "unknown kind → exit 1"

g init -q; g add -A; g commit -qm base
g checkout -qb feature/other
mkdir -p "$P/specs/features/FEAT-009-pay"
printf '### TASK-020: pay\n' > "$P/specs/features/FEAT-009-pay/tasks.md"
g add -A; g commit -qm other
g checkout -q -
[ ! -d "$P/specs/features/FEAT-009-pay" ] && ok "other branch not checked out" || nok "other branch not checked out"
assert_eq "$("$N" --target "$P" FEAT 2>/dev/null)" "FEAT-010" "folder name on another branch counted"
assert_eq "$("$N" --target "$P" TASK 2>/dev/null)" "TASK-021" "content on another branch counted"
g update-ref refs/remotes/origin/far "$(g rev-parse feature/other)"
g branch -qD feature/other
assert_eq "$("$N" --target "$P" FEAT 2>/dev/null)" "FEAT-010" "remote-tracking branch counted"
assert_contains "$("$N" --target "$P" FEAT 2>&1 >/dev/null)" "branch(es)" "scan summary on stderr"
before="$(tree_sums "$P")"; "$N" --target "$P" TASK >/dev/null 2>&1
assert_eq "$(tree_sums "$P")" "$before" "next-id writes nothing"

# ---------- Duplicate IDs from parallel branches ----------
mkdir -p "$P/specs/features/FEAT-002-other" "$P/specs/bugs"
cp "$P/specs/features/FEAT-002-login/tasks.md" "$P/specs/features/FEAT-002-other/tasks.md"
cp "$ROOT/templates/specification/BUG.md" "$P/specs/bugs/BUG-003-a.md"
cp "$ROOT/templates/specification/BUG.md" "$P/specs/bugs/BUG-003-b.md"
out="$("$ROOT/scripts/validate-specs.sh" --target "$P" 2>&1)"
assert_contains "$out" "ID used by more than one folder" "duplicate FEAT folder reported"
assert_contains "$out" "TASK-004 is defined in more than one feature" "duplicate TASK reported"
assert_contains "$out" "BUG-003" "duplicate BUG file reported"
assert_contains "$out" "team-workflow.md" "renumber guidance named"
rm -rf "${P:?}/specs/features/FEAT-002-other" "${P:?}/specs/bugs"

# ---------- Team mode ----------
out="$(CLAUDE_PROJECT_DIR="$P" "$ROOT/scripts/hooks/session-context.sh")"
assert_not_contains "$out" "Team mode" "solo by default"
mkdir -p "$P/tracking/focus"
out="$(CLAUDE_PROJECT_DIR="$P" MOBILE_FW_USER="Kha Pham" "$ROOT/scripts/hooks/session-context.sh")"
assert_contains "$out" "create tracking/focus/kha-pham.md" "hook asks for missing focus file (handle slugified)"
sed 's/^- \*\*Current task:\*\*.*/- **Current task:** TASK-004 login/; s/^- \*\*State:\*\*.*/- **State:** IN_PROGRESS/' "$P/tracking/CURRENT-FOCUS.md" > "$P/tracking/focus/kha-pham.md"
sed 's/^- \*\*Current task:\*\*.*/- **Current task:** TASK-020 pay/; s/^- \*\*State:\*\*.*/- **State:** REVIEW/' "$P/tracking/CURRENT-FOCUS.md" > "$P/tracking/focus/an.md"
out="$(CLAUDE_PROJECT_DIR="$P" MOBILE_FW_USER="Kha Pham" "$ROOT/scripts/hooks/session-context.sh")"
assert_contains "$out" "your focus file is tracking/focus/kha-pham.md" "hook names own focus file"
assert_contains "$out" "Current task: TASK-004 login" "hook shows own task"
assert_contains "$out" "Teammate an: TASK-020 pay — REVIEW" "hook lists teammates"
assert_contains "$out" "read tracking/focus/kha-pham.md" "hook read instruction points at own file"
out="$(MOBILE_FW_USER=an "$ROOT/scripts/status.sh" --target "$P")"
assert_contains "$out" "Team focus:" "status lists team"
assert_contains "$out" "kha-pham" "status lists each person"
assert_contains "$out" "Your focus file: tracking/focus/an.md" "status names own file"
assert_contains "$out" "Current task:   TASK-020 pay" "status uses own focus"

printf '### TASK-004: a\n- **Status:** IN_PROGRESS\n- **Owner:** —\n' > "$P/specs/features/FEAT-002-login/tasks.md"
out="$("$ROOT/scripts/validate-specs.sh" --target "$P" FEAT-002 2>&1)"
assert_contains "$out" "TASK-004 is IN_PROGRESS without an Owner (team mode)" "owner required in team mode"
printf '### TASK-004: a\n- **Status:** IN_PROGRESS\n- **Owner:** kha-pham\n' > "$P/specs/features/FEAT-002-login/tasks.md"
out="$("$ROOT/scripts/validate-specs.sh" --target "$P" FEAT-002 2>&1)"
assert_not_contains "$out" "without an Owner" "owner set → no warning"
rmdir "$P/tracking/focus" 2>/dev/null || rm -rf "${P:?}/tracking/focus"
printf '### TASK-004: a\n- **Status:** IN_PROGRESS\n' > "$P/specs/features/FEAT-002-login/tasks.md"
out="$("$ROOT/scripts/validate-specs.sh" --target "$P" FEAT-002 2>&1)"
assert_not_contains "$out" "without an Owner" "solo mode: owner optional"

# ---------- Project-owned rules ----------
R="$P/.claude/rules/project.md"
assert_file "$R" "init creates .claude/rules/project.md"
assert_contains "$(cat "$R")" "### Release" "project rules have per-area sections"
assert_contains "$(grep -F '.claude/rules/project.md' "$P/.mobile-framework/managed-files.tsv")" "seed" "project rules recorded as seed"
assert_contains "$(cat "$P/.claude/rules/mobile-framework.md")" ".claude/rules/project.md" "framework rules point to project rules"
printf -- '- Every UI AC has a Maestro flow.\n' >> "$R"
sum="$(sum256 "$R")"
"$ROOT/scripts/update.sh" --target "$P" --apply >/dev/null 2>&1 || true
assert_eq "$(sum256 "$R")" "$sum" "update never touches project rules"
"$ROOT/scripts/init.sh" --target "$P" --mode brownfield --apply >/dev/null
assert_eq "$(sum256 "$R")" "$sum" "re-init keeps project rules"
finish
