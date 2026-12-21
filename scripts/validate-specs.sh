#!/usr/bin/env bash
# Validate an app project's specs: living capability specs, feature specs, bug specs and their
# Capability changes deltas. Read-only.
#
# Usage: validate-specs.sh [--target DIR] [--strict] [--json] [FEAT-NNN | BUG-NNN | capability:<domain> ...]
#   No ID: check everything. With IDs: check only those (capability index is always read).
#   --strict: warnings fail too. --json: machine-readable result on stdout.
# Exit codes: 0 valid, 1 invalid (errors, or warnings with --strict) or usage error.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"
. "$(cd "$(dirname "$0")" && pwd)/lib/specs.sh"

TARGET="."; STRICT=0; JSON=0; IDS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --strict) STRICT=1; shift ;;
    --json) JSON=1; shift ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    FEAT-*|BUG-*|capability:*) IDS="${IDS:+$IDS }$1"; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done
TARGET="$(abs_dir "$TARGET")"
SP="$TARGET/specs"
TEAM=0; [ -d "$TARGET/tracking/focus" ] && TEAM=1
# Multi-repo (ADR-0011): a planning repository, or a code repository linked to one.
MODE="$(config_get "$TARGET/.mobile-framework/config" mode)"
PLAN="$(planning_dir "$TARGET")"
# require_issue=yes in tracker.conf (ADR-0011): features, bugs and active tasks need an issue link.
REQ_ISSUE=0; [ "$(config_get "$TARGET/.mobile-framework/tracker.conf" require_issue)" = yes ] && REQ_ISSUE=1
ISSUE_RE='Issue:\**[[:space:]]*(https?://|[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+#[0-9]|OP#[0-9]|#[0-9]|[A-Z][A-Z0-9]+-[0-9])'
has_issue() { head -n 15 "$1" | sed 's/<!--.*-->//g' | grep -qE "$ISSUE_RE"; }

WORK="$(mktemp -d "${TMPDIR:-/tmp}/mobile-specs.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
ISS="$WORK/issues"; : > "$ISS"        # level item file message
CAP="$WORK/cap"; : > "$CAP"           # domain id
DELTAS="$WORK/deltas"; : > "$DELTAS"  # owner op id archived
checked=""

issue() { printf '%s\t%s\t%s\t%s\n' "$1" "$2" "${3#$TARGET/}" "$4" >> "$ISS"; }
wanted() { # item
  [ -z "$IDS" ] && return 0
  case " $IDS " in *" $1 "*) return 0 ;; esac
  return 1
}
note_checked() { case " $checked " in *" $1 "*) ;; *) checked="${checked:+$checked }$1" ;; esac; }

