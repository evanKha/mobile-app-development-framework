# ADR-0008: Living capability specs and change deltas

- **Status:** Accepted
- **Date:** 2026-12-18

## Context
Feature specs (`specs/features/FEAT-NNN-*`) describe one change and then stay as they were. Nothing in a project said how the app behaves *today*: answering "how does sign-in work now" meant reading every earlier feature, including ones later replaced. A change to an existing feature was written as a new spec from scratch, so reviewers and testers could not see which behaviour changed or was removed. Project specs were not checked by any tool. The comparison with OpenSpec (`docs/research/openspec-comparison.md`) identified these as the largest gaps.

## Decision
- A project keeps **living specs** in `specs/capabilities/<domain>/spec.md`, one per capability, from `templates/specification/CAPABILITY-SPEC.md`. Requirements have permanent IDs `REQ-<DOMAIN>-NNN`, one SHALL/MUST statement and at least one GIVEN / WHEN / THEN scenario.
- A feature's `requirements.md` and a bug spec carry a **Capability changes** section with `### ADDED:`, `### MODIFIED:` (full new text) and `### REMOVED:` blocks. Acceptance criteria name the requirement they prove; regression scope starts from MODIFIED and REMOVED.
- When the work is done (feature DONE, bug VERIFIED), `scripts/spec-archive.sh` merges the delta into the living specs (dry run with a diff first, `--apply` to write), logs it in the capability's change log and removed-requirements table, and marks the change `Archived (<date>)`. Feature folders are not moved, so links keep working.
- `scripts/validate-specs.sh` checks living specs, feature and bug specs and deltas (structure, IDs, scenarios, task states, delta targets, two open changes on one requirement) with `--strict` and `--json`. `/mobile:feature` runs it before gate GS; `/mobile:status full` runs it on the whole project; projects may run it in CI.
- Living specs grow change by change. `/mobile:audit` may seed a capability only with behaviour confirmed by code or tests, and only for capabilities the user names.
- The framework adopts these concepts but does not depend on OpenSpec: one source of truth, one approval flow, no extra runtime.

## Consequences
- Specs answer "how does it work now" from one file per capability, and changes are reviewable as deltas.
- Writing a delta adds work to each feature; "None" is allowed when behaviour does not change.
- Two open changes that modify the same requirement are reported; the later archive wins, so the second change must be re-based on the merged text before it is archived.
- Parsing is line-based (ADR-0007): headings must follow the template exactly, and HTML comments are ignored.
