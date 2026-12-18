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
FOCUS="$TR/CURRENT-FOCUS.md"
if [ -d "$TR/focus" ]; then
  me="$(fw_handle "$TARGET")"
  [ -n "$me" ] && [ -f "$TR/focus/$me.md" ] && FOCUS="$TR/focus/$me.md"
  echo 'Team focus:'
  nf=0
  for f in "$TR"/focus/*.md; do
    [ -f "$f" ] || continue
    case "$(basename "$f")" in README.md|_*) continue ;; esac
    nf=$((nf + 1))
    printf '  %-14s %s — %s\n' "$(basename "$f" .md)" "$(field "$f" 'Current task')" "$(field "$f" State)"
  done
  [ "$nf" -gt 0 ] || echo '  (no tracking/focus/<handle>.md files yet)'
  printf 'Your focus file: %s\n' "${FOCUS#"$TARGET"/}"
fi
printf 'Current task:   %s\n' "$(field "$FOCUS" 'Current task')"
printf 'Task state:     %s\n' "$(field "$FOCUS" State)"
if [ -f "$FOCUS" ]; then
  echo 'Next actions:'
  awk '/^## Next actions/{f=1;next} /^## /{f=0} f && /^[0-9]+\./{print "  " $0}' "$FOCUS"
fi
echo

# ---------- Tasks: BACKLOG rows merged with specs/features/*/tasks.md records ----------
TASKS_TMP="$(mktemp "${TMPDIR:-/tmp}/mobile-status.XXXXXX")"
trap 'rm -f "$TASKS_TMP"' EXIT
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
if [ -n "$eff" ]; then
  counts=""
  for st in BACKLOG READY IN_PROGRESS REVIEW TESTING DONE BLOCKED CANCELLED; do
    n="$(printf '%s\n' "$eff" | awk -F'\t' -v s="$st" '$2==s' | wc -l | tr -d ' ')"
    counts="$counts $st=$n"
  done
  printf 'Tasks:         %s\n' "$counts"
  spec_only="$(awk -F'\t' '$4=="backlog"{b[$1]=1} $4=="spec"{sp[$1]=1} END{for(k in sp) if(!(k in b)) print k}' "$TASKS_TMP" | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
  mismatch="$(awk -F'\t' '$4=="backlog"{b[$1]=$2} $4=="spec"{if(($1 in b) && b[$1]!=$2 && $2!="") printf "%s (BACKLOG %s, tasks.md %s)\n", $1, b[$1], $2}' "$TASKS_TMP" | LC_ALL=C sort -u | tr '\n' ';' | sed 's/;$//; s/;/; /g')"
  [ -z "$spec_only" ] || printf 'Not in BACKLOG: %s\n' "$spec_only"
  [ -z "$mismatch" ] || printf 'State mismatch: %s\n' "$mismatch"
elif [ -f "$TR/BACKLOG.md" ]; then
  printf 'Tasks:          none\n'
fi

# ---------- Milestone progress (scope features → their tasks) ----------
if [ -f "$TR/MILESTONES.md" ] && grep -qE '^\|[[:space:]]*M-[0-9]+' "$TR/MILESTONES.md"; then
  echo 'Milestones:'
  awk -F'|' "$trim_awk"' $2 ~ /^[[:space:]]*M-[0-9]+[[:space:]]*$/ { printf "%s\t%s\t%s\t%s\t%s\n", trim($2), trim($3), trim($4), trim($5), trim($6) }' "$TR/MILESTONES.md" \
  | while IFS="$(printf '\t')" read -r mid mname mscope mtarget mstatus; do
      feats="$(printf '%s' "$mscope" | grep -oE 'FEAT-[0-9]+' | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//' || true)"
      nf=0; total=0; done_n=0
      for f in $feats; do
        nf=$((nf + 1))
        t="$(printf '%s\n' "$eff" | awk -F'\t' -v f="$f" '$3==f && $2!="CANCELLED"' | wc -l | tr -d ' ')"
        d="$(printf '%s\n' "$eff" | awk -F'\t' -v f="$f" '$3==f && $2=="DONE"' | wc -l | tr -d ' ')"
        total=$((total + t)); done_n=$((done_n + d))
      done
      if [ "$total" -gt 0 ]; then pct=" ($((done_n * 100 / total))%)"; else pct=""; fi
      printf '  %s %s [%s] target %s: %s feature(s), tasks %s/%s done%s\n' "$mid" "${mname:-—}" "${mstatus:-—}" "${mtarget:-—}" "$nf" "$done_n" "$total" "$pct"
    done
fi
if [ -f "$TR/BLOCKERS.md" ]; then
  printf 'Open blockers:  %s\n' "$(grep -cE '^\|[[:space:]]*BLK-[0-9]+.*\|[[:space:]]*OPEN[[:space:]]*\|' "$TR/BLOCKERS.md" 2>/dev/null || true)"
fi
latest="$(ls -1 "$TR/sessions" 2>/dev/null | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}.*\.md$' | LC_ALL=C sort | tail -n 1 || true)"
printf 'Latest session: %s\n' "${latest:-none}"
echo

# ---------- Project knowledge: missing or possibly stale (git history, read-only) ----------
knowledge=""
kadd() { knowledge="${knowledge}  $1"$'\n'; }
has_source="$(find "$TARGET" -maxdepth 4 \( -name node_modules -o -name .git -o -name Pods -o -name build -o -name docs -o -name tracking -o -name specs -o -name plans \) -prune -o -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.swift' -o -name '*.kt' -o -name '*.java' -o -name '*.dart' \) -print 2>/dev/null | head -n 1 || true)"
done_count="$(printf '%s\n' "${eff:-}" | awk -F'\t' '$2=="DONE"' | wc -l | tr -d ' ')"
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
if [ -f "$TARGET/docs/knowledge/LEARNINGS.md" ]; then
  nl="$(grep -cE '^\|[[:space:]]*L-[0-9]+' "$TARGET/docs/knowledge/LEARNINGS.md" 2>/dev/null || true)"
  printf 'Learnings:      %s recorded\n' "${nl:-0}"
fi
if [ -n "$knowledge" ]; then
  echo 'Knowledge gaps:'
  printf '%s' "$knowledge"
else
  echo 'Knowledge gaps: none found'
fi
echo

if [ -n "$installed" ]; then
  printf 'Framework:      initialised with %s, plugin is %s' "$installed" "$FRAMEWORK_VERSION"
  if [ "$installed" != "$FRAMEWORK_VERSION" ]; then printf ' → run /mobile:update to review template changes'; fi
  printf '\n'
else
  printf 'Framework:      no .mobile-framework/config found (initialised manually or by an older version)\n'
fi
