#!/usr/bin/env bash
# Summarise project status from the framework's tracking files. Read-only.
#
# Usage: status.sh [--target DIR] [--json | --dashboard]
#   (default)    text report
#   --json       machine-readable report for CI, dashboards and other agents (ADR-0010)
#   --dashboard  one-screen summary with progress bars
# Exit codes: 0 success, 1 usage error, 2 project not initialised.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

TARGET="."; FORMAT=text
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --json) FORMAT=json; shift ;;
    --dashboard) FORMAT=dashboard; shift ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done
TARGET="$(abs_dir "$TARGET")"
TR="$TARGET/tracking"

if [ ! -d "$TR" ]; then
  if [ "$FORMAT" = json ]; then
    printf '{"initialised":false,"target":"%s"}\n' "$(printf '%s' "$TARGET" | sed 's/\\/\\\\/g; s/"/\\"/g')"
  else
    printf 'Not initialised: %s has no tracking/ folder. Run /mobile:project-init.\n' "$TARGET"
  fi
  exit 2
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/mobile-status.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# Value of a "- **Label:** value" line.
field() {
  [ -f "$1" ] || { echo "—"; return 0; }
  local v
  v="$(grep -m1 -E "^- \*\*$2:\*\*" "$1" 2>/dev/null | sed -E "s/^- \*\*$2:\*\*[[:space:]]*//; s/<!--.*-->//g; s/[[:space:]]+$//" || true)"
  [ -n "$v" ] && echo "$v" || echo "—"
}

# ================= Collect =================
PS="$TR/PROJECT-STATUS.md"
p_project="$(field "$PS" Project)"; p_phase="$(field "$PS" Phase)"; p_health="$(field "$PS" 'Overall health')"
p_version="$(field "$PS" 'App version')"; p_milestone="$(field "$PS" 'Active milestone')"; p_updated="$(field "$PS" 'Last updated')"

CFG="$TARGET/.mobile-framework/config"
installed="$(config_get "$CFG" framework_version)"
profile="$(config_get "$CFG" profile)"
preset="$(config_get "$CFG" preset)"
tracker="$(config_get "$TARGET/.mobile-framework/tracker.conf" tracker)"

# Focus: shared file, or in team mode the caller's own file.
FOCUS="$TR/CURRENT-FOCUS.md"; team=0; me=""
TEAM="$WORK/team"; : > "$TEAM"   # handle \t task \t state
if [ -d "$TR/focus" ]; then
  team=1
  me="$(fw_handle "$TARGET")"
  [ -n "$me" ] && [ -f "$TR/focus/$me.md" ] && FOCUS="$TR/focus/$me.md"
  for f in "$TR"/focus/*.md; do
    [ -f "$f" ] || continue
    case "$(basename "$f")" in README.md|_*) continue ;; esac
    printf '%s\t%s\t%s\n' "$(basename "$f" .md)" "$(field "$f" 'Current task')" "$(field "$f" State)" >> "$TEAM"
  done
fi
c_task="$(field "$FOCUS" 'Current task')"; c_state="$(field "$FOCUS" State)"
NEXT="$WORK/next"; : > "$NEXT"
[ -f "$FOCUS" ] && awk '/^## Next actions/{f=1;next} /^## /{f=0} f && /^[0-9]+\./{sub(/^[0-9]+\.[[:space:]]*/, ""); print}' "$FOCUS" > "$NEXT"

# Tasks: BACKLOG rows merged with specs/features/*/tasks.md records.
TASKS_TMP="$WORK/tasks"; : > "$TASKS_TMP"
trim_awk='function trim(x){gsub(/^[[:space:]]+|[[:space:]]+$/,"",x); return x}'
# One line per task: id <TAB> status <TAB> feature <TAB> source (backlog|spec)
if [ -f "$TR/BACKLOG.md" ]; then
  awk -F'|' "$trim_awk"' $2 ~ /^[[:space:]]*TASK-[0-9]+[[:space:]]*$/ { printf "%s\t%s\t%s\tbacklog\n", trim($2), trim($5), trim($6) }' "$TR/BACKLOG.md" >> "$TASKS_TMP"
