#!/usr/bin/env bash
# Validate the framework repository itself: plugin manifest, skills, agents, scripts, JSON and links.
#
# Usage: validate.sh [--no-claude]
#   --no-claude   skip `claude plugin validate` (reported as NOT RUN)
# Exit codes: 0 all checks passed, 1 at least one check failed.
set -uo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"
cd "$FRAMEWORK_ROOT"

RUN_CLAUDE=1
[ "${1:-}" = "--no-claude" ] && RUN_CLAUDE=0

fails=0
pass() { printf 'PASSED   %s\n' "$1"; }
fail() { printf 'FAILED   %s\n' "$1"; fails=$((fails + 1)); }
notrun() { printf 'NOT RUN  %s\n' "$1"; }

# Frontmatter value of KEY in a Markdown file (single-line values only).
fm() {
  awk -v k="$2" 'NR==1 && $0!="---"{exit} NR>1 && $0=="---"{exit} NR>1 { if (index($0, k":")==1) { sub("^" k ":[ ]*", ""); print; exit } }' "$1" | sed 's/^"\(.*\)"$/\1/'
}

# ---------- 1. Claude Code's own validator ----------
if [ "$RUN_CLAUDE" -eq 1 ] && command -v claude >/dev/null 2>&1; then
  out="$(claude plugin validate . --strict 2>&1)"; rc=$?
  if [ $rc -eq 0 ] && printf '%s' "$out" | grep -q 'Validation passed'; then pass "claude plugin validate . --strict"
  else fail "claude plugin validate . --strict"; printf '%s\n' "$out" | tail -20; fi
  out="$(claude plugin validate .claude-plugin/plugin.json --strict 2>&1)"; rc=$?
  if [ $rc -eq 0 ] && printf '%s' "$out" | grep -q 'Validation passed'; then pass "claude plugin validate plugin.json --strict"
  else fail "claude plugin validate plugin.json --strict"; printf '%s\n' "$out" | tail -20; fi
else
  notrun "claude plugin validate (claude CLI not available or --no-claude)"
fi

# ---------- 2. JSON files parse ----------
json_ok() {
  if command -v jq >/dev/null 2>&1; then jq -e . "$1" >/dev/null 2>&1
  elif command -v python3 >/dev/null 2>&1; then python3 -I -c 'import json,sys; json.load(open(sys.argv[1]))' "$1" 2>/dev/null
  else return 2; fi
}
for j in .claude-plugin/plugin.json .claude-plugin/marketplace.json hooks/hooks.json; do
  [ -f "$j" ] || { fail "missing $j"; continue; }
  json_ok "$j"; rc=$?
  case $rc in 0) pass "JSON parses: $j" ;; 2) notrun "JSON parse $j (no jq or python3)" ;; *) fail "JSON parses: $j" ;; esac
done

# ---------- 3. Version consistency ----------
mv="$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' .claude-plugin/plugin.json | head -n 1)"
if [ "$mv" = "$FRAMEWORK_VERSION" ]; then pass "VERSION ($FRAMEWORK_VERSION) matches plugin.json"
else fail "VERSION ($FRAMEWORK_VERSION) != plugin.json version ($mv)"; fi
if grep -q "^## \[$FRAMEWORK_VERSION\]" CHANGELOG.md; then pass "CHANGELOG has a section for $FRAMEWORK_VERSION"
else fail "CHANGELOG has no section for $FRAMEWORK_VERSION"; fi

