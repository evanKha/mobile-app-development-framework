---
name: security
description: Read-only mobile security and privacy review based on OWASP MASVS v2.1.0 control groups (MASVS-STORAGE, CRYPTO, AUTH, NETWORK, PLATFORM, CODE, RESILIENCE, PRIVACY) with MASTG as the test reference. Static review of code and native configuration, secrets scan, read-only dependency advisories (for example `npm audit` without fix), and a check of privacy declarations (iOS privacy manifest, App Store App Privacy, Google Play Data safety, account deletion). Classifies each item as Finding, Potential risk or Verified vulnerability with evidence and severity, and writes docs/audit/SECURITY.md. Use for "security audit", "security review", "MASVS", "OWASP mobile", "pre-release security check", "is this secure", "privacy manifest", "data safety". Does not fix code and never tests production systems.
argument-hint: "[full | <MASVS group, e.g. storage> | <FEAT-NNN> | diff | release]"
---

# /mobile:security

## Purpose
Find and classify security and privacy weaknesses in the app, its native configuration and its dependencies, with evidence, so they can be prioritised and fixed through normal tasks. The review is static and read-only. It replaces the earlier "security-audit" skill.

## When to use
- Use: periodic security review; before a release (G6 relies on privacy declarations being correct); when a change touches auth, storage, networking, WebViews, deep links, IPC or third-party SDKs; to deepen the baseline security section of `/mobile:audit`.
- Do not use: to fix issues (create tasks and use `/mobile:bugfix` or `/mobile:feature`); to design auth or APIs (use `/mobile:api-design`); for penetration testing of production services (out of scope for this framework).

## Inputs
`$ARGUMENTS`:
| Argument | Scope |
|---|---|
| `full` (default) | All eight MASVS groups, secrets, dependencies, privacy declarations |
| `storage`, `crypto`, `auth`, `network`, `platform`, `code`, `resilience`, `privacy` | One group |
| `FEAT-NNN` | Code and config touched by that feature |
| `diff` | Changes on the current branch against its base (`git diff <base>...HEAD`) |
| `release` | `full`, at the release candidate commit, with emphasis on privacy declarations |

Also useful: data classification or threat model if one exists, and the user's resilience requirements (MASVS-RESILIENCE applies only when the user states the app needs protection against tampering or reverse engineering; otherwise record it as "not required — <reason>").

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `${CLAUDE_SKILL_DIR}/reference/masvs-checklist.md` (per-group checklist with control IDs and sources).
3. Existing `docs/audit/SECURITY.md` (previous items keep their IDs), `docs/architecture/OVERVIEW.md`, `API-CONTRACTS.md`, `DATABASE.md`, relevant ADRs.
4. Platforms from `.mobile-framework/config` (`platforms=`) or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`. Then, for each detected platform only, `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/security.md`.
5. Template `${CLAUDE_PLUGIN_ROOT}/templates/audit/SECURITY.md`.

## Workflow
1. **Fix the review point.** `git rev-parse --short HEAD`, `git status --short`. The report cites this commit. For `diff`, record the base.
2. **Map the attack surface** (read-only): data stored on device and where; network endpoints and TLS configuration; auth and session handling; WebViews and JavaScript bridges; deep links, URL schemes, exported components, extensions and other IPC; third-party SDKs; build types and release flags.
3. **Walk the checklist** for each group in scope, using the adapter's `security.md` for platform-specific files and APIs. Record what was checked even when nothing was found.
4. **Secrets scan.** Search the working tree and `git log -p` (bounded to the scope) for key and token patterns, `.env` files bundled into apps, credentials in `Info.plist`, `strings.xml`, `capacitor.config.*`, `app.json`. Report file path, line, secret **type** and variable name. Never print the value. Recommend rotation for anything committed.
5. **Dependency advisories.** Run only read-only audit commands of the package managers present (for example `npm audit` or `npm audit --json`; never `npm audit fix`). If a native ecosystem has no audit tool in the project, record NOT RUN with the reason. Do not install scanners without approval. Each advisory: package, installed version, advisory ID/URL, whether the vulnerable path is reachable (Finding) or not established (Potential risk).
6. **Privacy declarations.** Compare what the code and SDKs collect with: the iOS privacy manifest file(s) (`PrivacyInfo.xcprivacy`) of the app and its SDKs, the App Store App Privacy answers (ask the user; they live in App Store Connect), the Google Play Data safety form (ask the user), runtime permission usage strings, and account deletion (Apple guideline 5.1.1(v); Google Play account deletion policy). Details and sources are in the checklist.
7. **Delegate** the review to `mobile:security-reviewer` with: scope, commit, platforms, the checklist path, the adapter security file paths, and previous findings. It returns findings in chat; this skill writes them.
8. **Classify** each item (definitions in the template):
   - **Finding**: confirmed in code or config, with `file:line`.
   - **Potential risk**: plausible, not confirmed; state how to verify.
   - **Verified vulnerability**: reproduced in this session on a local or debug build, or an environment the user explicitly named, with steps. Never against production.
   Severity: Critical / High / Medium / Low / Info, with one line of reasoning.
9. **Write** `docs/audit/SECURITY.md` from the template. Keep earlier IDs; mark resolved items "Resolved in <commit>" only after re-checking the code.
10. **Tasks.** Offer to create `BUG-NNN` or `TASK-NNN` entries for Critical and High items; create only those the user wants tracked.

## Agent delegation
- `mobile:security-reviewer` (read-only, cannot edit files): the review itself, steps 3–6.
- `mobile:backend-specialist`: questions about server-side authorisation, token lifetimes and rate limits that the app code cannot answer.
- `mobile:release-manager`: input on App Privacy and Data safety answers when the user has them.

## Artifacts
- `docs/audit/SECURITY.md` (created or updated).
- Optional `specs/bugs/BUG-NNN-*.md` and `tracking/BACKLOG.md` rows for tracked items.

## Validation
- Every MASVS group in scope is marked reviewed (with what was checked) or out of scope (with reason).
- Every item has a classification, severity and evidence matching its class; no item is "Verified vulnerability" without reproduction steps.
- Dependency audit commands are listed with exact command and PASSED / FAILED / NOT RUN.
- No secret value appears in any output or file. `git diff --stat` shows only documentation changes.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Read-only toward code, config and dependencies; no `npm audit fix` or upgrades (safety rule 6). No exploits, fuzzers, scanners or credential tests against production systems or third-party services. Dynamic checks only on local or debug builds or environments the user explicitly names. Do not extract signing material or inspect keystores.

## Documentation updates
- `docs/audit/SECURITY.md`.
- `tracking/BACKLOG.md` and task/bug records for tracked items; `tracking/BLOCKERS.md` for Critical items that block a release.
- `tracking/CURRENT-FOCUS.md`: summary and next actions.
- An ADR when the user accepts a risk deliberately (for example no certificate pinning), using `${CLAUDE_PLUGIN_ROOT}/templates/architecture/ADR.md`.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include the commit reviewed, groups covered, counts by classification and severity, the dependency audit table, privacy declaration status, and the top items with IDs.
