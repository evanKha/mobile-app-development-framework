#!/usr/bin/env bash
# Merge a finished change's "Capability changes" delta into the living specs and mark it Archived.
#
# Usage: spec-archive.sh --target DIR FEAT-NNN|BUG-NNN [--apply]
#   Default is a DRY RUN: prints the plan and a diff, writes nothing.
#   --apply writes specs/capabilities/<domain>/spec.md and the change's status line.
# Refuses when: the change is already archived, validate-specs.sh reports errors for it,
# a feature still has tasks that are not DONE or CANCELLED, or a bug is not VERIFIED.
# Exit codes: 0 success (or nothing to do), 1 refused or usage error.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/specs.sh"

TARGET="."; CHANGE=""; APPLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --apply) APPLY=1; shift ;;
    --dry-run) APPLY=0; shift ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    FEAT-*|BUG-*) [ -z "$CHANGE" ] || die "one change at a time"; CHANGE="$1"; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done
[ -n "$CHANGE" ] || die "give FEAT-NNN or BUG-NNN"
TARGET="$(abs_dir "$TARGET")"
[ "$TARGET" != "$FRAMEWORK_ROOT" ] || die "refusing to run on the framework repository itself"
prefix=""; [ "$APPLY" -eq 1 ] || prefix="[dry-run] "
DATE="$(date -u +%Y-%m-%d)"

# ---------- Locate the change ----------
case "$CHANGE" in
  FEAT-*)
    dirs="$(ls -d "$TARGET/specs/features/$CHANGE"-*/ "$TARGET/specs/features/$CHANGE"/ 2>/dev/null || true)"
    [ "$(printf '%s\n' "$dirs" | grep -c . || true)" -eq 1 ] || die "expected exactly one folder specs/features/$CHANGE-*/ (found: ${dirs:-none})"
    FDIR="${dirs%/}"; SRC="$FDIR/requirements.md" ;;
  BUG-*)
    files="$(ls "$TARGET/specs/bugs/$CHANGE"-*.md "$TARGET/specs/bugs/$CHANGE.md" 2>/dev/null || true)"
    [ "$(printf '%s\n' "$files" | grep -c . || true)" -eq 1 ] || die "expected exactly one file specs/bugs/$CHANGE-*.md (found: ${files:-none})"
    SRC="$files" ;;
esac
[ -f "$SRC" ] || die "missing ${SRC#$TARGET/}"
REL_SRC="${SRC#$TARGET/}"
if specs_is_archived "$SRC"; then
  printf '%s is already archived (%s). Nothing to do.\n' "$CHANGE" "$REL_SRC"; exit 1
fi

# ---------- Preconditions ----------
if ! pre="$("$SCRIPT_DIR/validate-specs.sh" --target "$TARGET" "$CHANGE" 2>&1)"; then
  printf '%s\n' "$pre"; printf 'Refused: fix the errors above before archiving %s.\n' "$CHANGE"; exit 1
fi
case "$CHANGE" in
  FEAT-*)
    open_tasks="$(awk "$SPECS_AWK_STRIP"'
      /^###[[:space:]]+TASK-[0-9]+/ { match($0, /TASK-[0-9]+/); id = substr($0, RSTART, RLENGTH) }
      id != "" && /^- \*\*Status:\*\*/ { v = $0; sub(/^- \*\*Status:\*\*[[:space:]]*/, "", v); split(v, a, /[[:space:]]+/)
        if (a[1] != "DONE" && a[1] != "CANCELLED") printf "%s=%s ", id, a[1]; id = "" }' "$FDIR/tasks.md" 2>/dev/null || true)"
    [ -z "$open_tasks" ] || { printf 'Refused: %s has tasks that are not DONE or CANCELLED: %s\n' "$CHANGE" "$open_tasks"; exit 1; } ;;
  BUG-*)
    st="$(grep -m1 -E '^_Status:' "$SRC" | sed -E 's/^_Status:[[:space:]]*//; s/[[:space:]]*·.*//; s/_$//')"
    [ "$st" = VERIFIED ] || { printf 'Refused: %s status is "%s"; archive after it is VERIFIED.\n' "$CHANGE" "$st"; exit 1; } ;;