# ---------- Living capability specs ----------
for d in "$SP"/capabilities/*/; do
  [ -d "$d" ] || continue
  d="${d%/}"
  dom="$(basename "$d")"; item="capability:$dom"; f="$d/spec.md"
  if [ ! -f "$f" ]; then
    wanted "$item" && { note_checked "$item"; issue WARNING "$item" "$d" "folder has no spec.md"; }
    continue
  fi
  printf '%s\n' "$dom" | grep -qE '^[a-z][a-z0-9]*$' || { wanted "$item" && issue ERROR "$item" "$f" "capability folder name must be lower-case letters and digits (it is the <DOMAIN> of REQ-<DOMAIN>-NNN)"; true; }
  blocks="$(specs_blocks spec "$f")"
  if wanted "$item"; then note_checked "$item"; fi
  [ -n "$blocks" ] || { wanted "$item" && issue WARNING "$item" "$f" "no requirements yet"; true; }
  while IFS="$(printf '\t')" read -r op id title shall scen bad reason ln; do
    [ -n "$op" ] || continue
    if [ -z "$id" ]; then wanted "$item" && issue ERROR "$item" "$f" "line $ln: requirement heading without a valid REQ-<DOMAIN>-NNN ID"; continue; fi
    printf '%s\t%s\n' "$dom" "$id" >> "$CAP"
    wanted "$item" || continue
    [ "$(specs_domain "$id")" = "$dom" ] || issue ERROR "$item" "$f" "$id: ID domain does not match folder '$dom'"
    [ "$shall" = 1 ] || issue ERROR "$item" "$f" "$id: no SHALL or MUST statement"
    [ "$scen" -gt 0 ] || issue ERROR "$item" "$f" "$id: no '#### Scenario:'"
    [ "$bad" = 0 ] || issue ERROR "$item" "$f" "$id: $bad scenario(s) without WHEN and THEN"
  done <<EOF
$blocks
EOF
  dups="$(awk -F'\t' -v d="$dom" '$1==d{c[$2]++} END{for(k in c) if(c[k]>1) print k}' "$CAP" | LC_ALL=C sort | tr '\n' ' ')"
  [ -z "$dups" ] || { wanted "$item" && issue ERROR "$item" "$f" "duplicate requirement IDs: $dups"; true; }
done
if [ -n "$PLAN" ]; then
  # Linked code repository: requirements come from the planning repository's capability specs.
  if ls "$SP"/capabilities/*/spec.md >/dev/null 2>&1; then
    issue WARNING "capabilities" "$SP/capabilities" "this repository is linked to a planning repository; capability specs belong there ($PLAN/specs/capabilities)"
  fi
  for f in "$PLAN"/specs/capabilities/*/spec.md; do
    [ -f "$f" ] || continue
    dom="$(basename "$(dirname "$f")")"
    specs_blocks spec "$f" | awk -F'\t' -v d="$dom" '$2 != "" { print d "\t" $2 }' >> "$CAP" || true
  done
fi
cap_has() { awk -F'\t' -v i="$1" '$2==i{f=1} END{exit !f}' "$CAP"; }
has_delta() { [ -n "$(specs_blocks delta "$1")" ]; }

# ---------- Delta checks shared by features and bugs ----------
check_delta() { # item file archived
  local item="$1" f="$2" archived="$3" blocks
  blocks="$(specs_blocks delta "$f")"
  [ -n "$blocks" ] || return 0
  local seen=""
  while IFS="$(printf '\t')" read -r op id title shall scen bad reason ln; do
    [ -n "$op" ] || continue
    if [ "$op" = BAD ]; then issue ERROR "$item" "$f" "line $ln: Capability changes heading must be '### ADDED|MODIFIED|REMOVED: REQ-<DOMAIN>-NNN <title>'"; continue; fi
    if [ -z "$id" ]; then issue ERROR "$item" "$f" "line $ln: $op without a valid REQ-<DOMAIN>-NNN ID"; continue; fi
    case " $seen " in *" $id "*) issue ERROR "$item" "$f" "$id appears more than once in Capability changes" ;; esac
    seen="$seen $id"
    printf '%s\t%s\t%s\t%s\n' "$item" "$op" "$id" "$archived" >> "$DELTAS"
    if [ "$op" != REMOVED ]; then
      [ "$shall" = 1 ] || issue ERROR "$item" "$f" "$op $id: no SHALL or MUST statement"
      [ "$scen" -gt 0 ] || issue ERROR "$item" "$f" "$op $id: no '#### Scenario:'"
      [ "$bad" = 0 ] || issue ERROR "$item" "$f" "$op $id: $bad scenario(s) without WHEN and THEN"
    else
      [ "$reason" = 1 ] || issue WARNING "$item" "$f" "REMOVED $id: no '- **Reason:**' line"
    fi
    [ "$archived" = 1 ] && continue
    local dom; dom="$(specs_domain "$id")"
    case "$op" in
      ADDED) if cap_has "$id"; then issue ERROR "$item" "$f" "ADDED $id already exists in specs/capabilities/$dom/spec.md (use MODIFIED, or the next free number)"; fi ;;
      MODIFIED|REMOVED) if ! cap_has "$id"; then issue ERROR "$item" "$f" "$op $id not found in specs/capabilities/$dom/spec.md"; fi ;;
    esac
  done <<EOF
$blocks
EOF
}

# ---------- Feature specs ----------
FEATS="$WORK/feats"; : > "$FEATS"
TASKS="$WORK/tasks"; : > "$TASKS"
for d in "$SP"/features/*/; do
  [ -d "$d" ] || continue
  d="${d%/}"
  name="$(basename "$d")"
  fid="$(printf '%s' "$name" | grep -oE '^FEAT-[0-9]+' || true)"
  if [ -z "$fid" ]; then
    [ -z "$IDS" ] && issue ERROR "$name" "$d" "feature folder must start with FEAT-NNN"
    continue
  fi
  printf '%s\t%s\n' "$fid" "$name" >> "$FEATS"
  # Task IDs are global: collect them from every feature, checked or not.
  if [ -f "$d/tasks.md" ]; then
    awk -v f="$fid" "$SPECS_AWK_STRIP"' /^###[[:space:]]+TASK-[0-9]+/ { match($0, /TASK-[0-9]+/); print substr($0, RSTART, RLENGTH) "\t" f }' "$d/tasks.md" >> "$TASKS"
  fi
  wanted "$fid" || continue
  note_checked "$fid"
  quick=0
  [ -f "$d/requirements.md" ] && grep -qE '^_Status:.*Size:[[:space:]]*quick' "$d/requirements.md" && quick=1
  if [ "$quick" -eq 1 ]; then
    # Quick change (ADR-0010): requirements.md holds the delta and the acceptance criteria.
    acfile="$d/requirements.md"
    [ -f "$d/tasks.md" ] || issue ERROR "$fid" "$d" "missing tasks.md"
    elig="$(awk "$SPECS_AWK_STRIP"'
      function trim(x) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", x); return x }
      /^## / { f = ($0 ~ /^## Eligibility[[:space:]]*$/); next }
      f && /^\|/ && !/^\|[[:space:]-]*\|[[:space:]-]*\|[[:space:]]*$/ {
        n = split($0, c, "|"); q = trim(c[2]); a = tolower(trim(c[n-1]))
        if (q == "Check") next
        if (a == "yes") y = y (y ? "; " : "") q
        else if (a != "no") u = u (u ? "; " : "") q
        rows++
      }
      END { printf "%d\t%s\t%s\n", rows, y, u }' "$d/requirements.md")"
    erows="$(printf '%s' "$elig" | cut -f1)"; eyes="$(printf '%s' "$elig" | cut -f2)"; eunk="$(printf '%s' "$elig" | cut -f3)"
    [ "$erows" -gt 0 ] || issue ERROR "$fid" "$d/requirements.md" "quick change without an '## Eligibility' table"
    [ -z "$eyes" ] || issue ERROR "$fid" "$d/requirements.md" "not eligible for a quick change ($eyes): use the full feature flow"
    [ -z "$eunk" ] || issue WARNING "$fid" "$d/requirements.md" "eligibility not answered: $eunk"
  elif [ -n "$PLAN" ]; then
    # Linked code repository: this repository's part of a planning-repository feature.
    acfile="$d/acceptance-criteria.md"
    for req in acceptance-criteria.md tasks.md; do
      [ -f "$d/$req" ] || issue ERROR "$fid" "$d" "missing $req"
    done
    [ -f "$d/technical-design.md" ] || issue WARNING "$fid" "$d" "no technical-design.md (fine for a small change; say so in tasks.md)"
    pdir=""; for x in "$PLAN"/specs/features/"$fid"-*/; do [ -d "$x" ] && pdir="${x%/}"; done
    if [ -z "$pdir" ]; then
      issue ERROR "$fid" "$d" "$fid is not a feature of the planning repository ($PLAN/specs/features); take FEAT IDs from there"
    elif [ -f "$pdir/requirements.md" ]; then
      # Known requirements for AC links: the planning feature's delta.
      parch=0; specs_is_archived "$pdir/requirements.md" && parch=1
      specs_blocks delta "$pdir/requirements.md" | awk -F'\t' -v o="$fid" -v a="$parch" '$2 != "" { print o "\t" $1 "\t" $2 "\t" a }' >> "$DELTAS" || true
    fi
    if [ -f "$d/requirements.md" ] && has_delta "$d/requirements.md"; then
      issue ERROR "$fid" "$d/requirements.md" "Capability changes belong in the planning repository's $fid requirements.md, not here"
    fi
  elif [ "$MODE" = planning ]; then
    # Planning repository: requirements and delta here; design, platform AC and tasks in the code repositories.
    acfile="$d/acceptance-criteria.md"
    [ -f "$d/requirements.md" ] || issue ERROR "$fid" "$d" "missing requirements.md"
  else
    acfile="$d/acceptance-criteria.md"
    for req in requirements.md acceptance-criteria.md tasks.md; do
      [ -f "$d/$req" ] || issue ERROR "$fid" "$d" "missing $req"
    done
    [ -f "$d/technical-design.md" ] || issue WARNING "$fid" "$d" "no technical-design.md (fine for a small change; say so in requirements.md)"
  fi
  if [ "$REQ_ISSUE" -eq 1 ] && [ -f "$d/requirements.md" ] && ! has_issue "$d/requirements.md"; then
    issue WARNING "$fid" "$d/requirements.md" "no Issue link on the status line (require_issue=yes)"
  fi
  archived=0
  if [ -f "$d/requirements.md" ] && [ -z "$PLAN" ]; then
    specs_is_archived "$d/requirements.md" && archived=1
    grep -qE '^## Capability changes[[:space:]]*$' "$d/requirements.md" || issue WARNING "$fid" "$d/requirements.md" "no '## Capability changes' section (write the delta, or 'None')"
    check_delta "$fid" "$d/requirements.md" "$archived"
  fi
  if [ -f "$acfile" ]; then
    acs="$(awk "$SPECS_AWK_STRIP"' /^\|[[:space:]]*AC-[0-9]+[[:space:]]*\|/ { print }' "$acfile")"
    if [ -z "$acs" ]; then
      issue ERROR "$fid" "$acfile" "no acceptance criteria rows (| AC-n | …)"
    else
      dup="$(printf '%s\n' "$acs" | grep -oE '^\|[[:space:]]*AC-[0-9]+' | tr -d '| ' | LC_ALL=C sort | uniq -d | tr '\n' ' ')"
      [ -z "$dup" ] || issue ERROR "$fid" "$acfile" "duplicate AC IDs: $dup"
      known="$(awk -F'\t' -v f="$fid" '$1==f && $2!="REMOVED"{print $3}' "$DELTAS")"
      while IFS= read -r row; do
        [ -n "$row" ] || continue
        ac="$(printf '%s' "$row" | grep -oE 'AC-[0-9]+' | head -n 1)"
        u="$(printf '%s' "$row" | tr 'a-z' 'A-Z')"
        if printf '%s' "$u" | grep -qE '(^|[^A-Z])WHEN([^A-Z]|$)' && printf '%s' "$u" | grep -qE '(^|[^A-Z])THEN([^A-Z]|$)'; then :; else issue WARNING "$fid" "$acfile" "$ac: criterion is not written as Given / When / Then"; fi
        for r in $(printf '%s' "$row" | grep -oE 'REQ-[A-Z][A-Z0-9]*-[0-9]{3,}' || true); do
          if ! cap_has "$r" && ! printf '%s\n' "$known" | grep -qx "$r"; then
            issue WARNING "$fid" "$acfile" "$ac links $r, which is neither in a capability spec nor ADDED/MODIFIED by this feature"
          fi
        done
      done <<EOF
