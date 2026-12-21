#!/usr/bin/env bash
# Print the next free ID of a kind, scanning the working tree and every git branch
# (local and remote-tracking), so parallel branches do not pick the same number (ADR-0009).
# Read-only. Run `git fetch` first to see teammates' pushed branches.
#
# Usage: next-id.sh [--target DIR] KIND
#   KIND: FEAT TASK BUG BLK INC L M ADR, or REQ-<DOMAIN> (e.g. REQ-AUTH)
# Prints the ID on stdout (e.g. FEAT-013); what was scanned goes to stderr.
# Exit codes: 0 success, 1 usage error.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

TARGET="."; KIND=""
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    -*) die "unknown argument: $1" ;;
    *) [ -z "$KIND" ] || die "one KIND only"; KIND="$1"; shift ;;
  esac
done
[ -n "$KIND" ] || die "KIND required (FEAT TASK BUG BLK INC L M ADR REQ-<DOMAIN>)"
TARGET="$(abs_dir "$TARGET")"

case "$KIND" in
  FEAT|TASK|BUG|BLK|INC|L) width=3 ;;
  M) width=2 ;;
  ADR) width=4 ;;
  REQ-[A-Z]*) printf '%s' "$KIND" | grep -qE '^REQ-[A-Z][A-Z0-9]*$' || die "bad requirement kind: $KIND"; width=3 ;;
  *) die "unknown KIND: $KIND" ;;
esac

# In a code repository linked to a planning repository (ADR-0011), FEAT, milestone and
# requirement IDs belong to the planning repository: scan it instead.
SCAN="$TARGET"; from=""
case "$KIND" in
  FEAT|M|REQ-*) pl="$(planning_dir "$TARGET")"; if [ -n "$pl" ]; then SCAN="$pl"; from=" in planning repo $pl"; fi ;;
esac

# An ID is KIND-digits not preceded by a letter, digit or "-" (so L-001 never matches URL-001).
PAT="(^|[^A-Za-z0-9-])${KIND}-[0-9]+"
PATHS="specs docs tracking plans"
NUMS="$(mktemp "${TMPDIR:-/tmp}/next-id.XXXXXX")"
trap 'rm -f "$NUMS"' EXIT

extract() { grep -oE "${KIND}-[0-9]+" | sed "s/^${KIND}-//"; }

# Working tree: file contents and file names.
for p in $PATHS; do
  [ -d "$SCAN/$p" ] || continue
  { grep -rhoE "$PAT" "$SCAN/$p" 2>/dev/null || true; } | extract >> "$NUMS" || true
  { find "$SCAN/$p" -name "${KIND}-*" 2>/dev/null || true; } | sed 's|.*/||' | extract >> "$NUMS" || true
done

nrefs=0
if git -C "$SCAN" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  prefix="$(git -C "$SCAN" rev-parse --show-prefix)"
  set -f
  specs=""; for p in $PATHS; do specs="$specs ${prefix}$p"; done
  for ref in $(git -C "$SCAN" for-each-ref --format='%(refname)' refs/heads refs/remotes); do
    case "$ref" in */HEAD) continue ;; esac
    nrefs=$((nrefs + 1))
    # shellcheck disable=SC2086
    { git -C "$SCAN" grep -hoE "$PAT" "$ref" -- $specs 2>/dev/null || true; } | extract >> "$NUMS" || true
    # shellcheck disable=SC2086
    { git -C "$SCAN" ls-tree -r --name-only "$ref" -- $specs 2>/dev/null || true; } | tr "/" "\n" | grep -E "^${KIND}-[0-9]" | extract >> "$NUMS" || true
  done
  set +f
fi

max="$(awk '{ n = $0 + 0; if (n > m) m = n } END { print m + 0 }' "$NUMS")"
printf "%s-%0${width}d\n" "$KIND" $((max + 1))
if [ "$max" -gt 0 ]; then
  printf "next-id: highest %s-%0${width}d · scanned working tree + %d branch(es)%s\n" "$KIND" "$max" "$nrefs" "$from" >&2
else
  printf 'next-id: no %s IDs found · scanned working tree + %d branch(es)%s\n' "$KIND" "$nrefs" "$from" >&2
fi