esac

WORK="$(mktemp -d "${TMPDIR:-/tmp}/mobile-archive.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# Body of one delta block (comments removed, "Changed by" lines dropped, edges trimmed).
delta_body() { # id
  awk -v want="$1" "$SPECS_AWK_STRIP"'
    /^## / { insec = ($0 ~ /^## Capability changes[[:space:]]*$/); grab = 0; next }
    !insec { next }
    /^### / { grab = ($0 ~ ("^### (ADDED|MODIFIED|REMOVED):[[:space:]]*" want "([^0-9]|$)")); next }
    grab && !/^- \*\*Changed by:\*\*/ { print }' "$SRC" | awk 'NF{f=1} f' | awk '{ l[NR]=$0 } END { n=NR; while (n>0 && l[n] ~ /^[[:space:]]*$/) n--; for (i=1;i<=n;i++) print l[i] }'
}

# Remove a requirement block (heading to next ### or ##), ignoring text inside comments.
# With a block file, the new block is written in the old one's place.
spec_drop() { # file id [blockfile]
  awk -v want="$2" -v bf="${3:-}" '
    { incmt_before = inc
      t = $0; while (1) { if (inc) { p = index(t, "-->"); if (!p) break; t = substr(t, p + 3); inc = 0 } else { p = index(t, "<!--"); if (!p) break; t = substr(t, p + 4); inc = 1 } } }
    !incmt_before && /^##/ { if (skip && /^###? /) skip = 0 }
    !incmt_before && $0 ~ ("^### " want "([: ]|$)") { skip = 1; if (bf != "") { while ((getline l < bf) > 0) print l; print "" } ; next }
    !skip { print }' "$1"
}

# Insert a file's lines before the first non-comment line equal to a heading.
spec_insert_before() { # file heading blockfile
  awk -v h="$2" -v bf="$3" '
    { incmt_before = inc
      t = $0; while (1) { if (inc) { p = index(t, "-->"); if (!p) break; t = substr(t, p + 3); inc = 0 } else { p = index(t, "<!--"); if (!p) break; t = substr(t, p + 4); inc = 1 } } }
    !done && !incmt_before && $0 == h { while ((getline l < bf) > 0) print l; print ""; done = 1 }
    { print }
    END { if (!done) exit 3 }' "$1"
}

# Insert a table row right after the separator of the table under a "## " heading (newest first).
spec_table_row() { # file heading row
  awk -v h="$2" -v row="$3" '
    $0 == h { sec = 1 }
    /^## / && $0 != h { sec = 0 }
    { print }
    sec && !done && /^\|[-| ]+\|[[:space:]]*$/ { print row; done = 1 }
    END { if (!done) exit 3 }' "$1"
}