$acs
EOF
    fi
  fi
  if [ -f "$d/tasks.md" ]; then
    trecs="$(awk "$SPECS_AWK_STRIP"'
      function flush() { if (id != "") printf "%s\t%s\t%s\t%s\t%s\n", id, st, ev, ow, is; id = "" }
      /^###[[:space:]]+TASK-[0-9]+/ { flush(); match($0, /TASK-[0-9]+/); id = substr($0, RSTART, RLENGTH); st = ""; ev = 0; ow = 0; is = 0; next }
      id != "" && /^- \*\*Issue:\*\*[[:space:]]*(https?:\/\/|[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+#[0-9]|OP#[0-9]|#[0-9]|[A-Z][A-Z0-9]+-[0-9])/ { is = 1 }
      id != "" && /^- \*\*Owner:\*\*[[:space:]]*[^[:space:]]/ && $0 !~ /Owner:\*\*[[:space:]]*(—|-|none)[[:space:]]*$/ { ow = 1 }
      id != "" && /^- \*\*Status:\*\*/ { v = $0; sub(/^- \*\*Status:\*\*[[:space:]]*/, "", v); split(v, a, /[[:space:]]+/); st = a[1] }
      id != "" && /^- \*\*Completion evidence:\*\*[[:space:]]*[^[:space:]]/ { ev = 1 }
      END { flush() }' "$d/tasks.md")"
    [ -n "$trecs" ] || issue WARNING "$fid" "$d/tasks.md" "no tasks (### TASK-NNN)"
    fiss=0; [ -f "$d/requirements.md" ] && has_issue "$d/requirements.md" && fiss=1
    while IFS="$(printf '\t')" read -r tid st ev ow is; do
      [ -n "$tid" ] || continue
      if [ "$REQ_ISSUE" -eq 1 ] && [ "$is" != 1 ] && [ "$fiss" -eq 0 ]; then
        case "$st" in IN_PROGRESS|REVIEW|TESTING) issue WARNING "$fid" "$d/tasks.md" "$tid is $st without an Issue link (require_issue=yes)" ;; esac
      fi
      if [ "$TEAM" -eq 1 ] && [ "$ow" != 1 ]; then
        case "$st" in IN_PROGRESS|REVIEW|TESTING) issue WARNING "$fid" "$d/tasks.md" "$tid is $st without an Owner (team mode)" ;; esac
      fi
      case "$st" in
        BACKLOG|READY|IN_PROGRESS|REVIEW|TESTING|BLOCKED|CANCELLED) ;;
        DONE) [ "$ev" = 1 ] || issue WARNING "$fid" "$d/tasks.md" "$tid is DONE without completion evidence" ;;
        "") issue ERROR "$fid" "$d/tasks.md" "$tid has no '- **Status:**' line" ;;
        *) issue ERROR "$fid" "$d/tasks.md" "$tid has unknown status '$st'" ;;
      esac
    done <<EOF