fi
for tf in "$TARGET"/specs/features/FEAT-*/tasks.md; do
  [ -f "$tf" ] || continue
  feat="$(basename "$(dirname "$tf")" | grep -oE '^FEAT-[0-9]+' || true)"
  awk -v feat="$feat" "$trim_awk"'
    /^###[[:space:]]+TASK-[0-9]+/ { if (id != "") printf "%s\t%s\t%s\tspec\n", id, st, feat; match($0, /TASK-[0-9]+/); id = substr($0, RSTART, RLENGTH); st = "" }
    /^- \*\*Status:\*\*/ && id != "" && st == "" { v = $0; sub(/^- \*\*Status:\*\*/, "", v); sub(/<!--.*/, "", v); split(trim(v), w, /[[:space:]]+/); st = w[1] }
    END { if (id != "") printf "%s\t%s\t%s\tspec\n", id, st, feat }' "$tf" >> "$TASKS_TMP"
done
# Effective list: the BACKLOG row wins; spec-only tasks are added.
eff="$(awk -F'\t' '$4=="backlog"{b[$1]=$0; order[++n]=$1} $4=="spec"{if(!($1 in s)){s[$1]=$0; sorder[++m]=$1}}
  END{for(i=1;i<=n;i++) print b[order[i]]; for(i=1;i<=m;i++) if(!(sorder[i] in b)) print s[sorder[i]]}' "$TASKS_TMP")"
STATES="BACKLOG READY IN_PROGRESS REVIEW TESTING DONE BLOCKED CANCELLED"
n_tasks=0
for st in $STATES; do
  n="$(printf '%s\n' "$eff" | awk -F'\t' -v s="$st" '$2==s' | wc -l | tr -d ' ')"
  eval "cnt_$st=$n"; n_tasks=$((n_tasks + n))
done
spec_only="$(awk -F'\t' '$4=="backlog"{b[$1]=1} $4=="spec"{sp[$1]=1} END{for(k in sp) if(!(k in b)) print k}' "$TASKS_TMP" | LC_ALL=C sort)"
MISMATCH="$WORK/mismatch"
awk -F'\t' '$4=="backlog"{b[$1]=$2} $4=="spec"{if(($1 in b) && b[$1]!=$2 && $2!="") printf "%s\t%s\t%s\n", $1, b[$1], $2}' "$TASKS_TMP" | LC_ALL=C sort -u > "$MISMATCH"

# Milestones: scope features → their tasks.
MS="$WORK/milestones"; : > "$MS"   # id name status target nfeat done total pct
if [ -f "$TR/MILESTONES.md" ]; then
  # Empty cells become "—": read with a tab IFS would merge consecutive tabs and shift columns.
  awk -F'|' "$trim_awk"' function nz(x) { x = trim(x); return x == "" ? "—" : x }
    $2 ~ /^[[:space:]]*M-[0-9]+[[:space:]]*$/ { printf "%s\t%s\t%s\t%s\t%s\n", nz($2), nz($3), nz($4), nz($5), nz($6) }' "$TR/MILESTONES.md" \
  | while IFS="$(printf '\t')" read -r mid mname mscope mtarget mstatus; do
      feats="$(printf '%s' "$mscope" | grep -oE 'FEAT-[0-9]+' | LC_ALL=C sort -u || true)"
      nf=0; total=0; done_n=0
      for f in $feats; do
        nf=$((nf + 1))
        t="$(printf '%s\n' "$eff" | awk -F'\t' -v f="$f" '$3==f && $2!="CANCELLED"' | wc -l | tr -d ' ')"
        d="$(printf '%s\n' "$eff" | awk -F'\t' -v f="$f" '$3==f && $2=="DONE"' | wc -l | tr -d ' ')"
        total=$((total + t)); done_n=$((done_n + d))
      done
      pct=-1; [ "$total" -gt 0 ] && pct=$((done_n * 100 / total))
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$mid" "${mname:-—}" "${mstatus:-—}" "${mtarget:-—}" "$nf" "$done_n" "$total" "$pct" >> "$MS"
    done
