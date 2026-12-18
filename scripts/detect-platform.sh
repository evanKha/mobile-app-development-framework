#!/usr/bin/env bash
# Detect mobile platforms in a project directory. Read-only.
#
# Usage: detect-platform.sh [--target DIR] [--format text|json]
# Output (text): one "key: value" per line, then "evidence:" lines.
# Keys include platforms (stacks with an adapter), unsupported (recognised stacks without
# an adapter, e.g. cordova, dotnet-maui, kotlin-multiplatform) and monorepo (yes/no).
# Exit codes: 0 success, 1 usage/error.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

TARGET="."
FORMAT="text"
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --format) FORMAT="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done
case "$FORMAT" in text|json) ;; *) die "--format must be text or json" ;; esac
TARGET="$(abs_dir "$TARGET")"

# find wrapper that skips dependency, build and VCS folders. Extra args are the match expression.
scan() {
  find "$TARGET" -maxdepth 4 \( -name node_modules -o -name Pods -o -name .git -o -name build \
    -o -name DerivedData -o -name .gradle -o -name .dart_tool -o -name dist -o -name www \
    -o -name .expo -o -name vendor -o -name .mobile-framework \) -prune -o "$@" -print 2>/dev/null || true
}

platforms=""
evidence=""
add_platform() { case " $platforms " in *" $1 "*) ;; *) platforms="${platforms:+$platforms }$1" ;; esac; }
add_evidence() { evidence="${evidence}$1"$'\n'; }

# Version of a dependency in package.json (declared range, as written).
pkg_version() {
  # Works for single-line and multi-line JSON. Uses jq when available.
  if [ -z "${MOBILE_FW_NO_JQ:-}" ] && command -v jq >/dev/null 2>&1; then
    jq -r --arg n "$1" '(.dependencies[$n] // .devDependencies[$n] // empty)' "$TARGET/package.json" 2>/dev/null | head -n 1
    return 0
  fi
  local re
  re="$(printf '%s' "$1" | sed 's/[.[\*^$]/\\&/g')"
  grep -o "\"$re\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" "$TARGET/package.json" 2>/dev/null | head -n 1 | sed 's/.*:[[:space:]]*"\(.*\)"$/\1/' || true
}

cap_version=""; rn_version=""; expo_version=""; flutter_sdk=""

# --- Capacitor ---
for f in capacitor.config.ts capacitor.config.js capacitor.config.json; do
  if [ -f "$TARGET/$f" ]; then add_platform capacitor; add_evidence "capacitor: $f"; fi
done
if [ -f "$TARGET/package.json" ]; then
  v="$(pkg_version '@capacitor/core')"
  if [ -n "$v" ]; then add_platform capacitor; cap_version="$v"; add_evidence "capacitor: package.json @capacitor/core $v"; fi
  # --- React Native / Expo ---
  v="$(pkg_version 'react-native')"
  if [ -n "$v" ]; then add_platform react-native; rn_version="$v"; add_evidence "react-native: package.json react-native $v"; fi
  v="$(pkg_version 'expo')"
  if [ -n "$v" ]; then expo_version="$v"; add_evidence "react-native: package.json expo $v (heuristic: Expo-managed or Expo modules)"; fi
fi

# --- Flutter ---
if [ -f "$TARGET/pubspec.yaml" ] && grep -Eq '^[[:space:]]+sdk:[[:space:]]*flutter[[:space:]]*$' "$TARGET/pubspec.yaml"; then
  add_platform flutter
  flutter_sdk="$(sed -n 's/^[[:space:]]*sdk:[[:space:]]*["'\'']\{0,1\}\([^"'\'']*\)["'\'']\{0,1\}[[:space:]]*$/\1/p' "$TARGET/pubspec.yaml" | grep -v '^flutter$' | head -n 1 || true)"
  add_evidence "flutter: pubspec.yaml declares flutter sdk"
fi

cross_platform=0
case " $platforms " in *" capacitor "*|*" react-native "*|*" flutter "*) cross_platform=1 ;; esac