# ---------- 4. Skills ----------
SKILL_HEADINGS="Purpose|When to use|Inputs|Context to load|Workflow|Agent delegation|Artifacts|Validation|Safety|Documentation updates|Completion report"
names_seen=""
for f in skills/*/SKILL.md; do
  [ -f "$f" ] || continue
  dir="$(basename "$(dirname "$f")")"
  ok=1; why=""
  [ "$(head -n 1 "$f")" = "---" ] || { ok=0; why="$why no-frontmatter"; }
  n="$(fm "$f" name)"; d="$(fm "$f" description)"
  [ "$n" = "$dir" ] || { ok=0; why="$why name($n)!=dir($dir)"; }
  [ -n "$d" ] || { ok=0; why="$why no-description"; }
  [ "${#d}" -le 1536 ] || { ok=0; why="$why description>1536"; }
  case " $names_seen " in *" $n "*) ok=0; why="$why duplicate-name" ;; esac
  names_seen="$names_seen $n"
  IFS='|'; for h in $SKILL_HEADINGS; do grep -qx "## $h" "$f" || { ok=0; why="$why missing:'$h'"; }; done; unset IFS
  lines="$(wc -l < "$f" | tr -d ' ')"; [ "$lines" -lt 500 ] || { ok=0; why="$why >=500 lines"; }
  [ $ok -eq 1 ] && pass "skill $dir" || fail "skill $dir:$why"
done

# ---------- 5. Agents ----------
AGENT_HEADINGS="Responsibility|Expertise|Inputs required|Context to inspect|Allowed actions|Restricted actions|Expected output|Completion criteria|Invoke when|Do not invoke when"
for f in agents/*.md; do
  [ -f "$f" ] || continue
  base="$(basename "$f" .md)"
  ok=1; why=""
  n="$(fm "$f" name)"; d="$(fm "$f" description)"
  [ "$n" = "$base" ] || { ok=0; why="$why name($n)!=file($base)"; }
  case "$n" in *:*) ok=0; why="$why colon-in-name" ;; esac
  [ -n "$d" ] || { ok=0; why="$why no-description"; }
  for ign in permissionMode hooks mcpServers initialPrompt; do
    [ -z "$(fm "$f" "$ign")" ] || { ok=0; why="$why ignored-field:$ign"; }
  done
  IFS='|'; for h in $AGENT_HEADINGS; do grep -qx "## $h" "$f" || { ok=0; why="$why missing:'$h'"; }; done; unset IFS
  grep -qF 'shared/safety-rules.md' "$f" || { ok=0; why="$why no-safety-reference"; }
  [ $ok -eq 1 ] && pass "agent $base" || fail "agent $base:$why"
done

# ---------- 5b. Platform adapters ----------
ADAPTER_HEADINGS="Detection|Verified versions and requirements|Toolchain and commands|Project structure|Conventions|Topic files|Known pitfalls|Unverified"
TIER1_FILES="ADAPTER.md architecture.md native-integration.md testing.md security.md performance.md build-release.md upgrades.md troubleshooting.md"
TIER2_FILES="ADAPTER.md architecture.md testing.md security.md build-release.md"
if [ -d platforms ]; then
  for id in capacitor react-native ios-native flutter android-native; do
    case "$id" in capacitor|react-native|ios-native) files="$TIER1_FILES" ;; *) files="$TIER2_FILES" ;; esac
    ok=1; why=""
    for f in $files; do
      p="platforms/$id/$f"
      [ -f "$p" ] || { ok=0; why="$why missing:$f"; continue; }
      if [ "$f" = ADAPTER.md ]; then
        IFS='|'; for h in $ADAPTER_HEADINGS; do grep -qx "## $h" "$p" || { ok=0; why="$why $f:missing:'$h'"; }; done; unset IFS
      else
        grep -q '^Verified: ' "$p" || { ok=0; why="$why $f:no-Verified-line"; }
        grep -qx '## Sources' "$p" || { ok=0; why="$why $f:no-Sources"; }
      fi
    done
    [ $ok -eq 1 ] && pass "adapter $id" || fail "adapter $id:$why"
  done
else
  notrun "platform adapters (platforms/ not present)"
fi

# ---------- 6. Scripts ----------
for s in $(find scripts tests -name '*.sh' -type f | LC_ALL=C sort); do
  if bash -n "$s" 2>/dev/null; then :; else fail "bash -n $s"; continue; fi
  case "$s" in scripts/lib/*|tests/lib.sh) ;; *) [ -x "$s" ] || { fail "not executable: $s"; continue; } ;; esac
  pass "syntax $s"
done
if command -v shellcheck >/dev/null 2>&1; then
  if shellcheck -S warning $(find scripts tests -name '*.sh') >/dev/null; then pass "shellcheck"; else fail "shellcheck (run: shellcheck -S warning scripts/**/*.sh)"; fi
