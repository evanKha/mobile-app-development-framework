#!/usr/bin/env bash
# ADR-0010: quick changes, profiles, presets, status --json / --dashboard.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
mk_tmp
V="$ROOT/scripts/validate-specs.sh"
PRESET_EX="$ROOT/examples/company-preset"
HAVE_JQ=0; command -v jq >/dev/null 2>&1 && HAVE_JQ=1

# ---------- Quick change ----------
Q="$TMPD/quick"; F="$Q/specs/features/FEAT-005-label"; mkdir -p "$F"
sed 's/^| \(.*\) | |$/| \1 | no |/; s/^_Status: Draft/_Status: Approved (GS, 2026-12-18)/; s/^| AC-1 | | Given …, when …, then …/| AC-1 | REQ-UI-001 | Given the cart, when it opens, then the label reads Basket/' \
  "$ROOT/templates/specification/QUICK-CHANGE.md" > "$F/requirements.md"
awk '{ print } /^## Capability changes/ { getline; getline; getline; print "### ADDED: REQ-UI-001 Basket label"; print "The cart button SHALL be labelled Basket."; print ""; print "#### Scenario: Label"; print "- **GIVEN** the home screen"; print "- **WHEN** it renders"; print "- **THEN** the button reads Basket" }' "$F/requirements.md" > "$TMPD/r" && mv "$TMPD/r" "$F/requirements.md"
printf '### TASK-030: rename\n- **Status:** DONE\n- **Completion evidence:** unit PASSED\n' > "$F/tasks.md"
out="$("$V" --target "$Q" --strict)"; rc=$?
assert_eq "$rc" 0 "quick change valid with two files (strict)"
assert_not_contains "$out" "technical-design" "quick change needs no technical design"
sed -i.bak 's/^| Changes stored data, a schema or a migration | no |/| Changes stored data, a schema or a migration | yes |/; s/^| Needs more than about one day of work | no |/| Needs more than about one day of work | |/' "$F/requirements.md"
out="$("$V" --target "$Q")"; rc=$?
assert_eq "$rc" 1 "ineligible quick change fails"
assert_contains "$out" "not eligible for a quick change (Changes stored data" "ineligible row named"
assert_contains "$out" "eligibility not answered: Needs more than about one day" "unanswered row warned"
awk '/^## Eligibility/{skip=1; next} /^## /{skip=0} !skip' "$F/requirements.md" > "$TMPD/r" && cp "$TMPD/r" "$F/requirements.md"
out="$("$V" --target "$Q")"
assert_contains "$out" "quick change without an '## Eligibility' table" "missing eligibility table"
sed 's/^| Changes stored data, a schema or a migration | yes |/| Changes stored data, a schema or a migration | no |/; s/^| Needs more than about one day of work | |/| Needs more than about one day of work | no |/' "$F/requirements.md.bak" > "$F/requirements.md"
rm -f "$F"/*.bak
"$ROOT/scripts/spec-archive.sh" --target "$Q" FEAT-005 --apply >/dev/null; rc=$?
assert_eq "$rc" 0 "quick change archives"
assert_contains "$(cat "$Q/specs/capabilities/ui/spec.md")" "### REQ-UI-001: Basket label" "quick delta merged"
assert_contains "$(grep -m1 '^_Status' "$F/requirements.md")" "Size: quick · Owner: · Issue: · Archived (" "quick change marked Archived"

# ---------- Presets ----------
P="$TMPD/app"; cp -R "$FIXTURES/react-native-app" "$P"
mkdir -p "$P/vendor"; cp -R "$PRESET_EX" "$P/vendor/std"
out="$("$ROOT/scripts/init.sh" --target "$P" --mode brownfield --preset "$P/vendor/std")"
assert_contains "$out" "Preset:" "dry run names the preset"
assert_no_file "$P/.claude/rules/project.md" "dry run writes nothing"
out="$("$ROOT/scripts/init.sh" --target "$P" --mode brownfield --preset "$P/vendor/std" --apply)"
assert_contains "$out" "suggests profile no-backend" "preset.conf suggestion shown"
assert_contains "$(cat "$P/.claude/rules/project.md")" "Example Co standard" "project rules from preset"
assert_contains "$(cat "$P/.claude/rules/project.md")" "# app — project rules" "preset template rendered"
assert_contains "$(grep -F '.claude/rules/project.md' "$P/.mobile-framework/managed-files.tsv")" "preset:templates/scaffold" "preset source recorded"
assert_contains "$(cat "$P/.claude/rules/mobile-framework.md")" "Session read order" "framework file still from framework"
assert_contains "$(cat "$P/.mobile-framework/config")" "preset=vendor/std" "preset inside project stored relative"
out="$("$ROOT/scripts/update.sh" --target "$P")"; rc=$?
assert_eq "$rc" 0 "update with preset runs"
assert_contains "$out" "0 change(s) pending" "update with preset: nothing pending"
out="$(MOBILE_FW_PRESET="$TMPD/missing" "$ROOT/scripts/update.sh" --target "$P" 2>&1)"; rc=$?
assert_eq "$rc" 1 "missing preset stops update"
assert_contains "$out" "preset not found" "missing preset explained"
"$ROOT/scripts/init.sh" --target "$P" --mode brownfield --preset "$TMPD/nope" >/dev/null 2>&1; assert_eq "$?" 1 "init rejects a missing preset"

# ---------- Profiles ----------
PR="$ROOT/scripts/profile.sh"
assert_contains "$("$PR" --target "$P")" "Profile: full (not set)" "no profile by default"
"$PR" --target "$P" --set bogus >/dev/null 2>&1; assert_eq "$?" 1 "unknown profile rejected"
out="$("$PR" --target "$P" --set no-store)"
assert_contains "$out" "Skill(mobile:deploy)" "dry run lists rules"
assert_no_file "$P/.claude/settings.json" "dry run writes no settings"
"$PR" --target "$P" --set no-store --apply >/dev/null; rc=$?
assert_eq "$rc" 0 "apply creates settings"
S="$(cat "$P/.claude/settings.json")"
assert_contains "$S" '"Skill(mobile:ios-deployment *)"' "deny rule with arguments"
assert_not_contains "$S" "mobile:feature" "core skills never denied"
assert_contains "$(cat "$P/.mobile-framework/config")" "profile=no-store" "profile recorded"
if [ "$HAVE_JQ" -eq 1 ]; then
  jq -e . "$P/.claude/settings.json" >/dev/null 2>&1 && ok "settings is valid JSON" || nok "settings is valid JSON"
  printf '{"permissions":{"deny":["Bash(rm *)","Skill(mobile:idea)"]},"model":"x"}' > "$P/.claude/settings.json"
  "$PR" --target "$P" --set no-backend --apply >/dev/null
  assert_eq "$(jq -c '.permissions.deny' "$P/.claude/settings.json")" '["Bash(rm *)","Skill(mobile:api-design)","Skill(mobile:api-design *)","Skill(mobile:database-design)","Skill(mobile:database-design *)"]' "merge keeps other rules, replaces mobile rules"
  assert_eq "$(jq -r '.model' "$P/.claude/settings.json")" "x" "merge keeps other settings"
  assert_eq "$(grep -c '^profile=' "$P/.mobile-framework/config")" "1" "profile line replaced, not duplicated"
fi
before="$(sum256 "$P/.claude/settings.json")"
MOBILE_FW_NO_JQ=1 "$PR" --target "$P" --set full --apply >/dev/null; rc=$?
assert_eq "$rc" 3 "no jq + existing settings → exit 3"
assert_eq "$(sum256 "$P/.claude/settings.json")" "$before" "no jq: settings untouched"

# ---------- status --json / --dashboard ----------
printf '| TASK-001 | A | P1 | DONE | FEAT-001 | none |\n| TASK-002 | B "quoted" | P2 | READY | FEAT-001 | none |\n' >> "$P/tracking/BACKLOG.md"
printf '| M-01 | MVP | FEAT-001 | 2027-01-15 | ACTIVE | G5 |\n| M-02 | Later | | 2027-03-01 | PLANNED | |\n' >> "$P/tracking/MILESTONES.md"
J="$("$ROOT/scripts/status.sh" --target "$P" --json)"; rc=$?
assert_eq "$rc" 0 "status --json exits 0"
assert_contains "$J" '"by_state":{"BACKLOG":0,"READY":1,"IN_PROGRESS":0' "json task counts"
assert_contains "$J" '"tasks_done":1,"tasks_total":2,"percent":50' "json milestone progress"
assert_contains "$J" '"id":"M-02","name":"Later","status":"PLANNED","target":"2027-03-01"' "empty milestone cell does not shift columns"
assert_contains "$J" '"preset":"vendor/std"' "json preset"
assert_contains "$J" '"specs":' "json specs summary"
if [ "$HAVE_JQ" -eq 1 ]; then
  printf '%s' "$J" | jq -e '.initialised and (.knowledge_gaps | type == "array") and (.focus.next_actions | type == "array")' >/dev/null 2>&1 && ok "json parses with expected types" || nok "json parses with expected types"
fi
J="$("$ROOT/scripts/status.sh" --target "$TMPD" --json)"; rc=$?
assert_eq "$rc" 2 "json: uninitialised exit 2"
assert_contains "$J" '"initialised":false' "json: uninitialised flag"
D="$("$ROOT/scripts/status.sh" --target "$P" --dashboard)"
assert_contains "$D" "[##########..........]  50%" "dashboard progress bar"
assert_contains "$D" "Blockers 0 · Specs" "dashboard summary line"
[ "$(printf '%s\n' "$D" | wc -l | tr -d ' ')" -le 20 ] && ok "dashboard fits one screen" || nok "dashboard fits one screen"
T="$("$ROOT/scripts/status.sh" --target "$P")"
assert_contains "$T" "M-02 Later [PLANNED] target 2027-03-01" "text milestone with empty scope"
assert_contains "$T" "Profile:        no-backend" "text shows profile"
finish
