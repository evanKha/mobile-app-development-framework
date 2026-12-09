# Code review: <TASK-NNN | FEAT-NNN | BUG-NNN | branch | PR #>

_Date: YYYY-MM-DD · Reviewer: <session / agent> · Verdict: APPROVED | APPROVED WITH COMMENTS | CHANGES REQUESTED_

## Scope
- **Target:** <task / feature / branch / PR>
- **Spec:** <link to spec and acceptance criteria, or "none — see CR-n">
- **Diff command:** `<exact command>`
- **Base → head:** `<sha>` → `<sha>`
- **Files reviewed:** <count>, <list or areas>
- **Not covered:** <areas not reviewed and why, or "none">
- **Platforms / adapters used:** <ids>

## Summary
<!-- Two or three sentences: what the change does, overall quality, main risks. -->

## Findings
| ID | Severity | Area | Location | Finding | Reason / reference | Suggested fix |
|---|---|---|---|---|---|---|
| CR-1 | blocker / major / minor / nit | correctness / architecture / guarded change / security / tests / accessibility / performance / maintainability | `path/file.ext:123` | | | |

## Questions
<!-- Items that could not be confirmed from the code. Not counted as findings. -->

## Acceptance criteria coverage
| AC | Covered by | Status |
|---|---|---|
| AC-1 | `test/file:line` / manual check / — | covered / manual / not covered |

## Security review
<!-- Triggered? Which paths. Summary of mobile:security-reviewer output with classification, MASVS group and severity. Or: "Not triggered — no MASVS-relevant paths in the diff (checked: …)". Never include secret values. -->

## Checks run
| Check | Command | Result |
|---|---|---|
| Lint | | PASSED / FAILED / PARTIAL / NOT RUN — reason |

## Outcome
- **Task state:** <REVIEW → TESTING | REVIEW → IN_PROGRESS (CR-…)>
- **Next step:**
