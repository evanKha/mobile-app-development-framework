---
name: code-review
description: Reviews a mobile code change (a task, a feature, a branch, a pull request or the working-tree diff) against its approved spec, the architecture and ADRs, platform adapter conventions, security (MASVS-relevant paths trigger mobile:security-reviewer), tests, accessibility and performance. Reports findings with severity (blocker, major, minor, nit) and file:line, writes a review report, and moves the task REVIEW → TESTING or back to IN_PROGRESS. Read-only toward code unless the user asks for fixes. Use for "review this change", "code review TASK-NNN", PR review, or before merging.
argument-hint: "[TASK-NNN | FEAT-NNN | BUG-NNN | <branch> | PR <number> | diff]"
---

# /mobile:code-review

## Purpose
Give an evidence-based review of one change so that only correct, spec-conforming, secure and tested code reaches testing and release. Used by `/mobile:feature` (step 7) and `/mobile:bugfix`; usable on any branch or pull request.

## When to use
- Use: a task in `REVIEW`; a branch or PR before merge; a second opinion on a risky diff.
- Do not use: whole-app audits (`/mobile:audit`); deep security assessments (`/mobile:security`); test execution (`/mobile:test`).

## Inputs
`$ARGUMENTS` selects the target and the base to diff against:
| Argument | Diff |
|---|---|
| `TASK-NNN` / `BUG-NNN` | Files listed in the task's completion evidence; else the working tree vs `HEAD` |
| `FEAT-NNN` | Branch for the feature vs its merge base with the default branch |
| `<branch>` | `git diff <default-branch>...<branch>` |
| `PR <number>` | `gh pr diff <number>` and `gh pr view <number>` (read-only; never comment or approve on the remote unless the user asks) |
| empty / `diff` | `git diff HEAD` plus untracked files from `git status --short` |
State the exact diff command used in the report. Ask if the target is ambiguous.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `${CLAUDE_SKILL_DIR}/reference/review-checklist.md`.
3. The spec for the change (feature `technical-design.md` + `acceptance-criteria.md`, or bug spec) and the task record; accepted ADRs and `docs/architecture/OVERVIEW.md`.
4. Adapters of the platforms the diff touches: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md`, plus `security.md`, `testing.md` and `performance.md` where they exist for that platform.
5. Template: `${CLAUDE_PLUGIN_ROOT}/templates/quality/CODE-REVIEW.md`.
6. The project's `.claude/rules/project.md` sections Code and Review: each rule there is a checklist item for this review (a breach is at least a minor finding; the rule decides if it is more).

## Workflow
1. **Collect the diff** with the command above. Record the base and head commits (`git rev-parse --short`). Large diff (more than about 1,000 changed lines) → say so and review by area, listing what was covered.
2. **Understand intent.** Read the spec and acceptance criteria, including the "Capability changes" delta: code must implement every ADDED and MODIFIED requirement and actually remove or disable REMOVED behaviour; behaviour changes not in the delta are a major finding (the delta, and so the living spec, would be wrong). No spec → review against the stated intent and record "no approved spec" as a major finding for feature/bug work.
3. **Read the changed code in context**, not only the hunks: callers, tests, config the change relies on.
4. **Walk the checklist** areas in order: correctness and spec conformance, architecture and conventions, guarded changes, security, tests, accessibility, performance, maintainability, documentation.
5. **Security trigger.** If the diff touches any MASVS-relevant path in the checklist (auth, tokens or credentials, storage of sensitive data, crypto, network/TLS config, WebView or JS bridge, deep links/URL handlers, exported components or IPC, permissions, logging of personal data, third-party SDKs), delegate those files to `mobile:security-reviewer` and merge its findings (keep its classification and MASVS group).
6. **Run cheap checks** if the project has them and they do not modify files: lint, typecheck, unit tests for the touched area. Record results with result words. Do not run formatters that rewrite files.
7. **Write findings.** Each finding: ID (`CR-n`), severity, area, `file:line`, what is wrong, why it matters (rule, spec item or evidence), suggested fix. Verify each one against the code before reporting it; drop findings you cannot support. Mark uncertain items as questions, not findings.
8. **Verdict.** `CHANGES REQUESTED` if any blocker or major; `APPROVED WITH COMMENTS` if only minor/nit; `APPROVED` if none.
9. **Write the report** to `docs/quality/code-reviews/<target>-<YYYY-MM-DD>.md` from the template, and link it from the task's completion evidence.
10. **Move the task** (task targets only): verdict with no blocker/major → `TESTING`; otherwise → `IN_PROGRESS` with the finding IDs. Update the BACKLOG row.
11. **Fixes only on request.** If the user asks for fixes, apply them through `/mobile:implementation` rules (guarded changes still need approval), then re-review the changed lines.

## Agent delegation
- `mobile:security-reviewer`: required when step 5 triggers; read-only.
- `mobile:ios-specialist` / `mobile:android-specialist`: native host changes (Xcode project, entitlements, Info.plist, Gradle, manifest).
- `mobile:mobile-architect`: when a change appears to deviate from an ADR or module boundary.
- `mobile:ui-ux-designer`: optional, for UI conformance to the UI spec and accessibility.

## Artifacts
- `docs/quality/code-reviews/<target>-<YYYY-MM-DD>.md` (template `templates/quality/CODE-REVIEW.md`).
- Task record (evidence link, state) and BACKLOG row for task targets.

## Validation
- The report names the diff command, base and head commits, and the files reviewed (or the areas not covered).
- Every finding has severity, `file:line` and a reason tied to the spec, an ADR, an adapter convention, a shared rule or a cited source.
- Security-relevant diffs have a security-reviewer section, or a stated reason why none was needed.
- Each acceptance criterion is marked covered by a test, covered by a manual check, or not covered.
- Checks run are reported with result words; nothing is reported as passing without output from this session.
- No source file was modified unless the user asked for fixes.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Read-only toward source, config and dependencies by default. Never print secret values found in the diff; report type, `file:line` and name, and recommend rotation. Never post review comments, approve or merge a remote PR unless the user asks for that action.

## Documentation updates
The review report; task record and BACKLOG row; `tracking/CURRENT-FOCUS.md` next action; new BACKLOG items for pre-existing problems noticed outside the diff (not findings of this review).

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`: verdict, counts by severity, top findings with `file:line`, security review status, checks run, report link, task state, and the next step (fix via `/mobile:implementation`, or `/mobile:test`).
