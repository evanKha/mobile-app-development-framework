#!/usr/bin/env bash
# Show or set the project's skill profile (ADR-0010): which /mobile:* skill groups are turned off.
# A profile is written as Claude Code permission deny rules, Skill(mobile:<name>) and
# Skill(mobile:<name> *), in the project's shared .claude/settings.json, and as "profile=" in
# .mobile-framework/config. Other settings and other deny rules are kept.
#
# Usage:
#   profile.sh --target DIR                      # show the current profile and its deny rules
#   profile.sh --target DIR --list               # list profiles
#   profile.sh --target DIR --set NAME[,NAME]    # dry run: show the change (default)
#   profile.sh --target DIR --set NAME --apply   # write it
# Exit codes: 0 success, 1 usage error, 2 project not initialised,
#             3 settings.json exists and jq is missing: add the printed rules by hand.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

TARGET="."; SET=""; APPLY=0; LIST=0
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --set) SET="${2:-}"; shift 2 ;;
    --apply) APPLY=1; shift ;;
    --list) LIST=1; shift ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done

# Groups. Core skills (project-init, status, update, handoff, feature, bugfix, implementation,
# code-review, test, security, audit, architect, design, prd, migrate, release, monitor, maintain,
# performance-audit) are never turned off by a profile.
profile_skills() {
  case "$1" in
    full) echo "" ;;
    no-store) echo "app-store-preparation ios-deployment android-deployment deploy" ;;
    no-discovery) echo "idea research product-review" ;;
    no-backend) echo "api-design database-design" ;;
    lean) echo "app-store-preparation ios-deployment android-deployment deploy idea research product-review" ;;
    *) return 1 ;;
  esac
}
profile_help() {
  cat <<'EOF'
full          every skill on (default)
no-store      the team does not publish to the stores: off deploy, app-store-preparation, ios-deployment, android-deployment (release planning stays)
no-discovery  product discovery happens elsewhere: off idea, research, product-review
no-backend    another team owns the backend: off api-design, database-design
lean          no-store + no-discovery
Combine with commas, e.g. --set no-store,no-backend
EOF
}
if [ "$LIST" -eq 1 ]; then profile_help; exit 0; fi

TARGET="$(abs_dir "$TARGET")"
CFG="$TARGET/.mobile-framework/config"
SETTINGS="$TARGET/.claude/settings.json"
[ -f "$CFG" ] || { printf 'Not initialised by the framework: %s/.mobile-framework/config missing.\n' "$TARGET"; exit 2; }
have_jq=0; [ -z "${MOBILE_FW_NO_JQ:-}" ] && command -v jq >/dev/null 2>&1 && have_jq=1

current_rules() {
  [ -f "$SETTINGS" ] || return 0
  grep -oE '"Skill\(mobile:[a-z-]+( \*)?\)"' "$SETTINGS" | tr -d '"' || true
}

if [ -z "$SET" ]; then
  cur="$(config_get "$CFG" profile)"
  printf 'Profile: %s\n' "${cur:-full (not set)}"
  r="$(current_rules)"
  if [ -n "$r" ]; then printf 'Deny rules in .claude/settings.json:\n'; printf '%s\n' "$r" | sed 's/^/  /'; else echo 'Deny rules in .claude/settings.json: none for /mobile:* skills'; fi
  exit 0
fi

skills=""
for p in $(printf '%s' "$SET" | tr ',' ' '); do
  s="$(profile_skills "$p")" || die "unknown profile: $p (see --list)"
  skills="$skills $s"
done
skills="$(printf '%s\n' $skills | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//')"

prefix=""; [ "$APPLY" -eq 1 ] || prefix="[dry-run] "
printf '%sProfile %s → %s\n' "$prefix" "$SET" "${skills:-no skills turned off}"
old="$(current_rules | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
add=""; for s in $skills; do add="${add:+$add, }Skill(mobile:$s), Skill(mobile:$s *)"; done
printf '%sRemove: %s\n' "$prefix" "${old:-none}"
printf '%sAdd:    %s\n' "$prefix" "${add:-none}"

write_new() { # build settings.json from scratch
  printf '{\n  "permissions": {\n    "deny": ['
  local sep="" s
  for s in $skills; do
    printf '%s\n      "Skill(mobile:%s)",\n      "Skill(mobile:%s *)"' "$sep" "$s" "$s"; sep=","
  done
  [ -z "$sep" ] && printf ']\n' || printf '\n    ]\n'
  printf '  }\n}\n'
}

if [ "$APPLY" -ne 1 ]; then
  echo "No files were written. Re-run with --apply after approval."
  exit 0
fi

mkdir -p "$TARGET/.claude"
if [ -f "$SETTINGS" ] && [ "$have_jq" -eq 1 ]; then
  json_rules="$(for s in $skills; do printf '"Skill(mobile:%s)"\n"Skill(mobile:%s *)"\n' "$s" "$s"; done | jq -s '.')"
  tmp="$(mktemp "${TMPDIR:-/tmp}/profile.XXXXXX")"
  jq --argjson add "$json_rules" '
    .permissions = (.permissions // {})
    | .permissions.deny = (((.permissions.deny // []) | map(select(test("^Skill\\(mobile:") | not))) + $add)' "$SETTINGS" > "$tmp" \
    || { rm -f "$tmp"; die ".claude/settings.json is not valid JSON; nothing written"; }
  mv "$tmp" "$SETTINGS"
elif [ -f "$SETTINGS" ]; then
  echo "jq is not installed and .claude/settings.json exists: edit it by hand."
  echo "Remove every \"Skill(mobile:…)\" entry from permissions.deny, then add:"
  [ -n "$skills" ] || echo "  nothing"
  for s in $skills; do printf '  "Skill(mobile:%s)", "Skill(mobile:%s *)"\n' "$s" "$s"; done
  exit 3
else
  write_new > "$SETTINGS"
fi

if grep -qE '^profile=' "$CFG"; then
  tmp="$(mktemp "${TMPDIR:-/tmp}/profile.XXXXXX")"
  sed "s/^profile=.*/profile=$SET/" "$CFG" > "$tmp" && mv "$tmp" "$CFG"
else
  printf 'profile=%s\n' "$SET" >> "$CFG"
fi
printf 'Wrote .claude/settings.json and .mobile-framework/config (profile=%s). Restart Claude Code sessions to load the rules.\n' "$SET"