blocks="$(specs_blocks delta "$SRC")"
ops=""
printf '%sArchive %s (%s) on %s\n' "$prefix" "$CHANGE" "$REL_SRC" "$DATE"
TOUCHED="$WORK/touched"; : > "$TOUCHED"
while IFS="$(printf '\t')" read -r op id title shall scen bad reason ln; do
  [ -n "$op" ] || continue
  dom="$(specs_domain "$id")"
  rel="specs/capabilities/$dom/spec.md"; real="$TARGET/$rel"; work="$WORK/$dom.md"
  if [ ! -f "$work" ]; then
    if [ -f "$real" ]; then cp "$real" "$work"; cp "$real" "$WORK/$dom.orig"
    else
      sed "s/<domain>/$dom/g" "$FRAMEWORK_ROOT/templates/specification/CAPABILITY-SPEC.md" > "$work"; : > "$WORK/$dom.orig"
      printf '%s  CREATE   %s\n' "$prefix" "$rel"
    fi
    printf '%s\n' "$dom" >> "$TOUCHED"
  fi
  blk="$WORK/block"
  { printf '### %s: %s\n- **Changed by:** %s on %s\n\n' "$id" "$title" "$CHANGE" "$DATE"; delta_body "$id"; } > "$blk"
  case "$op" in
    ADDED)
      spec_insert_before "$work" "## Removed requirements" "$blk" > "$work.new" || die "$rel has no '## Removed requirements' heading"
      mv "$work.new" "$work" ;;
    MODIFIED)
      spec_drop "$work" "$id" "$blk" > "$work.new"; mv "$work.new" "$work" ;;
    REMOVED)
      why="$(delta_body "$id" | grep -m1 -E '^- \*\*Reason:\*\*' | sed -E 's/^- \*\*Reason:\*\*[[:space:]]*//; s/\|/\\|/g' || true)"
      spec_drop "$work" "$id" > "$work.new"; mv "$work.new" "$work"
      spec_table_row "$work" "## Removed requirements" "| $id | $title | $CHANGE | $DATE | ${why:-—} |" > "$work.new" || die "$rel has no Removed requirements table"
      mv "$work.new" "$work" ;;
  esac
  printf '%s  %-8s %s %s → %s\n' "$prefix" "$op" "$id" "$title" "$rel"
  ops="${ops:+$ops; }$op $id"
done <<EOF
$blocks
EOF

# Change log row per touched capability, then squeeze blank lines.
while IFS= read -r dom; do
  [ -n "$dom" ] || continue
  work="$WORK/$dom.md"
  dom_ops="$(printf '%s\n' "$ops" | tr ';' '\n' | sed 's/^ //' | grep -E "REQ-$(printf '%s' "$dom" | tr 'a-z' 'A-Z')-" | tr '\n' ';' | sed 's/;$//; s/;/; /g')"
  spec_table_row "$work" "## Change log" "| $DATE | $CHANGE | $dom_ops |" > "$work.new" || die "specs/capabilities/$dom/spec.md has no Change log table"
  cat -s "$work.new" > "$work"; rm -f "$work.new"
done < "$TOUCHED"

# Status line of the change.
sed -E "1,/^_Status:/ s/^(_Status:.*)_[[:space:]]*\$/\\1 · Archived ($DATE)_/" "$SRC" > "$WORK/src"
specs_is_archived "$WORK/src" || die "could not mark ${REL_SRC}: its first line starting with '_Status:' must end with '_'"
printf '%s  STATUS   %s → Archived (%s)\n' "$prefix" "$REL_SRC" "$DATE"
[ -n "$ops" ] || printf '%s  (no capability changes: only the status is updated)\n' "$prefix"

if [ "$APPLY" -eq 0 ]; then
  while IFS= read -r dom; do
    [ -n "$dom" ] || continue
    printf '\n'; diff -u --label "a/specs/capabilities/$dom/spec.md" --label "b/specs/capabilities/$dom/spec.md" "$WORK/$dom.orig" "$WORK/$dom.md" || true
  done < "$TOUCHED"
  printf '\n%sNothing written. Re-run with --apply to write.\n' "$prefix"
  exit 0
fi

while IFS= read -r dom; do
  [ -n "$dom" ] || continue
  mkdir -p "$TARGET/specs/capabilities/$dom"
  cp "$WORK/$dom.md" "$TARGET/specs/capabilities/$dom/spec.md"
done < "$TOUCHED"
cp "$WORK/src" "$SRC"

checks=""
while IFS= read -r dom; do [ -n "$dom" ] && checks="$checks capability:$dom"; done < "$TOUCHED"
if [ -n "$checks" ]; then
  # shellcheck disable=SC2086
  if out="$("$SCRIPT_DIR/validate-specs.sh" --target "$TARGET" $checks 2>&1)"; then
    printf 'Archived %s. Capability specs valid.\n' "$CHANGE"
  else
    printf '%s\nArchived %s, but the capability specs above need attention.\n' "$out" "$CHANGE"; exit 1
  fi
else
  printf 'Archived %s.\n' "$CHANGE"
fi
