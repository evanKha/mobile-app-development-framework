---
name: performance-audit
description: Measure and analyse mobile app performance - startup time (cold, warm), rendering and jank, memory, network, battery and energy, and app download/install size - with named profiling tools per platform, against budgets from the user or the PRD (or TBD). Measures before and after any change; never claims an improvement without a measurement. Writes a performance report and proposes tasks. Use for "performance audit", "slow startup", "jank", "dropped frames", "memory leak", "app size", "battery drain", "profile the app", "before/after measurement".
argument-hint: "[full | startup | rendering | memory | network | battery | size | compare <report>]"
---

# /mobile:performance-audit

## Purpose
Produce measured, reproducible numbers for the app's performance, find the main causes of poor results, and verify fixes by measuring again under the same conditions. Numbers come from tools run in this session or from verifiable reports (store consoles, CI artifacts) with dates. No number is estimated.

## When to use
- Use: before a release; when users or vitals report slowness, crashes from memory pressure or battery drain; after a performance fix (`compare`); when setting performance budgets.
- Do not use: to implement optimisations (create tasks; use `/mobile:feature` or `/mobile:bugfix`); for functional testing (use `/mobile:test`).

## Inputs
- `$ARGUMENTS`: `full` (default) or one area: `startup`, `rendering`, `memory`, `network`, `battery`, `size`. `compare <report path>` re-measures the areas of an earlier report with identical conditions.
- Budgets: from the PRD / NFRs or the user. If none exist, record measurements without pass/fail and propose budgets for approval (`${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, "Performance and quality numbers").
- Devices available (real devices strongly preferred; simulator numbers are recorded but not used to judge budgets).

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`.
2. `${CLAUDE_SKILL_DIR}/reference/measurement-method.md` (metric definitions, conditions to hold constant, what each area measures).
3. `docs/product/PRD.md` (NFRs), previous reports in `docs/quality/performance/`, `docs/architecture/OVERVIEW.md`.
4. Platforms from `.mobile-framework/config` (`platforms=`) or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`. Then for each detected platform only: Tier 1 (`capacitor`, `react-native`, `ios-native`) `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/performance.md`; Tier 2 (`flutter`, `android-native`) `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md`. Cross-platform apps also need the native side of each OS they ship on.

## Workflow
1. **Define the run.** Commit, build type (release or profiling build; debug builds distort timings, so state when one is used), app version and build number, device model, OS version, power state, network condition, data set (account, cache state). These conditions go in the report and must be repeated for `compare`.
2. **Choose tools per area** from the adapter's performance file. Record the tool name and version, the exact command or the instrument / profiler template used. If a tool is not installed or needs a device that is not available, the area is NOT RUN with the reason. Do not install tools or add profiling dependencies without approval.
3. **Measure** each area in scope using the method in the reference file: several runs (state how many), report median and spread, keep raw outputs or trace file paths. Store-console data (for example App Store Connect metrics, Android vitals) counts only when the user provides it or it is readable in this session; record its date range and label it "Reported by <source>".
4. **Analyse.** For results over budget or clearly anomalous, identify the cause with evidence (trace excerpt, hot function, large asset, request waterfall). Mark hypotheses as "Assumption" until a measurement confirms them.
5. **Recommend** changes with expected effect stated as a hypothesis to verify, not a promised number. Offer to create tasks; each task's acceptance criterion is a measured target under the recorded conditions.
6. **Compare mode.** Re-measure with the same conditions. Report before, after, delta, and whether the delta exceeds run-to-run spread. If conditions differ, say so and do not claim an improvement.
7. **Write the report** from `${CLAUDE_PLUGIN_ROOT}/templates/quality/PERFORMANCE-REPORT.md` to `docs/quality/performance/YYYY-MM-DD-<scope>.md`.
8. **Budgets.** If budgets were proposed, ask the user to approve them and record the decision in `tracking/PROJECT-STATUS.md` and the PRD NFR section (or a proposed edit if the PRD is approved and owned by the product manager).

## Agent delegation
- `mobile:mobile-architect`: root-cause analysis that touches architecture (startup work, state management, list virtualisation, caching).
- `mobile:ios-specialist` / `mobile:android-specialist`: Instruments, Android profilers, native traces, build-size analysis.
- `mobile:qa-engineer`: repeatable measurement procedure and device matrix.
- `mobile:backend-specialist`: payload size, request count and latency issues on the server side.

## Artifacts
- `docs/quality/performance/YYYY-MM-DD-<scope>.md`.
- Optional tasks in `tracking/BACKLOG.md`; proposed budgets.

## Validation
- Every measured value has tool, conditions, run count and raw evidence location.
- Every area in scope is PASSED / FAILED (against an approved budget), "Measured, no budget" or NOT RUN with a reason.
- No improvement is claimed without a before and after under the same conditions.
- No application code was changed by this skill (`git diff --stat`).

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Do not load-test or benchmark production backends. Do not install profilers, SDKs or dependencies without approval. Do not change signing or build configuration to make a profiling build; if a profiling build configuration is needed, propose it as a task. Traces can contain user data: use test accounts and do not commit trace files with personal data.

## Documentation updates
- The report; `tracking/CURRENT-FOCUS.md` (results, next actions); `tracking/BACKLOG.md` for tracked tasks; decision log for approved budgets.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. The verification table lists each area with tool, device, median value, budget and result; add the top causes found and the next measurement to run.
