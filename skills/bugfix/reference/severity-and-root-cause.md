# Severity and root-cause method

## Severity (framework default; a project's own scale in `docs/quality/TEST-STRATEGY.md` takes precedence)
| Severity | Definition | Examples | Handling |
|---|---|---|---|
| S1 Critical | Crash or hang on a core path for many users, data loss or corruption, security or privacy exposure, payments broken, app unusable | Crash on launch, tokens leaked to logs, account data deleted | Start now. Task priority P0. Security → `mobile:security-reviewer`. If in production, plan a hotfix with `/mobile:release` |
| S2 Major | Core feature broken or wrong for a significant group, no reasonable workaround | Login fails on one OS version, sync silently drops records | P1. Hotfix decision with the user |
| S3 Minor | Feature works with a workaround, or a non-core feature is broken | Pull-to-refresh fails, wrong sort order | P2. Next regular release |
| S4 Trivial | Cosmetic, copy, layout glitch without functional impact | Truncated label, misaligned icon | P3 |
Severity is a judgement about impact; record the reason. Priority (P0–P3) may differ if the user decides so (record it).

## Reproduction ladder (use the first that works)
1. Failing automated test at the lowest level that shows the bug (unit → integration → UI/e2e).
2. Scripted steps on a named simulator/emulator with OS version.
3. Steps on a named physical device (model, OS).
4. Reproduction from production evidence only (crash report with symbolicated stack, logs). Label "not reproduced locally".
For intermittent bugs: record attempts and hit rate, and the conditions varied (network, locale, time zone, fresh install vs update, background/resume, low memory, permission denied).

## Root-cause evidence chain
Write the chain in the bug spec, one line per link, each with evidence:
```
Symptom:      <observed>                         — evidence: <test output / log / screenshot ref>
Failing path: <function / component>             — evidence: <file:line, stack frame>
Cause:        <the wrong assumption or code>     — evidence: <file:line, data, config>
Introduced:   <commit or "pre-existing">         — evidence: <git log -S / git bisect result, or "not determined">
Confirmed by: <experiment that changes only the cause and makes the symptom disappear>
```
Rules:
- A cause is **confirmed** only when an experiment or test isolates it. Otherwise label it **hypothesis** and list what would confirm it.
- Do not stop at the line that throws; ask why the bad state was possible.
- Check siblings: the same pattern elsewhere in the code, the other platform, older app versions still in use.
- `git bisect` changes the working tree: run it only with a clean tree and tell the user first; end with `git bisect reset`.

## Useful evidence sources
- Native crash logs and symbolicated stacks (Xcode Organizer, Android Studio Logcat, the project's crash reporter). Never paste user identifiers or tokens into docs.
- Platform troubleshooting guides in `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/troubleshooting.md` (Tier 1 platforms).
- `git log -S '<symbol>'` and `git log -p -- <file>` for when the code changed.
- Server responses from a non-production environment (with `mobile:backend-specialist`).

## Hotfix path (production S1/S2)
1. Fix on a branch from the released version's tag or release branch, with the same regression-test rule.
2. Keep the change minimal; no unrelated changes or dependency upgrades unless they are the fix and approved.
3. Hand over to `/mobile:release` for versioning, build, gates G6 (readiness), G7 (submission) and G8 (rollout). Note in `tracking/RELEASE-STATUS.md`.
4. Make sure the fix is also merged back to the main development branch (ask before any push or merge).