$trecs
EOF
  fi
done
# Duplicate FEAT numbers and task IDs across folders.
if [ -z "$IDS" ]; then
  awk -F'\t' '{c[$1]++; n[$1]=n[$1] " " $2} END{for(k in c) if(c[k]>1) print k "\t" n[k]}' "$FEATS" | while IFS="$(printf '\t')" read -r k names; do
    issue ERROR "$k" "specs/features" "ID used by more than one folder:$names (renumber one: shared/team-workflow.md)"
  done || true
fi
awk -F'\t' '{c[$1]++; n[$1]=n[$1] " " $2} END{for(k in c) if(c[k]>1) print k "\t" n[k]}' "$TASKS" | while IFS="$(printf '\t')" read -r k owners; do
  for o in $owners; do wanted "$o" && issue ERROR "$o" "specs/features" "$k is defined in more than one feature:$owners" && break; done; true
done || true

# ---------- Bug specs ----------
for f in "$SP"/bugs/BUG-*.md; do
  [ -f "$f" ] || continue
  bid="$(basename "$f" | grep -oE '^BUG-[0-9]+' || true)"
  [ -n "$bid" ] || continue
  wanted "$bid" || continue
  note_checked "$bid"
  archived=0; specs_is_archived "$f" && archived=1
  if [ "$REQ_ISSUE" -eq 1 ] && ! has_issue "$f"; then issue WARNING "$bid" "$f" "no Issue link on the status line (require_issue=yes)"; fi
  if [ -n "$PLAN" ] && has_delta "$f"; then
    issue ERROR "$bid" "$f" "Capability changes belong in the planning repository (a BUG or FEAT there), not in a linked code repository"
    continue
  fi
  check_delta "$bid" "$f" "$archived"