# --- Native iOS ---
ios_projects="$(scan \( -name '*.xcodeproj' -o -name 'Package.swift' \) | sed "s|^$TARGET/||" | LC_ALL=C sort)"
if [ -n "$ios_projects" ]; then
  first="$(printf '%s\n' "$ios_projects" | head -n 1)"
  if [ "$cross_platform" -eq 0 ]; then
    add_platform ios-native; add_evidence "ios-native: $first"
  else
    add_evidence "ios-host-project: $first (native host of a cross-platform app)"
  fi
fi

# --- Native Android ---
android_files="$(scan \( -name 'build.gradle' -o -name 'build.gradle.kts' \) | LC_ALL=C sort)"
android_app=""
if [ -n "$android_files" ]; then
  while IFS= read -r gf; do
    [ -n "$gf" ] || continue
    if grep -Eq 'com\.android\.application|android\.application' "$gf" 2>/dev/null; then
      android_app="${gf#$TARGET/}"; break
    fi
  done <<EOF2
$android_files
EOF2
fi
if [ -n "$android_app" ]; then
  if [ "$cross_platform" -eq 0 ]; then
    add_platform android-native; add_evidence "android-native: $android_app applies com.android.application"
  else
    add_evidence "android-host-project: $android_app (native host of a cross-platform app)"
  fi
fi

# --- Stacks without an adapter (reported, never treated as greenfield) ---
unsupported=""
add_unsupported() { case " $unsupported " in *" $1 "*) ;; *) unsupported="${unsupported:+$unsupported }$1" ;; esac; }
if [ -f "$TARGET/config.xml" ] && grep -q '<widget' "$TARGET/config.xml" 2>/dev/null; then
  add_unsupported cordova; add_evidence "unsupported: cordova config.xml (migration path: /mobile:migrate cordova-to-capacitor)"
fi
if [ -f "$TARGET/package.json" ]; then
  for dep in cordova-android cordova-ios; do
    if [ -n "$(pkg_version "$dep")" ]; then add_unsupported cordova; add_evidence "unsupported: cordova package.json $dep"; fi
  done
  if [ -n "$(pkg_version '@nativescript/core')" ]; then add_unsupported nativescript; add_evidence "unsupported: nativescript package.json @nativescript/core"; fi
fi
if [ -f "$TARGET/nativescript.config.ts" ]; then add_unsupported nativescript; add_evidence "unsupported: nativescript nativescript.config.ts"; fi
csproj="$(scan -name '*.csproj' | LC_ALL=C sort | head -n 1)"
if [ -n "$csproj" ]; then
  if grep -Eq '<UseMaui>[[:space:]]*true' "$csproj" 2>/dev/null; then
    add_unsupported dotnet-maui; add_evidence "unsupported: dotnet-maui ${csproj#$TARGET/} (UseMaui)"
  elif grep -Eiq 'Xamarin' "$csproj" 2>/dev/null; then
    add_unsupported xamarin; add_evidence "unsupported: xamarin ${csproj#$TARGET/}"
  else
    add_unsupported dotnet; add_evidence "unsupported: dotnet ${csproj#$TARGET/}"
  fi
fi
if [ -n "$android_files" ]; then
  while IFS= read -r gf; do
    [ -n "$gf" ] || continue
    if grep -Eq 'kotlin\("multiplatform"\)|org\.jetbrains\.kotlin\.multiplatform|kotlin\.multiplatform' "$gf" 2>/dev/null; then
      add_unsupported kotlin-multiplatform; add_evidence "unsupported: kotlin-multiplatform ${gf#$TARGET/} (shared Kotlin module not covered by an adapter)"; break
    fi
  done <<EOF4
$android_files
EOF4
fi

# --- Monorepo ---
monorepo="no"
monorepo_apps=""
if [ -f "$TARGET/pnpm-workspace.yaml" ] || [ -f "$TARGET/nx.json" ] || [ -f "$TARGET/turbo.json" ] \
   || [ -f "$TARGET/lerna.json" ] || [ -f "$TARGET/melos.yaml" ] \
   || { [ -f "$TARGET/package.json" ] && grep -q '"workspaces"' "$TARGET/package.json" 2>/dev/null; }; then
  monorepo="yes"
  # Candidate app roots below the target: one marker file each, root itself excluded.
  monorepo_apps="$(scan \( -name 'capacitor.config.ts' -o -name 'capacitor.config.js' -o -name 'capacitor.config.json' -o -name 'pubspec.yaml' -o -name 'app.json' -o -name '*.xcodeproj' \) \
    | sed "s|^$TARGET/||" | grep '/' | sed 's|/[^/]*$||; s|/ios$||; s|/ios/App$||' | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//' || true)"
  add_evidence "monorepo: workspace config at root; run again with --target <app dir>${monorepo_apps:+ (candidates: $monorepo_apps)}"
