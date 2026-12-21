#!/usr/bin/env bash
# Safely update framework-managed files in an initialised project (ADR-0006).
#
# Usage:
#   update.sh --target DIR                 # dry run: show what would change (default)
#   update.sh --target DIR --apply         # back up, then apply safe changes
#   update.sh --target DIR --list-backups
#   update.sh --target DIR --rollback STAMP
#
# Rules:
#   - Only files recorded with policy "managed" in .mobile-framework/managed-files.tsv are updated.
#   - A managed file the project customised is never overwritten: the new version is written
#     to .mobile-framework/updates/<version>/<path>.proposed for a manual merge.
#   - "seed" files (tracking, docs, CLAUDE.md, CHANGELOG.md) belong to the project and are never touched.
#   - New scaffold files are created only if the path does not exist.
# Exit codes: 0 success, 1 usage error, 2 project not initialised.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

TARGET="."; ACTION="dry-run"; STAMP=""
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --apply) ACTION="apply"; shift ;;
    --dry-run) ACTION="dry-run"; shift ;;
    --list-backups) ACTION="list"; shift ;;
    --rollback) ACTION="rollback"; STAMP="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done
TARGET="$(abs_dir "$TARGET")"
META="$TARGET/.mobile-framework"
TSV="$META/managed-files.tsv"
CFG="$META/config"
BACKUPS="$META/backups"

if [ ! -f "$TSV" ] || [ ! -f "$CFG" ]; then
  printf 'Not initialised by the framework: %s/.mobile-framework/{config,managed-files.tsv} missing.\n' "$TARGET"
  exit 2
fi

case "$ACTION" in
  list)
    if [ -d "$BACKUPS" ] && [ -n "$(ls -1 "$BACKUPS")" ]; then ls -1 "$BACKUPS" | LC_ALL=C sort; else echo "no backups"; fi
    exit 0 ;;
  rollback)
    [ -n "$STAMP" ] || die "--rollback needs a backup stamp (see --list-backups)"
    case "$STAMP" in *[!0-9TZ-]*) die "invalid backup stamp: $STAMP" ;; esac
    B="$BACKUPS/$STAMP"
    [ -d "$B/files" ] || die "backup not found: $B"
    newest="$(ls -1 "$BACKUPS" | LC_ALL=C sort | tail -n 1)"
    [ "$newest" = "$STAMP" ] || die "roll back newer backups first (newest is $newest); rollbacks must go newest to oldest"
    (cd "$B/files" && find . -type f | sed 's|^\./||') | while IFS= read -r rel; do
      mkdir -p "$(dirname "$TARGET/$rel")"
      cp "$B/files/$rel" "$TARGET/$rel"
      printf 'RESTORE  %s\n' "$rel"
    done
    if [ -f "$B/created.tsv" ]; then
      while IFS="$(printf '\t')" read -r rel sha; do
        [ -n "$rel" ] || continue
        if [ -f "$TARGET/$rel" ] && [ "$(sha256_file "$TARGET/$rel")" = "$sha" ]; then
          rm "$TARGET/$rel"; printf 'REMOVE   %s (created by the update, unchanged since)\n' "$rel"
        elif [ -f "$TARGET/$rel" ]; then
          printf 'KEEP     %s (created by the update but edited since; remove manually if unwanted)\n' "$rel"
        fi
      done < "$B/created.tsv"
    fi
    mkdir -p "$BACKUPS/.rolled-back" && mv "$B" "$BACKUPS/.rolled-back/$STAMP"
    echo "Rollback to state before $STAMP complete. Backup moved to .mobile-framework/backups/.rolled-back/$STAMP"
    exit 0 ;;
esac

P_NAME="$(config_get "$CFG" project_name)"
P_MODE="$(config_get "$CFG" mode)"
P_PLATFORMS="$(config_get "$CFG" platforms)"
P_DATE="$(date -u +%Y-%m-%d)"
installed="$(config_get "$CFG" framework_version)"
case "$P_MODE" in greenfield|brownfield|planning) ;; *) die "config has invalid mode: '$P_MODE'" ;; esac
preset_load "$CFG"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/mobile-update.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
PLAN="$TMP/plan.tsv"   # action \t rel \t rendered-file
: > "$PLAN"
i=0
prefix=""; [ "$ACTION" = apply ] || prefix="[dry-run] "
printf '%sProject %s: framework %s → %s\n\n' "$prefix" "$P_NAME" "${installed:-unknown}" "$FRAMEWORK_VERSION"