done

# Duplicate BUG numbers (e.g. two branches picked the same number; see ADR-0009).
if [ -d "$SP/bugs" ]; then
  for f in "$SP"/bugs/BUG-*.md; do [ -f "$f" ] && basename "$f"; done | awk '{ match($0, /^BUG-[0-9]+/); id = substr($0, 1, RLENGTH); c[id]++; n[id] = n[id] " " $0 } END { for (k in c) if (c[k] > 1) print k "\t" n[k] }' | while IFS="$(printf '\t')" read -r k names; do
    wanted "$k" && issue ERROR "$k" "specs/bugs" "ID used by more than one file:$names (renumber one: shared/team-workflow.md)"; true
  done || true
fi

# ---------- Two open changes touching the same requirement ----------
awk -F'\t' '$4==0 && !seen[$3 SUBSEP $1]++ {c[$3]++; o[$3]=o[$3] " " $1} END{for(k in c) if(c[k]>1) print k "\t" o[k]}' "$DELTAS" | while IFS="$(printf '\t')" read -r rid owners; do
  for o in $owners; do wanted "$o" && issue WARNING "$o" "specs" "$rid is also changed by another open change:$owners (archive order decides the result)"; done; true
done || true

for i in $IDS; do
  case " $checked " in *" $i "*) ;; *) issue ERROR "$i" "specs" "not found" ;; esac
