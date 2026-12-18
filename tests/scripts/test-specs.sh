#!/usr/bin/env bash
# validate-specs.sh and spec-archive.sh: living capability specs and change deltas.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
mk_tmp
V="$ROOT/scripts/validate-specs.sh"
A="$ROOT/scripts/spec-archive.sh"
P="$TMPD/app"

make_project() { # dir
  rm -rf "$1"; mkdir -p "$1/specs/capabilities/auth" "$1/specs/features/FEAT-002-biometric" "$1/specs/bugs"
  {
    sed -n '1,/^## Requirements/p' "$ROOT/templates/specification/CAPABILITY-SPEC.md" | sed 's/<domain>/auth/g'
    cat <<'EOF'

### REQ-AUTH-001: Remember me
- **Changed by:** FEAT-001 on 2026-11-01

The app SHALL keep the user signed in when "Remember me" is on.

#### Scenario: Relaunch
- **GIVEN** remember me is on
- **WHEN** the app is relaunched
- **THEN** the user is still signed in

### REQ-AUTH-002: Session timeout
- **Changed by:** FEAT-001 on 2026-11-01

The app SHALL sign the user out after 30 minutes in the background.

#### Scenario: Timeout
- **GIVEN** a signed-in user
- **WHEN** 31 minutes pass in the background
- **THEN** the sign-in screen is shown

EOF
    sed -n '/^## Removed requirements/,$p' "$ROOT/templates/specification/CAPABILITY-SPEC.md"
  } > "$1/specs/capabilities/auth/spec.md"
  local F="$1/specs/features/FEAT-002-biometric"
  cp "$ROOT/templates/specification/feature/technical-design.md" "$F/"
  cat > "$F/requirements.md" <<'EOF'
# FEAT-002: Biometric sign-in — requirements

_Status: Approved (GS, 2026-12-10) · PRD link: · Owner: dev_

## Problem statement
Typing passwords is slow.

## Capability changes
<!-- ### ADDED: REQ-AUTH-999 inside a comment is ignored -->
### ADDED: REQ-AUTH-003 Biometric sign-in
The app SHALL let the user sign in with Face ID or fingerprint.

#### Scenario: Biometric success
- **GIVEN** biometrics are enrolled
- **WHEN** the user authenticates
- **THEN** the home screen opens

### MODIFIED: REQ-AUTH-002 Session timeout
The app SHALL sign the user out after 15 minutes in the background.

#### Scenario: Timeout
- **GIVEN** a signed-in user
- **WHEN** 16 minutes pass in the background
- **THEN** the sign-in screen is shown

### REMOVED: REQ-AUTH-001 Remember me
- **Reason:** replaced by biometric sign-in

## Non-functional requirements
EOF
  cat > "$F/acceptance-criteria.md" <<'EOF'
# FEAT-002: Biometric sign-in — acceptance criteria and tests

| ID | Requirement | Criterion (Given / When / Then) | Test type | Test location | Evidence |
|---|---|---|---|---|---|
| AC-1 | REQ-AUTH-003 | Given enrolled biometrics, when the user authenticates, then home opens | e2e | e2e/bio.yaml | PASSED |
EOF
  cat > "$F/tasks.md" <<'EOF'
# FEAT-002 — tasks

### TASK-010: Biometric prompt
- **Status:** IN_PROGRESS
- **Feature:** FEAT-002
- **Completion evidence:**
EOF
}

make_project "$P"
F="$P/specs/features/FEAT-002-biometric"

# ---------- validate-specs: valid project ----------
out="$("$V" --target "$P")"; rc=$?
assert_eq "$rc" 0 "valid project exits 0"
assert_contains "$out" "2 item(s), 0 error(s), 0 warning(s)" "valid project summary"
out="$("$V" --target "$P" --json)"
assert_contains "$out" '"valid":true' "json valid flag"
if command -v jq >/dev/null 2>&1; then
  printf '%s' "$out" | jq -e '.summary.errors == 0' >/dev/null 2>&1 && ok "json parses with jq" || nok "json parses with jq"