fi

blockers=""
[ -f "$TR/BLOCKERS.md" ] && blockers="$(grep -cE '^\|[[:space:]]*BLK-[0-9]+.*\|[[:space:]]*OPEN[[:space:]]*\|' "$TR/BLOCKERS.md" 2>/dev/null || true)"
latest="$(ls -1 "$TR/sessions" 2>/dev/null | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}.*\.md$' | LC_ALL=C sort | tail -n 1 || true)"
learnings=""
[ -f "$TARGET/docs/knowledge/LEARNINGS.md" ] && learnings="$(grep -cE '^\|[[:space:]]*L-[0-9]+' "$TARGET/docs/knowledge/LEARNINGS.md" 2>/dev/null || true)"

# Project knowledge: missing or possibly stale (git history, read-only).
GAPS="$WORK/gaps"; : > "$GAPS"
kadd() { printf '%s\n' "$1" >> "$GAPS"; }
has_source="$(find "$TARGET" -maxdepth 4 \( -name node_modules -o -name .git -o -name Pods -o -name build -o -name docs -o -name tracking -o -name specs -o -name plans \) -prune -o -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.swift' -o -name '*.kt' -o -name '*.java' -o -name '*.dart' \) -print 2>/dev/null | head -n 1 || true)"
done_count="${cnt_DONE:-0}"
[ -n "$has_source" ] && [ ! -f "$TARGET/docs/architecture/CODEBASE-MAP.md" ] && kadd "docs/architecture/CODEBASE-MAP.md: missing (app source exists)"
[ "$done_count" -gt 0 ] && [ ! -f "$TARGET/docs/features/FEATURE-INVENTORY.md" ] && kadd "docs/features/FEATURE-INVENTORY.md: missing ($done_count task(s) DONE)"
if [ -f "$TARGET/CLAUDE.md" ] && grep -qE '^- (Build|Test):[[:space:]]*(<!--.*-->)?[[:space:]]*$' "$TARGET/CLAUDE.md"; then
  kadd "CLAUDE.md Project facts: build or test command not recorded"
fi
if git -C "$TARGET" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  gdate() { git -C "$TARGET" log -1 --format=%cs -- "$@" 2>/dev/null || true; }
  manifests="$(cd "$TARGET" && find . -maxdepth 4 \( -name node_modules -o -name Pods -o -name .git -o -name build \) -prune -o -type f \( -name package.json -o -name pubspec.yaml -o -name Podfile.lock -o -name Package.resolved -o -name 'build.gradle' -o -name 'build.gradle.kts' -o -name libs.versions.toml -o -name project.pbxproj \) -print 2>/dev/null | sed 's|^\./||' || true)"
  if [ -n "$manifests" ]; then
    # shellcheck disable=SC2086
    mdate="$(gdate $manifests)"
    for d in docs/architecture/TECHNICAL-STACK.md docs/audit/DEPENDENCIES.md; do
      [ -f "$TARGET/$d" ] || continue
      ddate="$(gdate "$d")"
      if [ -n "$ddate" ] && [ -n "$mdate" ] && [[ "$ddate" < "$mdate" ]]; then
        kadd "$d: possibly stale (last commit $ddate; build manifests changed $mdate)"
      fi
    done
  fi
  if [ -f "$TARGET/docs/architecture/CODEBASE-MAP.md" ]; then
    ddate="$(gdate docs/architecture/CODEBASE-MAP.md)"
    adate="$(git -C "$TARGET" log -1 --diff-filter=AD --format=%cs -- . ':(exclude)docs' ':(exclude)tracking' ':(exclude)specs' ':(exclude)plans' ':(exclude).mobile-framework' 2>/dev/null || true)"
    if [ -n "$ddate" ] && [ -n "$adate" ] && [[ "$ddate" < "$adate" ]]; then
      kadd "docs/architecture/CODEBASE-MAP.md: possibly stale (last commit $ddate; files added or removed $adate)"
    fi
  fi
