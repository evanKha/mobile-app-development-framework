#!/usr/bin/env bash
# Minimal assertion helpers for framework tests. Source it.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURES="$ROOT/tests/fixtures"
T_PASS=0; T_FAIL=0

ok()   { T_PASS=$((T_PASS + 1)); printf '  ok    %s\n' "$1"; }
nok()  { T_FAIL=$((T_FAIL + 1)); printf '  FAIL  %s\n' "$1"; [ -n "${2:-}" ] && printf '        %s\n' "$2"; }
assert_eq()       { if [ "$1" = "$2" ]; then ok "$3"; else nok "$3" "expected [$2] got [$1]"; fi; }
assert_contains() { case "$1" in *"$2"*) ok "$3" ;; *) nok "$3" "missing [$2]";; esac; }
assert_not_contains() { case "$1" in *"$2"*) nok "$3" "unexpected [$2]" ;; *) ok "$3";; esac; }
assert_file()     { if [ -f "$1" ]; then ok "$2"; else nok "$2" "no file $1"; fi; }
assert_no_file()  { if [ ! -e "$1" ]; then ok "$2"; else nok "$2" "unexpected $1"; fi; }

# Fresh temp dir per test file; removed on exit.
mk_tmp() { TMPD="$(mktemp -d "${TMPDIR:-/tmp}/mobile-fw-test.XXXXXX")"; trap 'rm -rf "$TMPD"' EXIT; }

# Checksums of every file under a dir (sorted), for before/after comparisons.
sum256() { if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1"; else sha256sum "$1"; fi | awk '{print $1}'; }
tree_sums() { (cd "$1" && find . -type f -not -path './.mobile-framework/*' | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$(sum256 "$f")" "$f"; done); }

finish() {
  printf '  -- %d passed, %d failed\n' "$T_PASS" "$T_FAIL"
  [ "$T_FAIL" -eq 0 ]
}
