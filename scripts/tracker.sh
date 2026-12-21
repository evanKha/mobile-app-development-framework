#!/usr/bin/env bash
# Issue-tracker lifecycle actions (ADR-0011). Local only: never calls a network service.
# Turns framework events into a plan for the project's tracker (GitHub Issues, Jira, OpenProject):
# which issue, which state change, which comment, and for GitHub the exact `gh` command.
# Claude (or a person) carries the plan out with the tracker's own tool, then records the result.
#
# Usage:
#   tracker.sh --target DIR --show
#   tracker.sh --target DIR --setup github|jira|openproject|none [--repo OWNER/NAME] [--project KEY] [--apply]
#   tracker.sh --target DIR --event EVENT [--version X.Y.Z] [--evidence TEXT] [--json] ID...
#   tracker.sh --target DIR --record EVENT ID RESULT [--note TEXT] [--apply]     # RESULT: DONE SKIPPED FAILED
# Events: spec_approved (FEAT/BUG), task_started, task_review, task_done (TASK), bug_verified (BUG),
#         release_shipped (FEAT/BUG, with --version)
# Config: .mobile-framework/tracker.conf (KEY=VALUE). Each event has mode off | suggest | auto:
#   suggest = ask the user in chat before acting (default); auto = act without a framework question
#   (Claude Code's own permission prompts still apply); off = do nothing.
# Exit codes: 0 success, 1 usage error, 2 project not initialised.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

TARGET="."; ACTION=""; EVENT=""; SETUP=""; REPO=""; PROJ=""; VERSION=""; EVID=""; NOTE=""; JSON=0; APPLY=0; ARGS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --show) ACTION=show; shift ;;
    --setup) ACTION=setup; SETUP="${2:-}"; shift 2 ;;
    --repo) REPO="${2:-}"; shift 2 ;;
    --project) PROJ="${2:-}"; shift 2 ;;
    --event) ACTION=event; EVENT="${2:-}"; shift 2 ;;
    --record) ACTION=record; EVENT="${2:-}"; shift 2 ;;
    --version) VERSION="${2:-}"; shift 2 ;;
    --evidence) EVID="${2:-}"; shift 2 ;;
    --note) NOTE="${2:-}"; shift 2 ;;
    --json) JSON=1; shift ;;
    --apply) APPLY=1; shift ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    -*) die "unknown argument: $1" ;;
    *) ARGS="$ARGS $1"; shift ;;
  esac
done
[ -n "$ACTION" ] || ACTION=show
TARGET="$(abs_dir "$TARGET")"
[ -f "$TARGET/.mobile-framework/config" ] || { printf 'Not initialised by the framework: %s/.mobile-framework/config missing.\n' "$TARGET"; exit 2; }
CONF="$TARGET/.mobile-framework/tracker.conf"
EVENTS="spec_approved task_started task_review task_done bug_verified release_shipped"
cget() { config_get "$CONF" "$1"; }
prefix=""; [ "$APPLY" -eq 1 ] || prefix="[dry-run] "

