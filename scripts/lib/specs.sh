# Shared parsing for project specs (sourced by validate-specs.sh and spec-archive.sh). Read-only.
#
# Requirement blocks are "### REQ-<DOMAIN>-NNN: <title>" in specs/capabilities/<domain>/spec.md,
# and "### ADDED|MODIFIED|REMOVED: REQ-<DOMAIN>-NNN <title>" inside the "## Capability changes"
# section of a feature's requirements.md or a bug file. HTML comments are ignored.

# awk prelude: strip <!-- ... --> (also across lines) from $0 before other rules run.
SPECS_AWK_STRIP='
{ line = $0; out = ""
  while (1) {
    if (inc) { p = index(line, "-->"); if (!p) { line = ""; break } ; line = substr(line, p + 3); inc = 0 }
    p = index(line, "<!--"); if (!p) { out = out line; break }
    out = out substr(line, 1, p - 1); line = substr(line, p + 4); inc = 1
  }
  $0 = out }'

# specs_blocks MODE FILE
#   MODE spec  : requirement blocks of a capability spec
#   MODE delta : blocks of the "## Capability changes" section
# Prints one record per block, tab-separated:
#   op id title has_shall scenarios bad_scenarios has_reason line
# op is REQ (spec), ADDED, MODIFIED, REMOVED, or BAD (unrecognised ### heading in a delta).
specs_blocks() {
  awk -v mode="$1" "$SPECS_AWK_STRIP"'
    function flush() {
      if (op != "") {
        if (inscen && !(w && t)) bad++
        printf "%s\t%s\t%s\t%d\t%d\t%d\t%d\t%d\n", op, id, title, shall, scen, bad, reason, ln
      }
      op = ""; inscen = 0
    }
    function start(o, rest) {
      flush(); op = o; shall = 0; scen = 0; bad = 0; reason = 0; ln = NR; inscen = 0
      if (match(rest, /REQ-[A-Z][A-Z0-9]*-[0-9][0-9][0-9]+/)) {
        id = substr(rest, RSTART, RLENGTH); title = substr(rest, RSTART + RLENGTH)
        sub(/^[[:space:]:—-]+/, "", title); sub(/[[:space:]]+$/, "", title)
      } else { id = ""; title = rest }
    }
    mode == "delta" && /^## / { insec = ($0 ~ /^## Capability changes[[:space:]]*$/); if (!insec) flush(); next }
    mode == "delta" && !insec { next }
    mode == "spec" && /^## / { flush(); next }
    /^### / {
      h = $0; sub(/^###[[:space:]]+/, "", h)
      if (mode == "spec") {
        if (h ~ /^REQ-/) start("REQ", h); else { flush() }
      } else if (match(h, /^(ADDED|MODIFIED|REMOVED):/)) {
        o = substr(h, 1, RLENGTH - 1); start(o, substr(h, RLENGTH + 1))
      } else { start("BAD", h) }
      next
    }
    op == "" { next }
    /^#### Scenario:/ { if (inscen && !(w && t)) bad++; scen++; inscen = 1; w = 0; t = 0; next }
    { u = toupper($0)
      if (u ~ /(^|[^A-Z])(SHALL|MUST)([^A-Z]|$)/ && !inscen) shall = 1
      if (inscen && u ~ /(^|[^A-Z])WHEN([^A-Z]|$)/) w = 1
      if (inscen && u ~ /(^|[^A-Z])THEN([^A-Z]|$)/) t = 1
      if ($0 ~ /^- \*\*Reason:\*\*[[:space:]]*[^[:space:]]/) reason = 1 }
    END { flush() }
  ' "$2"
}

# Domain folder of a requirement ID: REQ-AUTH-001 -> auth
specs_domain() { printf '%s' "$1" | sed -E 's/^REQ-//; s/-[0-9]+$//' | tr 'A-Z' 'a-z'; }

# Status line of a feature requirements.md or bug file contains "Archived".
specs_is_archived() { grep -m1 -E '^_Status:' "$1" 2>/dev/null | grep -qE 'Archived \([0-9]{4}-[0-9]{2}-[0-9]{2}\)'; }
