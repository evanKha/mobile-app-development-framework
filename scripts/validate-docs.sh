#!/usr/bin/env bash
# Validate the framework's documentation for consistency with the code tree.
# Complements validate.sh (structure) with content-level checks.
#
# Usage: validate-docs.sh [--root DIR]
#   --root DIR   validate a different copy of the framework (used by tests)
# Exit codes: 0 all checks passed, 1 at least one check failed.
# Portable to macOS bash 3.2.
set -uo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

ROOT="$FRAMEWORK_ROOT"
if [ "${1:-}" = "--root" ]; then
  [ -n "${2:-}" ] || die "--root needs a directory"
  ROOT="$(abs_dir "$2")" || exit 1
fi
cd "$ROOT"

fails=0
pass() { printf 'PASSED   %s\n' "$1"; }
fail() { printf 'FAILED   %s\n' "$1"; fails=$((fails + 1)); }

# Markdown files of the framework itself (not fixtures, not git).
md_files() { find . -name '*.md' -not -path './.git/*' -not -path './tests/fixtures/*' -type f | LC_ALL=C sort; }

# Report problems collected in $problems under one check name.
report() {
  if [ -z "$problems" ]; then pass "$1"; else fail "$1"; printf '%s' "$problems"; fi
}

# ---------- 1. Slash commands resolve to skills ----------
problems=""
while IFS= read -r f; do
  for c in $(grep -oE '/mobile:[a-z][a-z0-9-]*' "$f" | sort -u || true); do
    n="${c#/mobile:}"
    [ -f "skills/$n/SKILL.md" ] || problems="$problems  unknown command $c in $f
"
  done
done <<EOF
$(md_files)
EOF
report "every /mobile:<name> reference has a skill"