done

# ---------- Report ----------
n_err="$(awk -F'\t' '$1=="ERROR"' "$ISS" | wc -l | tr -d ' ')"
n_warn="$(awk -F'\t' '$1=="WARNING"' "$ISS" | wc -l | tr -d ' ')"
n_items="$(printf '%s\n' $checked | grep -c . || true)"
valid=1; [ "$n_err" -eq 0 ] || valid=0
[ "$STRICT" -eq 1 ] && [ "$n_warn" -gt 0 ] && valid=0

if [ "$JSON" -eq 1 ]; then
  js() { printf '"%s"' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')"; }
  printf '{"target":%s,"strict":%s,"valid":%s,"summary":{"items":%s,"errors":%s,"warnings":%s},"issues":[' \
    "$(js "$TARGET")" "$( [ "$STRICT" -eq 1 ] && echo true || echo false )" "$( [ "$valid" -eq 1 ] && echo true || echo false )" "$n_items" "$n_err" "$n_warn"
  sep=""
  while IFS="$(printf '\t')" read -r lvl item file msg; do
    [ -n "$lvl" ] || continue
    printf '%s{"level":%s,"item":%s,"file":%s,"message":%s}' "$sep" "$(js "$lvl")" "$(js "$item")" "$(js "$file")" "$(js "$msg")"; sep=","
  done < "$ISS"
  printf ']}\n'
else
  LC_ALL=C sort -t "$(printf '\t')" -k2,2 -k1,1 "$ISS" | while IFS="$(printf '\t')" read -r lvl item file msg; do
    printf '%-8s %-16s %s: %s\n' "$lvl" "$item" "$file" "$msg"
  done
  printf 'validate-specs: %s item(s), %s error(s), %s warning(s)%s → %s\n' "$n_items" "$n_err" "$n_warn" \
    "$( [ "$STRICT" -eq 1 ] && echo ' (strict)' || true )" "$( [ "$valid" -eq 1 ] && echo VALID || echo INVALID )"
fi
[ "$valid" -eq 1 ]