# ---------- setup ----------
if [ "$ACTION" = setup ]; then
  case "$SETUP" in github|jira|openproject|none) ;; *) die "--setup needs github, jira, openproject or none" ;; esac
  [ "$SETUP" != github ] || [ -z "$REPO" ] || printf '%s' "$REPO" | grep -qE '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' || die "--repo must be OWNER/NAME"
  body="$( {
    printf '# Issue tracker for lifecycle actions (ADR-0011). KEY=VALUE, not executed. Owned by the project.\n'
    printf 'tracker=%s\n' "$SETUP"
    [ -z "$REPO" ] || printf 'repo=%s\n' "$REPO"
    [ -z "$PROJ" ] || printf 'project=%s\n' "$PROJ"
    printf '# Per event: off | suggest (ask in chat first) | auto (no framework question; Claude Code permissions still apply)\n'
    for e in $EVENTS; do printf 'mode.%s=suggest\n' "$e"; done
    printf '# Target state names in the tracker (GitHub: open/closed only; the others are workflow transitions)\n'
    printf 'state.task_started=In Progress\nstate.task_review=In Review\nstate.task_done=Done\nstate.bug_verified=Done\n'
    printf '# yes: validate-specs warns when a feature, bug or active task has no linked issue\n'
    printf 'require_issue=no\n'
  } )"
  if [ -f "$CONF" ]; then
    printf '%sKEEP     .mobile-framework/tracker.conf exists; edit it by hand. Proposed content:\n%s\n' "$prefix" "$body"
    exit 0
  fi
  printf '%sCREATE   .mobile-framework/tracker.conf (tracker=%s)\n' "$prefix" "$SETUP"
  if [ "$APPLY" -eq 1 ]; then printf '%s\n' "$body" > "$CONF"; else printf '%s\n' "$body" | sed 's/^/  /'; echo "No files were written. Re-run with --apply after approval."; fi
  exit 0
fi

TRACKER="$(cget tracker)"; TRACKER="${TRACKER:-none}"
GH_REPO="$(cget repo)"

if [ "$ACTION" = show ]; then
  if [ ! -f "$CONF" ]; then echo "Tracker: none (no .mobile-framework/tracker.conf; set one up with --setup)"; exit 0; fi
  printf 'Tracker: %s%s%s\n' "$TRACKER" "${GH_REPO:+ · repo $GH_REPO}" "$(p="$(cget project)"; [ -z "$p" ] || printf ' · project %s' "$p")"
  for e in $EVENTS; do m="$(cget "mode.$e")"; printf '  %-16s %s\n' "$e" "${m:-suggest}"; done
  printf 'Require issue links: %s\n' "$(r="$(cget require_issue)"; echo "${r:-no}")"
  exit 0
fi

case " $EVENTS " in *" $EVENT "*) ;; *) die "unknown event: '$EVENT' (one of: $EVENTS)" ;; esac
[ -n "$ARGS" ] || die "give at least one ID"

# ---------- record ----------
if [ "$ACTION" = record ]; then
  set -- $ARGS
  [ $# -eq 2 ] || die "--record EVENT ID RESULT"
  id="$1"; result="$2"
  case "$result" in DONE|SKIPPED|FAILED) ;; *) die "RESULT must be DONE, SKIPPED or FAILED" ;; esac
  LOG="$TARGET/tracking/TRACKER-SYNC.md"
  row="| $(date -u +%Y-%m-%d) | $EVENT | $id | $TRACKER | $result | $(printf '%s' "$NOTE" | tr '|\n' '/ ') |"
  printf '%sAPPEND   tracking/TRACKER-SYNC.md: %s\n' "$prefix" "$row"
  if [ "$APPLY" -eq 1 ]; then
    if [ ! -f "$LOG" ]; then
      printf '# Tracker sync log\n\nLifecycle actions carried out in the issue tracker (`scripts/tracker.sh --record`). Newest last.\n\n| Date | Event | ID | Tracker | Result | Note |\n|---|---|---|---|---|---|\n' > "$LOG"
    fi
    printf '%s\n' "$row" >> "$LOG"
  fi
  exit 0
fi

