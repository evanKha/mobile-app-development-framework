#!/usr/bin/env bash
# init.sh: dry run writes nothing; apply is create-only; existing files preserved; idempotent.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
I="$ROOT/scripts/init.sh"
mk_tmp

for fx in empty-greenfield capacitor-app react-native-app flutter-app ios-native-app android-native-app; do
  mode=brownfield; [ "$fx" = empty-greenfield ] && mode=greenfield
  p="$TMPD/$fx copy"; cp -R "$FIXTURES/$fx" "$p"
  before="$(tree_sums "$p")"
  out="$("$I" --target "$p" --mode "$mode")"
  assert_eq "$(tree_sums "$p")" "$before" "$fx: dry run writes nothing"
  assert_contains "$out" "No files were written" "$fx: dry run says so"
  "$I" --target "$p" --mode "$mode" --apply >/dev/null || nok "$fx: apply exit 0"
  # Every pre-existing file is byte-identical after apply.
  changed=0
  while read -r sum file; do
    [ "$(sum256 "$p/$file")" = "$sum" ] || changed=$((changed + 1))
  done <<EOT
$before
EOT
  assert_eq "$changed" 0 "$fx: pre-existing files unchanged"
  for f in tracking/CURRENT-FOCUS.md tracking/PROJECT-STATUS.md tracking/BACKLOG.md tracking/BLOCKERS.md tracking/MILESTONES.md tracking/RELEASE-STATUS.md .claude/rules/mobile-framework.md .mobile-framework/config .mobile-framework/managed-files.tsv; do
    [ -f "$p/$f" ] || nok "$fx: created $f"
  done
  ok "$fx: core files present"
  grep -q "{{" "$p/tracking/PROJECT-STATUS.md" && nok "$fx: placeholders substituted" || ok "$fx: placeholders substituted"
  out2="$("$I" --target "$p" --mode "$mode" --apply)"
  assert_contains "$out2" "Summary: 0 create" "$fx: re-run creates nothing"
done

# Specific preservation rules.
assert_contains "$(head -n 2 "$TMPD/capacitor-app copy/CLAUDE.md")" "Existing project instructions (fixture)" "existing CLAUDE.md kept"
assert_eq "$(head -n 1 "$TMPD/react-native-app copy/CLAUDE.md")" "@AGENTS.md" "new CLAUDE.md imports AGENTS.md"
assert_contains "$(cat "$TMPD/android-native-app copy/tracking/BACKLOG.md")" "OLD-1" "existing BACKLOG.md kept"
assert_contains "$(cat "$TMPD/empty-greenfield copy/tracking/CURRENT-FOCUS.md")" "Product discovery" "greenfield overlay used"
assert_contains "$(cat "$TMPD/flutter-app copy/tracking/CURRENT-FOCUS.md")" "Baseline audit" "brownfield overlay used"
assert_contains "$(cat "$TMPD/flutter-app copy/.mobile-framework/config")" "platforms=flutter" "platforms recorded"

# A differing managed file produces a proposal, never an overwrite.
p="$TMPD/proposal"; cp -R "$FIXTURES/ios-native-app" "$p"; mkdir -p "$p/.claude/rules"; echo "team rules" > "$p/.claude/rules/mobile-framework.md"
out="$("$I" --target "$p" --mode brownfield --apply)"
assert_contains "$out" "PROPOSE" "differing managed file → PROPOSE"
assert_eq "$(cat "$p/.claude/rules/mobile-framework.md")" "team rules" "managed file not overwritten"
assert_file "$p/.mobile-framework/proposals/.claude/rules/mobile-framework.md.proposed" "proposal written"

# Guard rails.
"$I" --target "$ROOT" --mode greenfield >/dev/null 2>&1 && nok "refuses framework root" || ok "refuses framework root"
"$I" --target "$TMPD" --mode sideways >/dev/null 2>&1 && nok "rejects bad mode" || ok "rejects bad mode"
finish