# ---------- 2. Framework paths cited in backticks exist ----------
# Only paths under the plugin's own top-level folders. Placeholders (<, *, {) are skipped.
# Templates and docs/ describe the *user's* project layout, so they are not checked.
problems=""
while IFS= read -r f; do
  case "$f" in ./templates/*|./docs/*|./IMPLEMENTATION-STATUS.md|./CHANGELOG.md) continue ;; esac
  for p in $(grep -oE '`(shared|platforms|workflows|agents|skills|scripts)/[A-Za-z0-9._/-]+`' "$f" | tr -d '`' | sort -u || true); do
    p="${p%.}"
    [ -e "$p" ] || problems="$problems  missing path $p cited in $f
"
  done
done <<EOF
$(md_files)
EOF
report "framework paths cited in backticks exist"

# ---------- 3. Template placeholders ----------
problems=""
KNOWN='PROJECT_NAME DATE MODE PLATFORMS FRAMEWORK_VERSION'
# Framework templates and example presets' templates (examples/*/templates) are rendered by init.sh.
for ph in $( { grep -rhoE '\{\{[^}]*\}\}' templates 2>/dev/null; for t in examples/*/templates; do [ -d "$t" ] && grep -rhoE '\{\{[^}]*\}\}' "$t" 2>/dev/null; done; true; } | sort -u || true); do
  name="${ph#\{\{}"; name="${name%\}\}}"
  case " $KNOWN " in *" $name "*) ;; *) problems="$problems  unknown placeholder $ph in templates/
" ;; esac
done
# Outside templates and docs, no raw placeholder should leak into framework prose.
while IFS= read -r f; do
  case "$f" in ./templates/*|./examples/*/templates/*|./docs/*|./IMPLEMENTATION-STATUS.md|./CHANGELOG.md) continue ;; esac
  grep -qE '\{\{[A-Z_]+\}\}' "$f" && problems="$problems  raw placeholder in $f
"
done <<EOF
$(md_files)
EOF
report "template placeholders are known and do not leak"

# ---------- 4. Markdown hygiene ----------
problems=""
while IFS= read -r f; do
  n="$(grep -c '^```' "$f" || true)"
  [ $((n % 2)) -eq 0 ] || problems="$problems  unbalanced code fence in $f
"
  h1="$(awk '/^```/{c=!c} !c && /^# /{n++} END{print n+0}' "$f")"
  [ "$h1" -eq 1 ] || problems="$problems  expected exactly one H1, found $h1 in $f
"
done <<EOF
$(md_files)
EOF
report "markdown: balanced fences, single H1"

# ---------- 5. Workflows ----------
problems=""
WF_HEADINGS="Entry criteria|Steps|Approval gates|Required artifacts|Exit criteria|Failure handling"
for f in workflows/*.md; do
  b="$(basename "$f")"
  [ "$b" = README.md ] && continue
  IFS='|'; for h in $WF_HEADINGS; do grep -qx "## $h" "$f" || problems="$problems  $f missing heading '$h'
"; done; unset IFS
  grep -qF "($b)" workflows/README.md || problems="$problems  workflows/README.md does not link $b
"
done
for l in $(grep -oE '\]\([a-z0-9-]+\.md\)' workflows/README.md | tr -d ']()' | sort -u || true); do
  [ -f "workflows/$l" ] || problems="$problems  workflows/README.md links missing $l
"
done
report "workflows: headings and README index"

# ---------- 6. ADRs ----------
problems=""
prev=0
for f in docs/architecture/decisions/ADR-*.md; do
  [ -f "$f" ] || continue
  num="$(basename "$f" | sed -n 's/^ADR-\([0-9]\{4\}\)-.*/\1/p')"
  if [ -z "$num" ]; then problems="$problems  bad ADR file name $f
"; continue; fi
  num=$((10#$num))
  [ "$num" -eq $((prev + 1)) ] || problems="$problems  ADR numbering gap before $f
"
  prev=$num
  grep -qE '^- \*\*Status:\*\* ' "$f" || problems="$problems  $f has no Status line
"
  grep -qE '^- \*\*Date:\*\* [0-9]{4}-[0-9]{2}-[0-9]{2}$' "$f" || problems="$problems  $f has no absolute Date line
"
  head -n 1 "$f" | grep -q "^# ADR-$(printf '%04d' "$num"):" || problems="$problems  $f title does not match its number
"
done
report "ADRs: contiguous numbers, Status and Date lines"

# ---------- 7. Absolute dates on Verified lines ----------
problems=""
while IFS= read -r f; do
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    printf '%s' "$line" | grep -qE '^Verified: [0-9]{4}-[0-9]{2}-[0-9]{2}( |$)' || problems="$problems  non-absolute Verified line in $f: $line
"
  done <<EOF2
$(grep '^Verified:' "$f" || true)
EOF2
done <<EOF
$(find platforms skills docs -name '*.md' -type f | LC_ALL=C sort)
EOF
report "Verified lines carry an absolute date"

# ---------- 8. Counts in IMPLEMENTATION-STATUS.md match the tree ----------
problems=""
if [ -f IMPLEMENTATION-STATUS.md ]; then
  sk="$(find skills -name SKILL.md | wc -l | tr -d ' ')"
  ag="$(find agents -name '*.md' | wc -l | tr -d ' ')"
  wf="$(find workflows -name '*.md' -not -name README.md | wc -l | tr -d ' ')"
  grep -qE "Skills \($sk of $sk\)" IMPLEMENTATION-STATUS.md || problems="$problems  IMPLEMENTATION-STATUS.md skill count != $sk
"
  grep -qE "^\| $ag agents? \|| $ag agents" IMPLEMENTATION-STATUS.md || problems="$problems  IMPLEMENTATION-STATUS.md agent count != $ag
"
  grep -qE "Workflows \($wf of $wf\)" IMPLEMENTATION-STATUS.md || problems="$problems  IMPLEMENTATION-STATUS.md workflow count != $wf
"
else
  problems="  IMPLEMENTATION-STATUS.md missing
"
fi
report "IMPLEMENTATION-STATUS counts match skills, agents, workflows"

echo
if [ $fails -eq 0 ]; then echo "validate-docs: all checks passed"; exit 0; else echo "validate-docs: $fails check(s) failed"; exit 1; fi