fi

# --- Mode suggestion ---
# Any source file or any recognised stack (supported or not) means an existing app.
source_count="$(scan -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.jsx' -o -name '*.swift' -o -name '*.m' -o -name '*.mm' -o -name '*.kt' -o -name '*.java' -o -name '*.dart' -o -name '*.vue' -o -name '*.svelte' -o -name '*.cs' -o -name '*.xaml' \) | wc -l | tr -d ' ')"
if [ -z "$platforms" ] && [ -z "$unsupported" ] && [ "$monorepo" = "no" ] && [ "$source_count" -eq 0 ]; then
  mode="greenfield"
else
  mode="brownfield"
fi
[ -n "$platforms" ] || platforms="none"
[ -n "$unsupported" ] || unsupported="none"

existing_docs=""
for f in CLAUDE.md .claude/CLAUDE.md AGENTS.md CHANGELOG.md docs tracking specs .mobile-framework/config; do
  [ -e "$TARGET/$f" ] && existing_docs="${existing_docs:+$existing_docs }$f"
done
[ -n "$existing_docs" ] || existing_docs="none"

if [ "$FORMAT" = "text" ]; then
  printf 'target: %s\n' "$TARGET"
  printf 'mode_suggestion: %s\n' "$mode"
  printf 'platforms: %s\n' "$platforms"
  printf 'unsupported: %s\n' "$unsupported"
  printf 'monorepo: %s\n' "$monorepo"
  [ -n "$cap_version" ] && printf 'capacitor_core: %s\n' "$cap_version"
  [ -n "$rn_version" ] && printf 'react_native: %s\n' "$rn_version"
  [ -n "$expo_version" ] && printf 'expo: %s\n' "$expo_version"
  [ -n "$flutter_sdk" ] && printf 'dart_sdk_constraint: %s\n' "$flutter_sdk"
  printf 'source_files_scanned: %s\n' "$source_count"
  printf 'existing_docs: %s\n' "$existing_docs"
  printf 'evidence:\n'
  printf '%s' "$evidence" | sed '/^$/d; s/^/  - /'
else
  json_str() { printf '"%s"' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')"; }
  printf '{'
  printf '"target":%s,' "$(json_str "$TARGET")"
  printf '"mode_suggestion":%s,' "$(json_str "$mode")"
  printf '"platforms":['
  sep=""; for p in $platforms; do [ "$p" = none ] && continue; printf '%s%s' "$sep" "$(json_str "$p")"; sep=","; done
  printf '],'
  printf '"unsupported":['
  sep=""; for p in $unsupported; do [ "$p" = none ] && continue; printf '%s%s' "$sep" "$(json_str "$p")"; sep=","; done
  printf '],'
  printf '"monorepo":%s,' "$( [ "$monorepo" = yes ] && echo true || echo false )"
  printf '"monorepo_apps":['
  sep=""; for p in $monorepo_apps; do printf '%s%s' "$sep" "$(json_str "$p")"; sep=","; done
  printf '],'
  printf '"versions":{"capacitor_core":%s,"react_native":%s,"expo":%s},' "$(json_str "$cap_version")" "$(json_str "$rn_version")" "$(json_str "$expo_version")"
  printf '"source_files_scanned":%s,' "$source_count"
  printf '"existing_docs":%s,' "$(json_str "$existing_docs")"
  printf '"evidence":['
  sep=""
  while IFS= read -r line; do [ -n "$line" ] || continue; printf '%s%s' "$sep" "$(json_str "$line")"; sep=","; done <<EOF3
$evidence
EOF3
  printf ']}\n'
fi
