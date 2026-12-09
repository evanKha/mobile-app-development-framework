#!/usr/bin/env bash
# update.sh: dry-run default, safe replace of unmodified files, proposals for customised ones,
# new scaffold files, unique backups, newest-first rollback restoring exact content.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
mk_tmp
FW="$TMPD/fw"; mkdir -p "$FW"; cp -R "$ROOT/scripts" "$ROOT/templates" "$ROOT/VERSION" "$FW/"
P="$TMPD/app"; cp -R "$FIXTURES/capacitor-app" "$P"
"$ROOT/scripts/init.sh" --target "$P" --mode brownfield --apply >/dev/null
RULES="$P/.claude/rules/mobile-framework.md"; orig="$(cat "$RULES")"

out="$("$FW/scripts/update.sh" --target "$P")"
assert_contains "$out" "CURRENT  .claude/rules/mobile-framework.md" "same version: CURRENT"

# Framework 0.2.0: rules template changed, one new scaffold file.
echo 0.2.0 > "$FW/VERSION"
printf '\n- Rule added in 0.2.0.\n' >> "$FW/templates/scaffold/.claude/rules/mobile-framework.md"
printf '# new\n' > "$FW/templates/scaffold/docs/NEW-IN-020.md"
before="$(cat "$RULES")"
out="$("$FW/scripts/update.sh" --target "$P")"
assert_contains "$out" "UPDATE   .claude/rules" "dry run lists UPDATE"
assert_contains "$out" "NEW      docs/NEW-IN-020.md" "dry run lists NEW"
assert_eq "$(cat "$RULES")" "$before" "dry run writes nothing"
"$FW/scripts/update.sh" --target "$P" --apply >/dev/null
assert_contains "$(cat "$RULES")" "Rule added in 0.2.0" "unmodified managed file updated"
assert_file "$P/docs/NEW-IN-020.md" "new scaffold file created"
assert_contains "$(cat "$P/.mobile-framework/config")" "framework_version=0.2.0" "config version bumped"
assert_contains "$(cat "$P/CLAUDE.md")" "Existing project instructions" "seed/existing files untouched"

# Customise, then 0.3.0: must propose, not overwrite. Two applies back to back must get distinct backups.
printf '\n- Team rule.\n' >> "$RULES"; custom="$(cat "$RULES")"
echo 0.3.0 > "$FW/VERSION"; printf -- '- Rule 0.3.0.\n' >> "$FW/templates/scaffold/.claude/rules/mobile-framework.md"
"$FW/scripts/update.sh" --target "$P" --apply >/dev/null
"$FW/scripts/update.sh" --target "$P" --apply >/dev/null
assert_eq "$(cat "$RULES")" "$custom" "customised managed file not overwritten"
assert_file "$P/.mobile-framework/updates/0.3.0/.claude/rules/mobile-framework.md.proposed" "proposal written"
assert_eq "$("$FW/scripts/update.sh" --target "$P" --list-backups | wc -l | tr -d ' ')" 3 "three distinct backups"

# Rollback: oldest first is refused; newest-to-oldest restores the original.
oldest="$("$FW/scripts/update.sh" --target "$P" --list-backups | head -n 1)"
"$FW/scripts/update.sh" --target "$P" --rollback "$oldest" >/dev/null 2>&1 && nok "out-of-order rollback refused" || ok "out-of-order rollback refused"
while [ "$("$FW/scripts/update.sh" --target "$P" --list-backups)" != "no backups" ]; do
  s="$("$FW/scripts/update.sh" --target "$P" --list-backups | tail -n 1)"
  "$FW/scripts/update.sh" --target "$P" --rollback "$s" >/dev/null || { nok "rollback $s"; break; }
done
# Rolling back restores framework-written content; the team's later manual edit was made after the
# first backup, so the end state equals the original 0.1.0 file.
assert_eq "$(cat "$RULES")" "$orig" "full rollback restores original managed file"
assert_no_file "$P/docs/NEW-IN-020.md" "rollback removes file created by update"
assert_contains "$(cat "$P/.mobile-framework/config")" "framework_version=0.1.0" "rollback restores config"
"$FW/scripts/update.sh" --target "$P" --rollback '../../etc' >/dev/null 2>&1 && nok "rejects unsafe stamp" || ok "rejects unsafe stamp"
"$ROOT/scripts/update.sh" --target "$FIXTURES/flutter-app" >/dev/null 2>&1; assert_eq "$?" 2 "uninitialised project → exit 2"
finish
