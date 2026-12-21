#!/usr/bin/env bash
# Initialise the framework's project knowledge structure in an application repository.
#
# Usage:
#   init.sh --target DIR --mode greenfield|brownfield|planning [--name NAME] [--platforms "a b"] [--preset DIR] [--planning DIR] [--apply]
#   --mode planning: a planning-only repository shared by several code repositories (ADR-0011).
#   --planning DIR: link this code repository to a planning repository (read-only from here).
#   --preset DIR: company preset whose templates/ override the framework's (ADR-0010).
#
# Default is a DRY RUN: it prints the plan and writes nothing.
# With --apply it is CREATE-ONLY: an existing file is never overwritten.
#   - Existing CLAUDE.md / .claude/CLAUDE.md is kept untouched.
#   - A new CLAUDE.md imports AGENTS.md when AGENTS.md exists (so it keeps loading).
#   - An existing framework-managed file that differs gets a *.proposed copy instead.
# Exit codes: 0 success, 1 usage or environment error.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/lib/common.sh"

TARGET=""; MODE=""; NAME=""; PLATFORMS=""; APPLY=0; PRESET=""; PLANNING=""
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --mode) MODE="${2:-}"; shift 2 ;;
    --name) NAME="${2:-}"; shift 2 ;;
    --platforms) PLATFORMS="${2:-}"; shift 2 ;;
    --preset) PRESET="${2:-}"; shift 2 ;;
    --planning) PLANNING="${2:-}"; shift 2 ;;
    --apply) APPLY=1; shift ;;
    --dry-run) APPLY=0; shift ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done

[ -n "$TARGET" ] || die "--target is required"
case "$MODE" in greenfield|brownfield|planning) ;; *) die "--mode must be greenfield, brownfield or planning" ;; esac
TARGET="$(abs_dir "$TARGET")"
[ "$TARGET" != "$FRAMEWORK_ROOT" ] || die "refusing to initialise the framework repository itself"
[ -w "$TARGET" ] || die "target is not writable: $TARGET"
if [ -n "$PRESET" ]; then
  [ -d "$PRESET/templates" ] || die "preset not found or has no templates/: $PRESET"
  MOBILE_FW_PRESET="$(cd "$PRESET" && pwd)"; export MOBILE_FW_PRESET
fi
preset_load "$TARGET/.mobile-framework/config"
# Stored relative to the project when the preset lives inside it (portable for the team).
PRESET_REC="${PRESET_DIR#"$TARGET"/}"
PLANNING_REC=""
if [ -n "$PLANNING" ]; then
  [ "$MODE" != planning ] || die "--planning links a code repository; a planning repository cannot link to another"
  [ -f "$PLANNING/.mobile-framework/config" ] || die "not an initialised planning repository: $PLANNING"
  [ "$(config_get "$PLANNING/.mobile-framework/config" mode)" = planning ] || die "$PLANNING was not initialised with --mode planning"
  PLANNING_ABS="$(cd "$PLANNING" && pwd)"
  # Relative path from the project when possible (sibling checkouts and submodules stay portable).
  PLANNING_REC="$(relpath "$PLANNING_ABS" "$TARGET")"
fi

if [ -z "$PLATFORMS" ]; then
  PLATFORMS="$("$SCRIPT_DIR/detect-platform.sh" --target "$TARGET" | sed -n 's/^platforms: //p')"
fi
[ -n "$NAME" ] || NAME="$(basename "$TARGET")"

P_NAME="$NAME"; P_MODE="$MODE"; P_PLATFORMS="$PLATFORMS"
P_DATE="$(date -u +%Y-%m-%d)"

META_DIR="$TARGET/.mobile-framework"
TSV="$META_DIR/managed-files.tsv"
CONFIG="$META_DIR/config"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/mobile-init.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

n_create=0; n_skip=0; n_keep=0; n_propose=0
prefix=""; [ "$APPLY" -eq 1 ] || prefix="[dry-run] "

say() { printf '%s%-8s %s\n' "$prefix" "$1" "$2"; }

record() { # rel source sha policy
  [ "$APPLY" -eq 1 ] || return 0
  mkdir -p "$META_DIR"
  if [ ! -f "$TSV" ]; then
    printf '# path\ttemplate\tsha256_at_write\tpolicy\tframework_version\n' > "$TSV"
  fi
  if ! cut -f1 "$TSV" | grep -Fxq "$1"; then
    printf '%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" "$FRAMEWORK_VERSION" >> "$TSV"
  fi
}

write_file() { # src_rendered dest
  [ "$APPLY" -eq 1 ] || return 0
  mkdir -p "$(dirname "$2")"
  cp "$1" "$2"
}

