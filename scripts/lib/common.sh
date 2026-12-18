#!/usr/bin/env bash
# Shared helpers for framework scripts. Source it; do not execute it.
# Portable to macOS bash 3.2 (no associative arrays, no mapfile).

FRAMEWORK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FRAMEWORK_VERSION="$(tr -d '[:space:]' < "$FRAMEWORK_ROOT/VERSION" 2>/dev/null || echo unknown)"

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
warn() { printf 'warning: %s\n' "$*" >&2; }

# sha256 of a file, hex only.
sha256_file() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    die "need shasum or sha256sum"
  fi
}

# Resolve an existing directory to an absolute path.
abs_dir() {
  [ -d "$1" ] || die "not a directory: $1"
  (cd "$1" && pwd)
}

# Escape a string for use as a sed replacement (delimiter |).
sed_escape() {
  printf '%s' "$1" | sed -e 's/[\\|&]/\\&/g'
}

# Render a template file to stdout, substituting {{PLACEHOLDERS}}.
# Uses globals: P_NAME P_DATE P_MODE P_PLATFORMS
render_template() {
  sed -e "s|{{PROJECT_NAME}}|$(sed_escape "$P_NAME")|g" \
      -e "s|{{DATE}}|$(sed_escape "$P_DATE")|g" \
      -e "s|{{MODE}}|$(sed_escape "$P_MODE")|g" \
      -e "s|{{PLATFORMS}}|$(sed_escape "$P_PLATFORMS")|g" \
      -e "s|{{FRAMEWORK_VERSION}}|$(sed_escape "$FRAMEWORK_VERSION")|g" \
      "$1"
}

# List template-relative paths for a mode: scaffold files plus mode overlay files (deduplicated).
template_paths() {
  local mode="$1"
  {
    (cd "$FRAMEWORK_ROOT/templates/scaffold" && find . -type f | sed 's|^\./||')
    if [ -d "$FRAMEWORK_ROOT/templates/$mode" ]; then
      (cd "$FRAMEWORK_ROOT/templates/$mode" && find . -type f | sed 's|^\./||')
    fi
  } | LC_ALL=C sort -u
}

# Source template for a relative path in a mode (overlay wins).
template_source() {
  local mode="$1" rel="$2"
  if [ -f "$FRAMEWORK_ROOT/templates/$mode/$rel" ]; then
    printf '%s\n' "templates/$mode/$rel"
  else
    printf '%s\n' "templates/scaffold/$rel"
  fi
}

# Ownership policy: "managed" files may be updated by update.sh when unmodified;
# "seed" files belong to the project after creation and are never updated.
file_policy() {
  case "$1" in
    .claude/rules/mobile-framework.md) echo managed ;;
    *) echo seed ;;
  esac
}

# Read KEY=VALUE from a config file without executing it.
config_get() {
  local file="$1" key="$2"
  [ -f "$file" ] || return 0
  grep -E "^${key}=" "$file" | head -n 1 | cut -d= -f2-
}

# Team handle for per-person focus files (tracking/focus/<handle>.md):
# MOBILE_FW_USER, else git user.name, lowercased with non-alphanumerics as "-".
fw_handle() {
  local dir="${1:-.}" h="${MOBILE_FW_USER:-}"
  [ -n "$h" ] || h="$(git -C "$dir" config user.name 2>/dev/null || true)"
  printf '%s' "$h" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//'
}