# ---------- event → plan ----------
SP="$TARGET/specs"
# Issue reference near the top of a file or in a task record: "Issue:" then #N, OWNER/NAME#N, KEY-N, OP#N or a URL.
ISSUE_RE='(https?://[^ |_*]+|[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+#[0-9]+|OP#[0-9]+|#[0-9]+|[A-Z][A-Z0-9]+-[0-9]+)'
issue_in() { # file
  [ -f "$1" ] || return 0
  head -n 15 "$1" | sed 's/<!--.*-->//g' | grep -oE "Issue:\**[[:space:]]*$ISSUE_RE" | head -n 1 | sed -E 's/^Issue:\**[[:space:]]*//' || true
}
feat_dir() { for d in "$SP"/features/"$1"-*/; do [ -d "$d" ] && { printf '%s' "${d%/}"; return 0; }; done; true; }
bug_file() { for f in "$SP"/bugs/"$1"-*.md; do [ -f "$f" ] && { printf '%s' "$f"; return 0; }; done; true; }
task_record() { # id → "feature<TAB>issue<TAB>file"
  local tf feat
  for tf in "$SP"/features/FEAT-*/tasks.md; do
    [ -f "$tf" ] || continue
    if grep -qE "^###[[:space:]]+$1([^0-9]|$)" "$tf"; then
      feat="$(basename "$(dirname "$tf")" | grep -oE '^FEAT-[0-9]+' || true)"
      awk -v id="$1" -v re="$ISSUE_RE" '
        $0 ~ "^###[[:space:]]+" id "([^0-9]|$)" { f = 1; next }
        f && /^###/ { exit }
        f && /^- \*\*Issue:\*\*/ { v = $0; sub(/<!--.*/, "", v); if (match(v, re)) { print substr(v, RSTART, RLENGTH); exit } }' "$tf" > "$WORK/ti"
      printf '%s\t%s\t%s\n' "$feat" "$(cat "$WORK/ti")" "${tf#"$TARGET"/}"
      return 0
    fi
  done
  true
}
sq() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
js() { printf '"%s"' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/tracker.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT

mode="$(cget "mode.$EVENT")"; mode="${mode:-suggest}"
[ "$TRACKER" != none ] || mode=off
state="$(cget "state.$EVENT")"
[ "$EVENT" != release_shipped ] || [ -n "$VERSION" ] || die "release_shipped needs --version"

n=0; sep=""
[ "$JSON" -eq 1 ] && printf '{"tracker":%s,"event":%s,"mode":%s,"actions":[' "$(js "$TRACKER")" "$(js "$EVENT")" "$(js "$mode")"
for id in $ARGS; do
  n=$((n + 1))
  kind="${id%%-*}"; issue=""; src=""; feat=""; scope="state"
  case "$EVENT:$kind" in
    spec_approved:FEAT|release_shipped:FEAT) d="$(feat_dir "$id")"; src="${d:+${d#"$TARGET"/}/requirements.md}"; [ -z "$d" ] || issue="$(issue_in "$d/requirements.md")" ;;
    spec_approved:BUG|bug_verified:BUG|release_shipped:BUG) f="$(bug_file "$id")"; src="${f#"$TARGET"/}"; [ -z "$f" ] || issue="$(issue_in "$f")" ;;
    task_*:TASK)
      rec="$(task_record "$id")"
      feat="$(printf '%s' "$rec" | cut -f1)"; issue="$(printf '%s' "$rec" | cut -f2)"; src="$(printf '%s' "$rec" | cut -f3)"
      if [ -z "$issue" ] && [ -n "$feat" ]; then
        d="$(feat_dir "$feat")"; [ -z "$d" ] || issue="$(issue_in "$d/requirements.md")"
        [ -z "$issue" ] || scope="comment"   # the feature's issue: comment only, no state change
      fi ;;
    *) die "$EVENT does not apply to $id" ;;
  esac
  [ -n "$src" ] || src="(no spec file found)"

  # Change and comment.
  change=""; comment=""
  case "$EVENT" in
    spec_approved) change="comment"; comment="$id spec approved (gate GS). Spec: $src" ;;
    task_started) change="state → ${state:-In Progress}; assign"; comment="$id started${feat:+ ($feat)}." ;;
    task_review) change="state → ${state:-In Review}"; comment="$id ready for review${feat:+ ($feat)}." ;;
    task_done) change="state → ${state:-Done}"; comment="$id DONE${feat:+ ($feat)}. Evidence: ${EVID:-see $src}" ;;
    bug_verified) change="state → ${state:-Done}"; comment="$id fixed and verified. Evidence: ${EVID:-see $src}" ;;
    release_shipped) change="comment"; comment="$id shipped in $VERSION." ;;
  esac
  [ "$scope" = state ] || change="comment only (task has no issue; this is its feature's issue)"

  # Tracker-specific instruction.
  how=""; cmd=""
  fits=1
  case "$TRACKER:$issue" in
    *:http://*|*:https://*) ;;
    github:\#[0-9]*|github:*/*\#[0-9]*) ;;
    jira:[A-Z]*-[0-9]*) ;;
    openproject:OP\#[0-9]*|openproject:\#[0-9]*) ;;
    *:) ;;
    *) fits=0 ;;
  esac
  if [ "$TRACKER" = none ]; then
    how="nothing (no tracker configured)"
  elif [ "$mode" = off ]; then
    how="nothing (mode off for $EVENT)"
  elif [ -z "$issue" ]; then
    how="no issue linked: add '- **Issue:** <ref>' to $src, or skip"
  elif [ "$fits" -eq 0 ]; then
    how="'$issue' is not a $TRACKER reference (github: #N or OWNER/NAME#N; jira: KEY-N; openproject: OP#N): fix the link in $src, or act by hand"
  else
    case "$TRACKER" in
      github)
        num="$(printf '%s' "$issue" | grep -oE '[0-9]+$' || true)"
        r="$(printf '%s' "$issue" | grep -oE '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+' || true)"; r="${r:-$GH_REPO}"
        ropt=""; [ -z "$r" ] || ropt=" --repo $r"
        if [ -z "$num" ]; then how="open the link and act by hand: $issue"
        elif [ "$scope" = state ] && { [ "$EVENT" = task_done ] || [ "$EVENT" = bug_verified ]; }; then cmd="gh issue close $num$ropt --comment $(sq "$comment")"
        elif [ "$scope" = state ] && [ "$EVENT" = task_started ]; then cmd="gh issue edit $num$ropt --add-assignee @me && gh issue comment $num$ropt --body $(sq "$comment")"
        else cmd="gh issue comment $num$ropt --body $(sq "$comment")"
        fi
        [ -z "$cmd" ] || how="run: $cmd" ;;
      jira) how="with the connected Jira tool: $( [ "$scope" = state ] && [ "$change" != comment ] && printf 'transition %s to "%s", then ' "$issue" "${state:-$(printf '%s' "$change" | sed 's/^state → //; s/;.*//')}" )comment on $issue" ;;
      openproject) how="with the connected OpenProject tool: $( [ "$scope" = state ] && [ "$change" != comment ] && printf 'set work package %s status to "%s", then ' "$issue" "${state:-$(printf '%s' "$change" | sed 's/^state → //; s/;.*//')}" )comment on $issue" ;;
    esac
  fi

  if [ "$JSON" -eq 1 ]; then
    printf '%s{"id":%s,"issue":%s,"source":%s,"change":%s,"comment":%s,"command":%s,"instruction":%s}' "$sep" \
      "$(js "$id")" "$( [ -n "$issue" ] && js "$issue" || printf null)" "$(js "$src")" "$(js "$change")" "$(js "$comment")" \
      "$( [ -n "$cmd" ] && js "$cmd" || printf null)" "$(js "$how")"; sep=","
  else
    printf '[%s] %s %s → %s%s\n' "$mode" "$EVENT" "$id" "$TRACKER" "${issue:+ issue $issue}"
    if [ "$mode" != off ]; then
      printf '  Change:  %s\n  Comment: %s\n' "$change" "$comment"
    fi
    printf '  Do:      %s\n' "$how"
  fi
done
if [ "$JSON" -eq 1 ]; then printf ']}\n'; else
  case "$mode" in
    suggest) echo "Mode suggest: show this to the user and act only on their yes; then record with --record $EVENT <ID> DONE|SKIPPED|FAILED --apply." ;;
    auto) echo "Mode auto: act now with the tracker's tool (its own permission prompts still apply); then record with --record $EVENT <ID> DONE|FAILED --apply." ;;
  esac
fi
