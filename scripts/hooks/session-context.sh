#!/usr/bin/env bash
# SessionStart hook: when the current project was initialised by the framework,
# print a short continuity summary (plain stdout on SessionStart becomes context).
# Prints nothing for other projects. Never fails the session (always exits 0).
set -u
dir="${CLAUDE_PROJECT_DIR:-$PWD}"
cfg="$dir/.mobile-framework/config"
focus="$dir/tracking/CURRENT-FOCUS.md"
[ -f "$cfg" ] && [ -f "$focus" ] || exit 0

# Team mode (ADR-0009): tracking/focus/ exists → each person has tracking/focus/<handle>.md.
team=0; handle=""; my_focus=""
if [ -d "$dir/tracking/focus" ]; then
  team=1
  handle="${MOBILE_FW_USER:-}"
  [ -n "$handle" ] || handle="$(git -C "$dir" config user.name 2>/dev/null || true)"
  handle="$(printf '%s' "$handle" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//')"
  [ -n "$handle" ] && my_focus="$dir/tracking/focus/$handle.md"
  [ -n "$my_focus" ] && [ -f "$my_focus" ] && focus="$my_focus"
fi

field() { grep -m1 -E "^- \*\*$2:\*\*" "$1" 2>/dev/null | sed -E "s/^- \*\*$2:\*\*[[:space:]]*//; s/<!--.*-->//g" ; }
ver="$(grep -m1 '^framework_version=' "$cfg" 2>/dev/null | cut -d= -f2-)"
blockers=0
if [ -f "$dir/tracking/BLOCKERS.md" ]; then
  blockers="$(grep -cE '^\|[[:space:]]*BLK-[0-9]+.*\|[[:space:]]*OPEN[[:space:]]*\|' "$dir/tracking/BLOCKERS.md" 2>/dev/null || true)"
fi

echo "Mobile framework project (initialised with framework ${ver:-unknown})."
status="$dir/tracking/PROJECT-STATUS.md"
if [ -f "$status" ]; then
  echo "Phase: $(field "$status" Phase) — active milestone: $(field "$status" 'Active milestone')"
fi
if [ "$team" -eq 1 ]; then
  if [ -z "$handle" ]; then
    echo "Team mode: no handle (set MOBILE_FW_USER or git user.name); using tracking/CURRENT-FOCUS.md."
  elif [ "$focus" = "$my_focus" ]; then
    echo "Team mode: your focus file is tracking/focus/$handle.md (use it wherever the framework says CURRENT-FOCUS)."
  else
    echo "Team mode: create tracking/focus/$handle.md (same format as tracking/CURRENT-FOCUS.md) before starting work; showing the shared file."
  fi
  for f in "$dir"/tracking/focus/*.md; do
    [ -f "$f" ] || continue
    [ "$f" = "$focus" ] && continue
    case "$(basename "$f")" in README.md|_*) continue ;; esac
    echo "  Teammate $(basename "$f" .md): $(field "$f" 'Current task') — $(field "$f" State)"
  done
fi
echo "Current task: $(field "$focus" 'Current task') — state: $(field "$focus" State)"
step="$(field "$focus" 'Feature step')"
case "$step" in ""|"—"*) ;; *) echo "Feature step: $step" ;; esac
echo "Next actions:"
awk '/^## Next actions/{f=1;next} /^## /{f=0} f && /^[0-9]+\./{print "  " $0; if (++n==3) exit}' "$focus" 2>/dev/null
echo "Open blockers: ${blockers:-0}. Before working, read ${focus#"$dir"/} and follow the read order in .claude/rules/mobile-framework.md."
exit 0
