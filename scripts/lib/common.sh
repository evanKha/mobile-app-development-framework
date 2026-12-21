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

# Company preset (ADR-0010): a folder whose templates/ mirrors the framework's templates/.
# Its files win over the framework's. Set by init --preset (config "preset=") or MOBILE_FW_PRESET.
PRESET_DIR="${PRESET_DIR:-}"
preset_load() { # config-file
  local p="${MOBILE_FW_PRESET:-}"
  [ -n "$p" ] || p="$(config_get "${1:-/nonexistent}" preset)"
  [ -n "$p" ] || { PRESET_DIR=""; return 0; }
  # A relative path in the config is relative to the project root.
  case "$p" in /*) ;; *) p="$(dirname "$(dirname "${1:-.}")")/$p" ;; esac
  [ -d "$p/templates" ] || die "preset not found or has no templates/: $p (set MOBILE_FW_PRESET to its path on this machine)"
  PRESET_DIR="$(cd "$p" && pwd)"
}

# List template-relative paths for a mode: scaffold files plus mode overlay files (deduplicated),
# from the framework and the preset.
template_paths() {
  local mode="$1" root
  for root in "$FRAMEWORK_ROOT" ${PRESET_DIR:+"$PRESET_DIR"}; do
    [ -d "$root/templates/scaffold" ] && (cd "$root/templates/scaffold" && find . -type f | sed 's|^\./||')
    [ -d "$root/templates/$mode" ] && (cd "$root/templates/$mode" && find . -type f | sed 's|^\./||')
    true
  done | LC_ALL=C sort -u
}

# Source template for a relative path in a mode. Order: preset mode overlay, preset scaffold,
# framework mode overlay, framework scaffold. Preset sources are prefixed "preset:".
template_source() {
  local mode="$1" rel="$2"
  if [ -n "$PRESET_DIR" ] && [ -f "$PRESET_DIR/templates/$mode/$rel" ]; then
    printf '%s\n' "preset:templates/$mode/$rel"
  elif [ -n "$PRESET_DIR" ] && [ -f "$PRESET_DIR/templates/scaffold/$rel" ]; then
    printf '%s\n' "preset:templates/scaffold/$rel"
  elif [ -f "$FRAMEWORK_ROOT/templates/$mode/$rel" ]; then
    printf '%s\n' "templates/$mode/$rel"
  else
    printf '%s\n' "templates/scaffold/$rel"
  fi
}

# Absolute path of a template_source value.
template_abs() {
  case "$1" in
    preset:*) printf '%s/%s\n' "$PRESET_DIR" "${1#preset:}" ;;
    *) printf '%s/%s\n' "$FRAMEWORK_ROOT" "$1" ;;
  esac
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
  { grep -E "^${key}=" "$file" || true; } | head -n 1 | cut -d= -f2-
}

# Team handle for per-person focus files (tracking/focus/<handle>.md):
# MOBILE_FW_USER, else git user.name, lowercased with non-alphanumerics as "-".
fw_handle() {
  local dir="${1:-.}" h="${MOBILE_FW_USER:-}"
  [ -n "$h" ] || h="$(git -C "$dir" config user.name 2>/dev/null || true)"
  printf '%s' "$h" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//'
}

# Linked planning repository (ADR-0011). A code repository names it with "planning=" in
# .mobile-framework/config (relative to the project root) or MOBILE_FW_PLANNING.
# Prints its absolute path, nothing when not linked; dies when configured but missing.
planning_dir() { # project-dir
  local t="$1" p="${MOBILE_FW_PLANNING:-}"
  [ -n "$p" ] || p="$(config_get "$t/.mobile-framework/config" planning)"
  [ -n "$p" ] || return 0
  case "$p" in /*) ;; *) p="$t/$p" ;; esac
  [ -f "$p/.mobile-framework/config" ] || die "planning repository not found: $p (set MOBILE_FW_PLANNING to its path on this machine)"
  (cd "$p" && pwd)
}

# Code repositories listed in a planning repository's tracking/REPOS.md:
# "name<TAB>absolute-or-unresolved path" per row (paths are relative to the planning repo).
planning_repos() { # planning-dir
  local pl="$1"
  [ -f "$pl/tracking/REPOS.md" ] || return 0
  awk -F'|' 'function trim(x){gsub(/^[[:space:]]+|[[:space:]]+$/,"",x); gsub(/`/,"",x); return x}
    /^\|/ { n = trim($2); p = trim($3)
      if (n == "" || n == "Repo" || n ~ /^-+$/ || p == "" || p ~ /^</) next
      print n "\t" p }' "$pl/tracking/REPOS.md" \
  | while IFS="$(printf '\t')" read -r n p; do
      case "$p" in /*) ;; *) p="$pl/$p" ;; esac
      if [ -d "$p" ]; then p="$(cd "$p" && pwd)"; fi
      printf '%s\t%s\n' "$n" "$p"
    done
}

# Relative path from directory $2 to path $1 (both absolute, no trailing slash).
relpath() {
  local to="$1" from="$2" common="$2" up=""
  while [ "${to#"$common"/}" = "$to" ] && [ "$to" != "$common" ]; do
    common="$(dirname "$common")"; up="../$up"
    [ "$common" = / ] && { printf '%s%s\n' "$up" "${to#/}"; return 0; }
  done
  if [ "$to" = "$common" ]; then printf '%s\n' "${up:-.}" | sed 's|/$||'; else printf '%s%s\n' "$up" "${to#"$common"/}"; fi
}
