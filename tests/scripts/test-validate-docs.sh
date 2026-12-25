#!/usr/bin/env bash
# Tests for scripts/validate-docs.sh and negative tests for scripts/validate.sh:
# each injected defect in a scratch copy must make the validator fail.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
mk_tmp

copy_repo() { # copy_repo DEST
  mkdir -p "$1"
  (cd "$ROOT" && tar --exclude=.git --exclude=tests/fixtures -cf - .) | (cd "$1" && tar -xf -)
}

# Run the docs validator on a copy; sets OUT and RC.
run_docs() { OUT="$("$1/scripts/validate-docs.sh" --root "$1" 2>&1)"; RC=$?; }

# --- baseline on the real repo ---
OUT="$("$ROOT/scripts/validate-docs.sh" 2>&1)"; RC=$?
assert_eq "$RC" 0 "validate-docs passes on the repo"
assert_contains "$OUT" "validate-docs: all checks passed" "summary line"

# --- bad --root ---
OUT="$("$ROOT/scripts/validate-docs.sh" --root "$TMPD/nope" 2>&1)"; RC=$?
assert_eq "$RC" 1 "missing --root directory fails"

# --- injected defects: one scratch copy per defect ---
inject() { # inject NAME EXPECTED_SUBSTRING  (defect applied by the function body passed as $3)
  d="$TMPD/$1"; copy_repo "$d"; "$3" "$d"
  run_docs "$d"
  assert_eq "$RC" 1 "$1: validator exits 1"
  assert_contains "$OUT" "$2" "$1: names the problem"
}

d_command()  { printf '\nRun /mobile:does-not-exist now.\n' >> "$1/shared/task-lifecycle.md"; }
d_path()     { printf '\nSee `shared/no-such-file.md`.\n' >> "$1/shared/task-lifecycle.md"; }
d_ph()       { printf '\n{{MYSTERY}}\n' >> "$1/templates/scaffold/tracking/BACKLOG.md"; }
d_fence()    { printf '\n```\nunclosed\n' >> "$1/shared/task-lifecycle.md"; }
d_h1()       { printf '\n# Second title\n' >> "$1/shared/task-lifecycle.md"; }
d_wfhead()   { grep -v '^## Failure handling$' "$1/workflows/bug-fix.md" > "$1/x" && mv "$1/x" "$1/workflows/bug-fix.md"; }
d_wfindex()  { grep -v '(bug-fix.md)' "$1/workflows/README.md" > "$1/x" && mv "$1/x" "$1/workflows/README.md"; }
d_adrgap()   { mv "$1/docs/architecture/decisions/ADR-0003-project-instructions-injection.md" "$1/docs/architecture/decisions/ADR-0009-gap.md"; }
d_verified() { sed 's/^Verified: 2026-12-09.*/Verified: yesterday/' "$1/platforms/capacitor/testing.md" > "$1/x" && mv "$1/x" "$1/platforms/capacitor/testing.md"; }
d_count()    { sed 's/Skills ([0-9]* of [0-9]*)/Skills (1 of 1)/' "$1/IMPLEMENTATION-STATUS.md" > "$1/x" && mv "$1/x" "$1/IMPLEMENTATION-STATUS.md"; }

inject unknown-command  "unknown command /mobile:does-not-exist" d_command
inject missing-path     "missing path shared/no-such-file.md"      d_path
inject bad-placeholder  "unknown placeholder {{MYSTERY}}"          d_ph
inject open-fence       "unbalanced code fence"                    d_fence
inject two-h1           "expected exactly one H1"                  d_h1
inject workflow-heading "missing heading 'Failure handling'"       d_wfhead
inject workflow-index   "does not link bug-fix.md"                 d_wfindex
inject adr-gap          "ADR numbering gap"                        d_adrgap
inject verified-date    "non-absolute Verified line"               d_verified
inject status-count     "skill count"                              d_count

# --- negative tests for validate.sh itself ---
inject_main() { # inject_main NAME EXPECTED  body-fn
  d="$TMPD/$1"; copy_repo "$d"; "$3" "$d"
  OUT="$("$d/scripts/validate.sh" --no-claude 2>&1)"; RC=$?
  assert_eq "$RC" 1 "validate.sh $1: exits 1"
  assert_contains "$OUT" "$2" "validate.sh $1: names the problem"
}
v_skillhead() { grep -v '^## Safety$' "$1/skills/status/SKILL.md" > "$1/x" && mv "$1/x" "$1/skills/status/SKILL.md"; }
v_link()      { printf '\n[x](nowhere.md)\n' >> "$1/shared/task-lifecycle.md"; }
v_secret()    { printf 'key %s%s\n' AKIA ABCDEFGHIJKLMNOP >> "$1/shared/notes.txt"; }  # split so this file itself is not flagged
v_version()   { printf '9.9.9\n' > "$1/VERSION"; }
v_claudemd()  { printf '# x\n' > "$1/CLAUDE.md"; }
inject_main skill-heading "skill status"        v_skillhead
inject_main broken-link   "internal references" v_link
inject_main secret        "secret material"     v_secret
inject_main version       "VERSION"             v_version
inject_main claude-md     "CLAUDE.md at plugin root" v_claudemd

finish
