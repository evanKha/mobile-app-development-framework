# Migration step protocol

Each plan step runs through the same loop. A step is the smallest change that leaves the app buildable and testable. Examples: "update core framework packages only", "raise iOS deployment target", "replace one plugin", "switch one module to the new language mode".

## Before the step
1. The previous step is `DONE`, or this is step 1 and the baseline is recorded.
2. `git status --short` is clean (or contains only this migration's committed work).
3. Re-read the step row: commands, files, expected effect, verification, rollback.
4. Step changes dependencies, native config, signing-adjacent settings or minimum OS/SDK → show the exact command or diff and confirm with the user now. GM approved the plan; the guard hook and safety rule 6 still require confirmation per command.
5. Update `tracking/CURRENT-FOCUS.md`: plan ID, step N, files expected to change.

## During the step
- Run only the commands in the step row. A new, unplanned command (e.g. an extra package the guide requires) → stop, add it to the plan as a change, and ask.
- Generated native project changes (e.g. after a sync or prebuild command) are reviewed with `git diff --stat` and spot-checked; unexpected changes to signing, bundle/application ID, entitlements or permissions → stop and ask.
- Code changes needed for breaking APIs stay within the step's scope.

## After the step: validate against the baseline
Run the same commands as the baseline, in the same order. Record in the plan's step table:

| Check | Baseline | After step N | Delta |
|---|---|---|---|
| Unit tests | PASSED (212/212) | PASSED (212/212) | none |
| iOS debug build | PASSED | FAILED (2 errors) | regression |

Rules:
- A check that was PASSED at baseline and is now FAILED is a **regression**. The step is not `DONE`.
- A check NOT RUN at baseline cannot be claimed as fixed or regressed; say NOT RUN.
- Warnings that grew significantly (deprecations, concurrency diagnostics) are recorded with counts.

## Outcome
| Result | Action |
|---|---|
| No regression | Step `DONE`. Local commit `migrate(<slug>): step N - <title>` if the user agreed to step commits in GM. Record the commit hash as the rollback point |
| Regression, cause found within the step's scope | Fix inside the step, validate again |
| Regression not resolved | Roll back the step (below), mark it `BLOCKED` with notes, add `BLK-NNN`, ask the user |
| Abort criteria in the plan met | Stop the migration; report state and rollback point |

## Rollback
- Step committed: `git revert <step-commit>` (creates a new commit; non-destructive). Ask before reverting more than one step.
- Step not committed: list the changed files and ask the user before discarding anything. Do not run `git reset --hard`, `git clean -f`, `git checkout -- .` or `git restore .` without explicit approval (safety rule 4; the guard hook asks).
- After rollback: reinstall dependencies from the restored lockfile only with approval, then re-run the baseline checks to confirm the restored state.
- Whole migration: the branch is disposable; the default branch is untouched. Deleting the branch needs approval.