n_seed=0
# Existing managed entries.
while IFS="$(printf '\t')" read -r rel src recorded policy ver; do
  case "$rel" in ''|'#'*) continue ;; esac
  if [ "$policy" != managed ]; then n_seed=$((n_seed + 1)); continue; fi
  i=$((i + 1)); out="$TMP/r$i"
  tsrc="$(template_source "$P_MODE" "$rel")"
  if [ ! -f "$(template_abs "$tsrc")" ]; then
    printf '%sORPHAN   %s (template no longer shipped; left unchanged)\n' "$prefix" "$rel"; continue
  fi
  render_template "$(template_abs "$tsrc")" > "$out"
  if [ ! -f "$TARGET/$rel" ]; then
    printf '%sMISSING  %s (deleted in the project; not recreated — re-run init to restore)\n' "$prefix" "$rel"; continue
  fi
  current="$(sha256_file "$TARGET/$rel")"
  if cmp -s "$out" "$TARGET/$rel"; then
    printf '%sCURRENT  %s\n' "$prefix" "$rel"
  elif [ "$current" = "$recorded" ]; then
    printf '%sUPDATE   %s (unmodified since init; safe to replace)\n' "$prefix" "$rel"
    printf 'update\t%s\t%s\n' "$rel" "$out" >> "$PLAN"
  else
    printf '%sPROPOSE  %s (customised in the project; new version → .mobile-framework/updates/%s/%s.proposed)\n' "$prefix" "$rel" "$FRAMEWORK_VERSION" "$rel"
    printf 'propose\t%s\t%s\n' "$rel" "$out" >> "$PLAN"
  fi
done < "$TSV"

# Scaffold files added in newer framework versions.
while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  cut -f1 "$TSV" | grep -Fxq "$rel" && continue
  [ "$rel" = "CLAUDE.md" ] && continue
  [ -e "$TARGET/$rel" ] && continue
  i=$((i + 1)); out="$TMP/r$i"
  render_template "$(template_abs "$(template_source "$P_MODE" "$rel")")" > "$out"
  printf '%sNEW      %s (new in this framework version; created only because the path is free)\n' "$prefix" "$rel"
  printf 'create\t%s\t%s\n' "$rel" "$out" >> "$PLAN"
done <<EOF
$(template_paths "$P_MODE")
EOF

printf '\n%s%d project-owned (seed) files are never updated.\n' "$prefix" "$n_seed"
changes="$(grep -c '' "$PLAN" || true)"
if [ "$ACTION" != apply ]; then
  printf 'No files were written. Re-run with --apply after approval. %s change(s) pending.\n' "$changes"
  exit 0
fi
if [ "$changes" -eq 0 ] && [ "$installed" = "$FRAMEWORK_VERSION" ]; then
  echo "Nothing to apply."; exit 0
fi

stamp="$(date -u +%Y%m%dT%H%M%SZ)"
n=1; base="$stamp"
while [ -e "$BACKUPS/$stamp" ] || [ -e "$BACKUPS/.rolled-back/$stamp" ]; do n=$((n + 1)); stamp="$base-$n"; done
B="$BACKUPS/$stamp"
mkdir -p "$B/files/.mobile-framework"
cp "$TSV" "$B/files/.mobile-framework/managed-files.tsv"
cp "$CFG" "$B/files/.mobile-framework/config"
: > "$B/created.tsv"

while IFS="$(printf '\t')" read -r act rel out; do
  case "$act" in
    update)
      mkdir -p "$(dirname "$B/files/$rel")"; cp "$TARGET/$rel" "$B/files/$rel"
      cp "$out" "$TARGET/$rel"
      new_sha="$(sha256_file "$TARGET/$rel")"
      awk -v r="$rel" -v s="$new_sha" -v v="$FRAMEWORK_VERSION" 'BEGIN{FS=OFS="\t"} $1==r{$3=s;$5=v} {print}' "$TSV" > "$TMP/tsv" && cp "$TMP/tsv" "$TSV"
      printf 'UPDATED  %s\n' "$rel" ;;
    propose)
      dest="$META/updates/$FRAMEWORK_VERSION/$rel.proposed"
      mkdir -p "$(dirname "$dest")"; cp "$out" "$dest"
      printf 'PROPOSED %s → %s\n' "$rel" "${dest#$TARGET/}" ;;
    create)
      mkdir -p "$(dirname "$TARGET/$rel")"; cp "$out" "$TARGET/$rel"
      new_sha="$(sha256_file "$TARGET/$rel")"
      printf '%s\t%s\n' "$rel" "$new_sha" >> "$B/created.tsv"
      printf '%s\t%s\t%s\t%s\t%s\n' "$rel" "$(template_source "$P_MODE" "$rel")" "$new_sha" "$(file_policy "$rel")" "$FRAMEWORK_VERSION" >> "$TSV"
      printf 'CREATED  %s\n' "$rel" ;;
  esac
done < "$PLAN"

sed "s|^framework_version=.*|framework_version=$FRAMEWORK_VERSION|" "$CFG" > "$TMP/cfg" && cp "$TMP/cfg" "$CFG"
printf '\nBackup: .mobile-framework/backups/%s  (undo with --rollback %s)\n' "$stamp" "$stamp"