printf '%sTarget: %s\n%sMode: %s · Platforms: %s · Framework: %s%s%s\n\n' "$prefix" "$TARGET" "$prefix" "$MODE" "$PLATFORMS" "$FRAMEWORK_VERSION" "${PRESET_DIR:+ · Preset: $PRESET_DIR}" "${PLANNING_REC:+ · Planning: $PLANNING_REC}"

while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  src="$(template_source "$MODE" "$rel")"
  policy="$(file_policy "$rel")"
  rendered="$TMP/rendered"
  render_template "$(template_abs "$src")" > "$rendered"
  dest="$TARGET/$rel"

  if [ "$rel" = "CLAUDE.md" ]; then
    if [ -f "$TARGET/CLAUDE.md" ] || [ -f "$TARGET/.claude/CLAUDE.md" ]; then
      say KEEP "CLAUDE.md (existing project instructions preserved; framework rules load from .claude/rules/mobile-framework.md)"
      n_keep=$((n_keep + 1)); continue
    fi
    if [ -f "$TARGET/AGENTS.md" ]; then
      { printf '@AGENTS.md\n\n'; cat "$rendered"; } > "$TMP/claude"
      mv "$TMP/claude" "$rendered"
      say CREATE "CLAUDE.md (imports existing AGENTS.md so it keeps loading)"
    else
      say CREATE "CLAUDE.md"
    fi
    write_file "$rendered" "$dest"; record "$rel" "$src" "$(sha256_file "$rendered")" "$policy"
    n_create=$((n_create + 1)); continue
  fi

  if [ -e "$dest" ]; then
    if [ -f "$dest" ] && cmp -s "$rendered" "$dest"; then
      say SKIP "$rel (identical)"; n_skip=$((n_skip + 1))
    elif [ "$policy" = managed ]; then
      say PROPOSE "$rel exists and differs → .mobile-framework/proposals/$rel.proposed"
      if [ "$APPLY" -eq 1 ]; then
        mkdir -p "$(dirname "$META_DIR/proposals/$rel")"
        cp "$rendered" "$META_DIR/proposals/$rel.proposed"
      fi
      n_propose=$((n_propose + 1))
    else
      say SKIP "$rel (exists; kept unchanged)"; n_skip=$((n_skip + 1))
    fi
    continue
  fi

  say CREATE "$rel"
  write_file "$rendered" "$dest"; record "$rel" "$src" "$(sha256_file "$rendered")" "$policy"
  n_create=$((n_create + 1))
done <<EOF
$(template_paths "$MODE")
EOF

if [ "$APPLY" -eq 1 ]; then
  mkdir -p "$META_DIR"
  if [ ! -f "$CONFIG" ]; then
    {
      printf '# Mobile App Development Framework project config (KEY=VALUE, not executed)\n'
      printf 'project_name=%s\n' "$NAME"
      printf 'mode=%s\n' "$MODE"
      printf 'platforms=%s\n' "$PLATFORMS"
      printf 'framework_version=%s\n' "$FRAMEWORK_VERSION"
      printf 'initialized=%s\n' "$P_DATE"
      [ -z "$PRESET_REC" ] || printf 'preset=%s\n' "$PRESET_REC"
      [ -z "$PLANNING_REC" ] || printf 'planning=%s\n' "$PLANNING_REC"
    } > "$CONFIG"
    say CREATE ".mobile-framework/config"
  else
    say SKIP ".mobile-framework/config (exists; re-run creates missing files only)"
    if [ -n "$PRESET_REC" ] && [ -z "$(config_get "$CONFIG" preset)" ]; then
      printf 'preset=%s\n' "$PRESET_REC" >> "$CONFIG"; say UPDATE ".mobile-framework/config (preset=$PRESET_REC)"
    fi
    if [ -n "$PLANNING_REC" ] && [ -z "$(config_get "$CONFIG" planning)" ]; then
      printf 'planning=%s\n' "$PLANNING_REC" >> "$CONFIG"; say UPDATE ".mobile-framework/config (planning=$PLANNING_REC)"
    fi
  fi
  [ -f "$META_DIR/.gitignore" ] || printf 'backups/\n' > "$META_DIR/.gitignore"
fi

if [ -n "$PRESET_DIR" ] && [ -f "$PRESET_DIR/preset.conf" ]; then
  pname="$(config_get "$PRESET_DIR/preset.conf" name)"; pprof="$(config_get "$PRESET_DIR/preset.conf" profile)"
  printf '%sPreset: %s%s\n' "$prefix" "${pname:-$(basename "$PRESET_DIR")}" "${pprof:+ · suggests profile $pprof (scripts/profile.sh --set $pprof, after approval)}"
fi
printf '\n%sSummary: %d create, %d skip, %d keep, %d propose\n' "$prefix" "$n_create" "$n_skip" "$n_keep" "$n_propose"
if [ "$APPLY" -eq 0 ]; then
  printf 'No files were written. Re-run with --apply after approval (gate GI).\n'
fi
