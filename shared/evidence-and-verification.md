# Evidence and verification

## Claims about results
A claim such as "tests pass", "build succeeds", "no lint errors" or "vulnerability fixed" needs **evidence produced in this session**:
- the exact command run, its exit code, and the relevant output lines, **or**
- a verifiable artifact (CI run URL with status, report file with timestamp).

If a command cannot run (missing SDK, simulator, credentials, network), say **NOT RUN** and why. Never substitute a guess. Record it in the test report.

Use these result words consistently:

| Word | Meaning |
|---|---|
| PASSED | Ran, and every check succeeded |
| FAILED | Ran, and at least one check failed (list them) |
| PARTIAL | Ran on a subset only (say which) |
| NOT RUN | Did not run (say why) |

## Claims about facts (research)
1. Prefer official sources: vendor documentation, release notes, store policy pages, OWASP, W3C.
2. Check the **current stable version** and compatibility before recommending anything.
3. Record the **source URL** and **verification date** next to the fact.
4. Label every statement as one of:
   - **Verified**: read in an official source today, with link.
   - **Reported**: from a reputable non-official source, with link.
   - **Assumption / hypothesis**: reasoning without a source. Say so.
   - **Unverified**: could not confirm. Do not build on it without user consent.
5. Never invent statistics, market sizes, user quotes, competitor features, store rules, API quotas or performance numbers.

Store policies and SDK requirements change often. Before a real release, re-verify every policy fact used, even if the framework's own research notes list it.

## Brownfield facts
Describe existing behaviour only from code you read, tests you ran or documentation in the repo. A filename is not evidence of behaviour. Mark inferred behaviour "inferred from <file:line>".

## Performance and quality numbers
Use the project's own targets (from the PRD or NFRs). If none exist, record measurements without pass/fail judgement and propose targets for approval.
