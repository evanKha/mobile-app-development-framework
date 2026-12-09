#!/usr/bin/env bash
# Summarise project status from the framework's tracking files. Read-only.
#
# Usage: status.sh [--target DIR]
# Exit codes: 0 success, 1 usage error, 2 project not initialised.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

TARGET="."
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done
TARGET="$(abs_dir "$TARGET")"
TR="$TARGET/tracking"

if [ ! -d "$TR" ]; then
  printf 'Not initialised: %s has no tracking/ folder. Run /mobile:project-init.\n' "$TARGET"
  exit 2
fi

# Value of a "- **Label:** value" line.
field() {
  [ -f "$1" ] || { echo "—"; return 0; }
  local v
  v="$(grep -m1 -E "^- \*\*$2:\*\*" "$1" 2>/dev/null | sed -E "s/^- \*\*$2:\*\*[[:space:]]*//; s/<!--.*-->//g; s/[[:space:]]+$//" || true)"
  [ -n "$v" ] && echo "$v" || echo "—"
}

CFG="$TARGET/.mobile-framework/config"
installed="$(config_get "$CFG" framework_version)"
printf 'Project:        %s\n' "$(field "$TR/PROJECT-STATUS.md" Project)"
printf 'Phase:          %s\n' "$(field "$TR/PROJECT-STATUS.md" Phase)"
printf 'Health:         %s\n' "$(field "$TR/PROJECT-STATUS.md" 'Overall health')"
printf 'App version:    %s\n' "$(field "$TR/PROJECT-STATUS.md" 'App version')"
printf 'Milestone:      %s\n' "$(field "$TR/PROJECT-STATUS.md" 'Active milestone')"
printf 'Status updated: %s\n' "$(field "$TR/PROJECT-STATUS.md" 'Last updated')"
echo
printf 'Current task:   %s\n' "$(field "$TR/CURRENT-FOCUS.md" 'Current task')"
printf 'Task state:     %s\n' "$(field "$TR/CURRENT-FOCUS.md" State)"
if [ -f "$TR/CURRENT-FOCUS.md" ]; then
  echo 'Next actions:'
  awk '/^## Next actions/{f=1;next} /^## /{f=0} f && /^[0-9]+\./{print "  " $0}' "$TR/CURRENT-FOCUS.md"
fi
echo

if [ -f "$TR/BACKLOG.md" ]; then
  counts=""
  for s in BACKLOG READY IN_PROGRESS REVIEW TESTING DONE BLOCKED CANCELLED; do
    n="$(grep -cE "^\|[[:space:]]*TASK-[0-9]+[[:space:]]*\|.*\|[[:space:]]*$s[[:space:]]*\|" "$TR/BACKLOG.md" 2>/dev/null || true)"
    counts="$counts $s=${n:-0}"
  done
  printf 'Tasks:         %s\n' "$counts"
fi
if [ -f "$TR/BLOCKERS.md" ]; then
  printf 'Open blockers:  %s\n' "$(grep -cE '^\|[[:space:]]*BLK-[0-9]+.*\|[[:space:]]*OPEN[[:space:]]*\|' "$TR/BLOCKERS.md" 2>/dev/null || true)"
fi
latest="$(ls -1 "$TR/sessions" 2>/dev/null | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}.*\.md$' | LC_ALL=C sort | tail -n 1 || true)"
printf 'Latest session: %s\n' "${latest:-none}"
echo

if [ -n "$installed" ]; then
  printf 'Framework:      initialised with %s, plugin is %s' "$installed" "$FRAMEWORK_VERSION"
  if [ "$installed" != "$FRAMEWORK_VERSION" ]; then printf ' → run /mobile:update to review template changes'; fi
  printf '\n'
else
  printf 'Framework:      no .mobile-framework/config found (initialised manually or by an older version)\n'
fi
