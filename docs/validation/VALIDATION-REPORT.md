# Validation report

Date: 2026-12-09 · Framework 0.1.0 (unreleased changes) · macOS (Darwin 27.0.0), bash 3.2.57.

Statuses: **PASSED**, **FAILED**, **NOT RUN**. Re-run the commands below to reproduce.

## Automated checks

| Check | Command | Result |
|---|---|---|
| Claude Code plugin validator | `claude plugin validate . --strict` | PASSED |
| Structure: manifests, skills, agents, adapters, scripts, links, hygiene, docs | `scripts/validate.sh` | PASSED (74 checks with `--no-claude`, incl. `.gitignore` and tracked-artefact checks) |
| Documentation consistency | `scripts/validate-docs.sh` | PASSED (8 checks) |
| Test suite | `tests/run.sh` | PASSED: 10 files, 394 assertions, 0 failed (about 2 minutes; re-run 2026-12-18) |
| Shell lint | `shellcheck` | NOT RUN: not installed on the dev machine |
| Linux (bash 4/5, GNU tools) | `tests/run.sh` | NOT RUN: supported by design (`sha256sum` fallback), never executed |

## Negative tests
`tests/scripts/test-validate-docs.sh` injects defects into scratch copies and requires each validator to exit 1 and name the problem. Covered: unknown `/mobile:` command, missing cited path, unknown placeholder, open code fence, second H1, missing workflow heading, workflow missing from the index, ADR numbering gap, non-absolute `Verified:` date, wrong status count, missing skill heading, broken link, secret-like string, VERSION mismatch, root `CLAUDE.md`. All 15 are caught.

## Not validated
- No `/mobile:*` skill has been run in a live Claude Code session, and no agent has been delegated to. Skills and agents are checked structurally only.
- Hooks are tested by feeding JSON to `guard.sh`; they have not been observed firing inside a live session.
- Platform adapters have not been used against a real app. Store behaviour that could not be verified is marked **Unverified** in the adapters and release skills.
- No release has been run through the release workflow. No store was contacted.
- Fixtures are synthetic and not buildable.

## Known issues
See [Known open items](../../IMPLEMENTATION-STATUS.md#known-open-items). The plugin icon is missing and the GitHub owner for install commands is undecided.