fi

# ---------- validate-specs: injected defects ----------
B="$TMPD/bad"; make_project "$B"; BF="$B/specs/features/FEAT-002-biometric"
sed -i.bak 's/### ADDED: REQ-AUTH-003/### ADDED: REQ-AUTH-001/; s/### REMOVED: REQ-AUTH-001/### REMOVED: REQ-AUTH-009/' "$BF/requirements.md"
sed -i.bak 's/^- \*\*THEN\*\* the home screen opens$//' "$BF/requirements.md"
sed -i.bak 's/- \*\*Status:\*\* IN_PROGRESS/- **Status:** WIP/' "$BF/tasks.md"
sed -i.bak 's/Given enrolled biometrics, when the user authenticates, then home opens/user signs in with a finger/' "$BF/acceptance-criteria.md"
printf '\n### REQ-AUTH-002: Duplicate\nThe app SHALL x.\n\n#### Scenario: s\n- **WHEN** a\n- **THEN** b\n' >> "$B/specs/capabilities/auth/spec.md"
mkdir -p "$B/specs/capabilities/pay"; printf '# Capability: pay\n\n## Requirements\n\n### REQ-AUTH-050: Wrong folder\nThe app SHALL pay.\n' > "$B/specs/capabilities/pay/spec.md"
out="$("$V" --target "$B")"; rc=$?
assert_eq "$rc" 1 "defects exit 1"
assert_contains "$out" "ADDED REQ-AUTH-001 already exists" "ADDED of an existing requirement"
assert_contains "$out" "REMOVED REQ-AUTH-009 not found" "REMOVED of a missing requirement"
assert_contains "$out" "1 scenario(s) without WHEN and THEN" "scenario without THEN (word boundary: 'authenticates')"
assert_contains "$out" "TASK-010 has unknown status 'WIP'" "unknown task status"
assert_contains "$out" "AC-1: criterion is not written as Given / When / Then" "AC format warning"
assert_contains "$out" "duplicate requirement IDs: REQ-AUTH-002" "duplicate requirement in capability"
assert_contains "$out" "REQ-AUTH-050: ID domain does not match folder 'pay'" "ID domain mismatch"
assert_contains "$out" "REQ-AUTH-050: no '#### Scenario:'" "requirement without scenario"
assert_not_contains "$out" "REQ-AUTH-999" "headings inside HTML comments ignored"
out="$("$V" --target "$P" FEAT-404)"; rc=$?
assert_eq "$rc" 1 "unknown ID exits 1"
assert_contains "$out" "FEAT-404" "unknown ID reported"

# --strict turns warnings into failure
W="$TMPD/warn"; make_project "$W"
rm "$W/specs/features/FEAT-002-biometric/technical-design.md"
"$V" --target "$W" >/dev/null; assert_eq "$?" 0 "warning only: exit 0"
"$V" --target "$W" --strict >/dev/null; assert_eq "$?" 1 "warning with --strict: exit 1"

# Two open changes on one requirement
cp -R "$W/specs/features/FEAT-002-biometric" "$W/specs/features/FEAT-003-timeout"
sed -i.bak 's/FEAT-002/FEAT-003/g; s/TASK-010/TASK-011/; /### ADDED/,/^### MODIFIED/{/^### MODIFIED/!d;}; /### REMOVED/,/^## Non/{/^## Non/!d;}' "$W/specs/features/FEAT-003-timeout/requirements.md"
sed -i.bak 's/TASK-010/TASK-011/; s/FEAT-002/FEAT-003/' "$W/specs/features/FEAT-003-timeout/tasks.md"
sed -i.bak 's/REQ-AUTH-003/REQ-AUTH-002/' "$W/specs/features/FEAT-003-timeout/acceptance-criteria.md"
out="$("$V" --target "$W")"
assert_contains "$out" "REQ-AUTH-002 is also changed by another open change" "parallel changes on one requirement warned"