else
  notrun "shellcheck (not installed)"
fi

# ---------- 7. References ----------
broken=0
while IFS= read -r f; do
  d="$(dirname "$f")"
  # Relative Markdown links.
  for l in $(grep -oE '\]\([^)#[:space:]]+' "$f" | sed 's/^](//' | grep -vE '^(https?:|mailto:)' || true); do
    [ -e "$d/$l" ] || { printf '  broken link: %s -> %s\n' "$f" "$l"; broken=$((broken + 1)); }
  done
  # ${CLAUDE_PLUGIN_ROOT}/... and ${CLAUDE_SKILL_DIR}/... references (skip placeholders with < or *).
  for r in $(grep -oE '\$\{CLAUDE_PLUGIN_ROOT\}/[A-Za-z0-9._/-]+' "$f" | sort -u || true); do
    p="${r#\$\{CLAUDE_PLUGIN_ROOT\}/}"; p="${p%.}"
    case "$p" in platforms/*) [ -d platforms ] || continue ;; esac
    [ -e "$p" ] || { printf '  missing plugin path: %s -> %s\n' "$f" "$p"; broken=$((broken + 1)); }
  done
  for r in $(grep -oE '\$\{CLAUDE_SKILL_DIR\}/[A-Za-z0-9._/-]+' "$f" | sort -u || true); do
    p="${r#\$\{CLAUDE_SKILL_DIR\}/}"; p="${p%.}"
    [ -e "$d/$p" ] || { printf '  missing skill path: %s -> %s\n' "$f" "$p"; broken=$((broken + 1)); }
  done
done <<EOF
$(find . -name '*.md' -not -path './.git/*' -not -path './tests/fixtures/*' -type f | LC_ALL=C sort)
EOF
[ $broken -eq 0 ] && pass "internal links and plugin path references" || fail "internal references ($broken broken)"

# ---------- 8. Hygiene ----------
[ ! -f CLAUDE.md ] && pass "no CLAUDE.md at plugin root" || fail "CLAUDE.md at plugin root is not loaded for plugin users"
[ ! -d bin ] && pass "no top-level bin/" || fail "top-level bin/ blocks claude.ai/Cowork installs"
[ -f .gitignore ] && pass ".gitignore present" || fail ".gitignore missing (OS and build artefacts can be committed)"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  junk="$(git ls-files | grep -E '(^|/)(\.DS_Store|Thumbs\.db)$|(^|/)(\.build|DerivedData|node_modules|xcuserdata|\.gradle|\.dart_tool)/' || true)"
  if [ -z "$junk" ]; then pass "no OS or build artefacts tracked"
  else fail "OS or build artefacts tracked by git:"; printf '%s\n' "$junk" | sed 's/^/  /'; fi
else
  notrun "tracked artefacts check (not a git work tree)"
fi
if grep -rIlE '(-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35})' --exclude-dir=.git . >/dev/null 2>&1; then
  fail "possible secret material committed:"; grep -rIlE '(-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35})' --exclude-dir=.git .
else
  pass "no obvious secret material"
fi

# ---------- 9. Documentation consistency ----------
if out="$("$FRAMEWORK_ROOT/scripts/validate-docs.sh" 2>&1)"; then pass "validate-docs.sh"
else fail "validate-docs.sh"; printf '%s\n' "$out" | grep -v '^PASSED' | sed 's/^/  /'; fi

echo
if [ $fails -eq 0 ]; then echo "validate: all checks passed"; exit 0; else echo "validate: $fails check(s) failed"; exit 1; fi