fi

# Specs: validate-specs summary (JSON and dashboard only; the text report stays fast and stable).
s_valid=""; s_err=0; s_warn=0
if [ "$FORMAT" != text ] && [ -d "$TARGET/specs" ]; then
  sj="$("$SCRIPT_DIR/validate-specs.sh" --target "$TARGET" --json 2>/dev/null || true)"
  s_valid="$(printf '%s' "$sj" | grep -oE '"valid":(true|false)' | head -n 1 | cut -d: -f2)"
  s_err="$(printf '%s' "$sj" | grep -oE '"errors":[0-9]+' | head -n 1 | cut -d: -f2)"
  s_warn="$(printf '%s' "$sj" | grep -oE '"warnings":[0-9]+' | head -n 1 | cut -d: -f2)"
fi
update_available=false
[ -n "$installed" ] && [ "$installed" != "$FRAMEWORK_VERSION" ] && update_available=true

# ================= Output: JSON =================
js() { printf '"%s"' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g; s/	/\\t/g')"; }
jsn() { case "$1" in ''|—) printf 'null' ;; *) js "$1" ;; esac; }
jarr() { # file: one string per line
  local sep="" l; printf '['
  while IFS= read -r l; do [ -n "$l" ] || continue; printf '%s%s' "$sep" "$(js "$l")"; sep=","; done < "$1"
  printf ']'
}
if [ "$FORMAT" = json ]; then
  printf '{"initialised":true,"target":%s,' "$(js "$TARGET")"
  printf '"project":{"name":%s,"phase":%s,"health":%s,"app_version":%s,"active_milestone":%s,"updated":%s},' \
    "$(jsn "$p_project")" "$(jsn "$p_phase")" "$(jsn "$p_health")" "$(jsn "$p_version")" "$(jsn "$p_milestone")" "$(jsn "$p_updated")"
  printf '"framework":{"installed":%s,"plugin":%s,"update_available":%s,"profile":%s,"preset":%s,"tracker":%s},' \
    "$(jsn "$installed")" "$(js "$FRAMEWORK_VERSION")" "$update_available" "$(jsn "${profile:-full}")" "$(jsn "$preset")" "$(jsn "$tracker")"
  printf '"focus":{"file":%s,"current_task":%s,"state":%s,"next_actions":%s},' \
    "$(js "${FOCUS#"$TARGET"/}")" "$(jsn "$c_task")" "$(jsn "$c_state")" "$(jarr "$NEXT")"
  printf '"team":{"enabled":%s,"handle":%s,"members":[' "$( [ "$team" -eq 1 ] && echo true || echo false )" "$(jsn "$me")"
  sep=""; while IFS="$(printf '\t')" read -r h t s; do [ -n "$h" ] || continue; printf '%s{"handle":%s,"current_task":%s,"state":%s}' "$sep" "$(js "$h")" "$(jsn "$t")" "$(jsn "$s")"; sep=","; done < "$TEAM"
  printf ']},'
  printf '"tasks":{"total":%s,"by_state":{' "$n_tasks"
  sep=""; for st in $STATES; do eval "v=\$cnt_$st"; printf '%s"%s":%s' "$sep" "$st" "$v"; sep=","; done
  printf '},"not_in_backlog":'; printf '%s\n' "$spec_only" > "$WORK/so"; jarr "$WORK/so"
  printf ',"state_mismatch":['
  sep=""; while IFS="$(printf '\t')" read -r id b s; do [ -n "$id" ] || continue; printf '%s{"task":%s,"backlog":%s,"spec":%s}' "$sep" "$(js "$id")" "$(js "$b")" "$(js "$s")"; sep=","; done < "$MISMATCH"
  printf ']},"milestones":['
  sep=""; while IFS="$(printf '\t')" read -r mid mn mst mt nf d t pct; do
    [ -n "$mid" ] || continue
    pj="$pct"; [ "$pct" -ge 0 ] || pj=null
    printf '%s{"id":%s,"name":%s,"status":%s,"target":%s,"features":%s,"tasks_done":%s,"tasks_total":%s,"percent":%s}' \
      "$sep" "$(js "$mid")" "$(jsn "$mn")" "$(jsn "$mst")" "$(jsn "$mt")" "$nf" "$d" "$t" "$pj"; sep=","
  done < "$MS"
  printf '],"open_blockers":%s,"latest_session":%s,"learnings":%s,"knowledge_gaps":' "${blockers:-0}" "$(jsn "$latest")" "${learnings:-0}"
  jarr "$GAPS"
  if [ -n "$s_valid" ]; then printf ',"specs":{"valid":%s,"errors":%s,"warnings":%s}' "$s_valid" "${s_err:-0}" "${s_warn:-0}"; else printf ',"specs":null'; fi
  printf '}\n'
  exit 0
fi

# ================= Output: dashboard =================
bar() { # percent width
  local p="$1" w="${2:-20}" f i s=""
  f=$((p * w / 100)); i=0
  while [ $i -lt "$w" ]; do if [ $i -lt "$f" ]; then s="$s#"; else s="$s."; fi; i=$((i + 1)); done
  printf '[%s] %3d%%' "$s" "$p"
}
if [ "$FORMAT" = dashboard ]; then
  printf '%s · %s · health %s · v%s\n' "$p_project" "$p_phase" "$p_health" "$p_version"
  printf '%s\n' '------------------------------------------------------------------------'
  if [ -s "$MS" ]; then
    while IFS="$(printf '\t')" read -r mid mn mst mt nf d t pct; do
      if [ "$pct" -ge 0 ]; then
        printf '%-5s %-18.18s %s  %s/%s tasks · %s · %s\n' "$mid" "$mn" "$(bar "$pct" 20)" "$d" "$t" "$mst" "$mt"
      else
        printf '%-5s %-18.18s %-27s no tasks yet · %s · %s\n' "$mid" "$mn" '' "$mst" "$mt"
      fi
    done < "$MS"
  else
    echo 'Milestones: none'
  fi
  if [ "$n_tasks" -gt 0 ]; then
    active=$((n_tasks - ${cnt_CANCELLED:-0}))
    dp=0; [ "$active" -gt 0 ] && dp=$((cnt_DONE * 100 / active))
    printf 'Tasks %-18s %s  todo %s · doing %s · review/test %s · blocked %s\n' "$n_tasks" "$(bar "$dp" 20)" \
      "$((cnt_BACKLOG + cnt_READY))" "$cnt_IN_PROGRESS" "$((cnt_REVIEW + cnt_TESTING))" "$cnt_BLOCKED"
  else
    echo 'Tasks: none'
  fi
  printf '%s\n' '------------------------------------------------------------------------'
  if [ "$team" -eq 1 ] && [ -s "$TEAM" ]; then
    while IFS="$(printf '\t')" read -r h t s; do printf '%-12.12s %s — %s\n' "$h" "$t" "$s"; done < "$TEAM"
  else
    printf 'Focus: %s — %s\n' "$c_task" "$c_state"
  fi
  nx="$(head -n 1 "$NEXT")"; [ -z "$nx" ] || printf 'Next: %s\n' "$nx"
  ngap="$(grep -c . "$GAPS" || true)"
  specs_txt="no specs"; [ -n "$s_valid" ] && { [ "$s_valid" = true ] && specs_txt="valid" || specs_txt="INVALID"; specs_txt="$specs_txt ($s_err error(s), $s_warn warning(s))"; }
  printf 'Blockers %s · Specs %s · Knowledge gaps %s · Learnings %s\n' "${blockers:-0}" "$specs_txt" "${ngap:-0}" "${learnings:-0}"
  [ "$update_available" = true ] && printf 'Framework %s → %s available: /mobile:update\n' "$installed" "$FRAMEWORK_VERSION"
  exit 0
fi

# ================= Output: text =================
printf 'Project:        %s\n' "$p_project"
printf 'Phase:          %s\n' "$p_phase"
printf 'Health:         %s\n' "$p_health"
printf 'App version:    %s\n' "$p_version"
printf 'Milestone:      %s\n' "$p_milestone"
printf 'Status updated: %s\n' "$p_updated"
echo
if [ "$team" -eq 1 ]; then
  echo 'Team focus:'
  if [ -s "$TEAM" ]; then
    while IFS="$(printf '\t')" read -r h t s; do printf '  %-14s %s — %s\n' "$h" "$t" "$s"; done < "$TEAM"
  else
    echo '  (no tracking/focus/<handle>.md files yet)'
  fi
  printf 'Your focus file: %s\n' "${FOCUS#"$TARGET"/}"
fi
printf 'Current task:   %s\n' "$c_task"
printf 'Task state:     %s\n' "$c_state"
if [ -f "$FOCUS" ]; then
  echo 'Next actions:'
  awk '{ printf "  %d. %s\n", NR, $0 }' "$NEXT"
fi
echo
if [ -n "$eff" ]; then
  counts=""; for st in $STATES; do eval "v=\$cnt_$st"; counts="$counts $st=$v"; done
  printf 'Tasks:         %s\n' "$counts"
  so="$(printf '%s' "$spec_only" | tr '\n' ' ' | sed 's/ $//')"
  mm="$(awk -F'\t' '{ printf "%s (BACKLOG %s, tasks.md %s)\n", $1, $2, $3 }' "$MISMATCH" | tr '\n' ';' | sed 's/;$//; s/;/; /g')"
  [ -z "$so" ] || printf 'Not in BACKLOG: %s\n' "$so"
  [ -z "$mm" ] || printf 'State mismatch: %s\n' "$mm"
elif [ -f "$TR/BACKLOG.md" ]; then
  printf 'Tasks:          none\n'
fi
if [ -s "$MS" ]; then
  echo 'Milestones:'
  while IFS="$(printf '\t')" read -r mid mn mst mt nf d t pct; do
    p=""; [ "$pct" -ge 0 ] && p=" ($pct%)"
    printf '  %s %s [%s] target %s: %s feature(s), tasks %s/%s done%s\n' "$mid" "$mn" "$mst" "$mt" "$nf" "$d" "$t" "$p"
  done < "$MS"
fi
[ -f "$TR/BLOCKERS.md" ] && printf 'Open blockers:  %s\n' "${blockers:-0}"
printf 'Latest session: %s\n' "${latest:-none}"
echo
[ -f "$TARGET/docs/knowledge/LEARNINGS.md" ] && printf 'Learnings:      %s recorded\n' "${learnings:-0}"
if [ -s "$GAPS" ]; then
  echo 'Knowledge gaps:'
  sed 's/^/  /' "$GAPS"
else
  echo 'Knowledge gaps: none found'
fi
echo
[ -z "$profile" ] || printf 'Profile:        %s\n' "$profile"
[ -z "$preset" ] || printf 'Preset:         %s\n' "$preset"
[ -z "$tracker" ] || [ "$tracker" = none ] || printf 'Tracker:        %s (log: tracking/TRACKER-SYNC.md)\n' "$tracker"
if [ -n "$installed" ]; then
  printf 'Framework:      initialised with %s, plugin is %s' "$installed" "$FRAMEWORK_VERSION"
  if [ "$installed" != "$FRAMEWORK_VERSION" ]; then printf ' → run /mobile:update to review template changes'; fi
  printf '\n'
else
  printf 'Framework:      no .mobile-framework/config found (initialised manually or by an older version)\n'
fi