# ---------- spec-archive ----------
out="$("$A" --target "$P" FEAT-002)"; rc=$?
assert_eq "$rc" 1 "archive refused while a task is open"
assert_contains "$out" "TASK-010=IN_PROGRESS" "open task named"
sed -i.bak 's/- \*\*Status:\*\* IN_PROGRESS/- **Status:** DONE/; s/^- \*\*Completion evidence:\*\*.*/- **Completion evidence:** e2e PASSED/' "$F/tasks.md"
rm -f "$F"/*.bak
before="$(tree_sums "$P")"
out="$("$A" --target "$P" FEAT-002)"; rc=$?
assert_eq "$rc" 0 "dry run exits 0"
assert_eq "$(tree_sums "$P")" "$before" "dry run writes nothing"
assert_contains "$out" "+### REQ-AUTH-003: Biometric sign-in" "dry run shows diff"
"$A" --target "$P" FEAT-002 --apply >/dev/null; rc=$?
assert_eq "$rc" 0 "apply exits 0"
S="$P/specs/capabilities/auth/spec.md"; spec="$(cat "$S")"
assert_contains "$spec" "### REQ-AUTH-003: Biometric sign-in" "ADDED merged"
assert_contains "$spec" "15 minutes in the background" "MODIFIED merged"
assert_not_contains "$spec" "30 minutes in the background" "MODIFIED replaced old text"
assert_not_contains "$spec" "### REQ-AUTH-001" "REMOVED block deleted"
assert_contains "$spec" "| REQ-AUTH-001 | Remember me | FEAT-002 |" "REMOVED recorded with reason table"
assert_contains "$spec" "replaced by biometric sign-in" "removal reason kept"
assert_contains "$spec" "ADDED REQ-AUTH-003; MODIFIED REQ-AUTH-002; REMOVED REQ-AUTH-001" "change log row"
assert_contains "$spec" "- **Changed by:** FEAT-002 on" "changed-by line"
assert_eq "$(grep -n '### REQ-AUTH-002' "$S" | cut -d: -f1)" "$(grep -n '^### REQ-' "$S" | head -n 1 | cut -d: -f1)" "MODIFIED keeps its position"
assert_contains "$(grep -m1 '^_Status' "$F/requirements.md")" "Archived (" "feature marked Archived"
out="$("$V" --target "$P" --strict)"; rc=$?
assert_eq "$rc" 0 "project valid after archive (strict)"
out="$("$A" --target "$P" FEAT-002 --apply)"; rc=$?
assert_eq "$rc" 1 "second archive refused"
assert_contains "$out" "already archived" "second archive explains"

# Bug that creates a new capability
sed 's/^_Status: .*/_Status: VERIFIED · Severity: S2 · Reported: 2026-12-01_/' "$ROOT/templates/specification/BUG.md" > "$P/specs/bugs/BUG-004-offline.md"
awk '{ print } /^## Capability changes/ { getline; print; getline; print "### ADDED: REQ-SYNC-001 Offline queue"; print "The app MUST queue writes made offline."; print ""; print "#### Scenario: Offline save"; print "- **GIVEN** no network"; print "- **WHEN** the user saves"; print "- **THEN** the change is queued"; next }' "$P/specs/bugs/BUG-004-offline.md" > "$TMPD/bug" && mv "$TMPD/bug" "$P/specs/bugs/BUG-004-offline.md"
"$A" --target "$P" BUG-004 --apply >/dev/null; rc=$?
assert_eq "$rc" 0 "bug archive creates a capability"
assert_file "$P/specs/capabilities/sync/spec.md" "new capability spec written"
assert_contains "$(cat "$P/specs/capabilities/sync/spec.md")" "### REQ-SYNC-001: Offline queue" "new capability has the requirement"
sed -i.bak 's/^_Status: VERIFIED/_Status: FIXED/' "$P/specs/bugs/BUG-004-offline.md"
cp "$ROOT/templates/specification/BUG.md" "$P/specs/bugs/BUG-005-x.md"
out="$("$A" --target "$P" BUG-005)"; rc=$?
assert_eq "$rc" 1 "unverified bug refused"
finish
