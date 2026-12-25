---
name: product-review
description: Reviews the existing features of a mobile app from the user's point of view, compares them with leading competitors and proposes prioritised improvements (P0-P3 with User Value, Impact, Effort, Differentiation), delight ideas, a roadmap and a Top 5. Use when the user asks for a "product review", "feature review", "evaluate the current features", "UX critique of the app", "gap analysis against competitors", "what should we improve next", "feature enhancement", "đánh giá tính năng", "phân tích đối thủ và đề xuất cải tiến". Not for validating a new app idea, competitor research alone, or implementing changes.
argument-hint: "[full | FEAT-NNN[,FEAT-NNN...] | <feature name>]"
---

# /mobile:product-review

## Purpose
Turn the features an app already has into a short, evidence-based list of improvements worth making. The result is a report the user can decide from. The aim is better existing features, not more features; working as coded is not proof that a feature is good.

## When to use
- Use: planning the next version of an existing app; ratings, retention or feedback suggest a weak experience; checking how existing features stand against competitors.
- Do not use: a new idea (`/mobile:idea`); market or competitor facts without a review of this app (`/mobile:research`); a technical baseline (`/mobile:audit`); screen specs or an accessibility pass (`/mobile:design`); deciding scope (`/mobile:prd`).

## Inputs
- `$ARGUMENTS`: `full` (default, every live feature), or one or more features by `FEAT-NNN` or name.
- `docs/features/FEATURE-INVENTORY.md`, the app code, and `docs/product/*` if present.
- From the user, if they have it: target users, regions, known competitors, analytics, store reviews, support tickets, screenshots. Ask once, in one message. Missing items become stated limits, not blockers.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`.
2. `${CLAUDE_SKILL_DIR}/reference/review-method.md` (feature lenses, evidence kinds, priority rules, scoring).
3. `${CLAUDE_PLUGIN_ROOT}/templates/product/PRODUCT-REVIEW.md`.
4. `docs/product/MARKET-RESEARCH.md`, the latest report in `docs/product/reviews/`, and monitoring reports in `docs/operations/monitoring/`, if present.

## Workflow
1. **Establish what exists.** Read `docs/features/FEATURE-INVENTORY.md`. If it is missing, or older than the last change to the reviewed screens, do the feature inventory step of `/mobile:audit features` for the scope first (project not initialised: keep the inventory inside the report and use feature names instead of IDs). Check each in-scope feature in code and record its real state: works, partial, visible but does nothing, or claimed (README, store listing, onboarding) but absent. A problem that affects the whole app, such as a build that cannot work, gets its own "App-wide" row; a serious problem in a feature outside the scope is listed in Limits, not reviewed. If the inventory contradicts the code, correct that row and say so in the report.
2. **Look at the app.** If the app can run, or the user has screenshots, inspect the main path of each feature and record how. Otherwise write "not visually inspected" in the report. Do not install dependencies or change files to make it run without approval.
3. **Review each feature** with the lenses in the reference: strengths, weaknesses, likely user pain, what to improve. Count the steps of the main path from code or screen.
4. **Research competitors.** Pick three to five, including the substitute users would otherwise use, and say why each was chosen. Reuse `MARKET-RESEARCH.md` rows after re-checking them. Delegate the rest to `mobile:market-researcher`: how each competitor handles **the reviewed features**, what users praise, and what they repeatedly complain about.
5. **Compare per feature.** For every reviewed feature: this app, each competitor, the gap, and a verdict: `close the gap`, `do it differently` or `ignore`, with the reason. A competitor having something is not a reason by itself.
6. **Propose improvements.** Each one names the feature, the user problem with its evidence, the change, and the steps removed or value gained. Mark its type: `defect`, `improve` or `new`. Hiding a dead control or false claim is a `defect`; building what was promised is `new`. A `new` proposal also says why improving an existing feature is not enough.
7. **Prioritise** with the rules in the reference. Assign the priority from its rule first, then rate the four dimensions with a one-line basis.
8. **Write the report** from the template to `docs/product/reviews/YYYY-MM-DD-<scope>.md`. Fill every section in order.
9. **If time or calls are limited**, keep every feature in the review and cut research in this order: fewer competitors (minimum two), then comparison only for features with a P0 or P1 candidate, then review themes. State in Limits what was cut.
10. **Ask the user which proposals to take forward.** Route each accepted one:

| Accepted proposal | Next step |
|---|---|
| `defect` | `/mobile:bugfix` |
| `improve` or `new`, one feature | `/mobile:feature` (small and low-risk: `/mobile:feature quick`) |
| Changes to scope, positioning or several features | `/mobile:prd` |
| P3, or evidence too thin | The cheapest test that would settle it; no backlog row until it does |

## Agent delegation
- `mobile:market-researcher` (read-only): competitor and review evidence.
- `mobile:ui-ux-designer`: feature review with the lenses, for apps with many screens. Ask for findings, not design documents.
- `mobile:product-manager`: challenge the priorities and the Top 5 before the report is final.
- For a scope of one to three features, do the review and prioritisation directly; delegate only the research.
- If agents are unavailable, do the step yourself and say in Limits that priorities were not independently challenged.

## Artifacts
- `docs/product/reviews/YYYY-MM-DD-<scope>.md` (template `templates/product/PRODUCT-REVIEW.md`).
- `docs/features/FEATURE-INVENTORY.md` when it was missing, stale or contradicted by the code, and the project is initialised.

## Validation
- Every in-scope feature has a row in the feature table and the comparison table, with its `FEAT-NNN` where one exists.
- Every statement about this app cites `file:line`, a screen seen, or data from the user.
- Every competitor cell cites a source ID, or says "not found". Every source has a URL (or "supplied by the user"), access date and label.
- Every proposal states the evidence kind behind its user problem. A proposal resting only on a hypothesis is P3.
- Every P0 names which P0 condition it meets.
- The Top 5 are proposals from the list, in the order to do them.
- `git status -uall` shows no changed files outside `docs/` and `tracking/`.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Specific to this skill: read-only toward app code; no accounts, installs or purchases to inspect a competitor; no user quotes, ratings, usage numbers or conversion gains without a source; no names from reviews; summarise reviews instead of copying them. The user decides priorities and scope; the report proposes.

## Documentation updates
- The report and, if needed, the inventory.
- `docs/product/MARKET-RESEARCH.md`, if it exists: a dated line linking the report.
- `tracking/CURRENT-FOCUS.md`: review done, decisions pending, next action.
- `tracking/BACKLOG.md`: only proposals the user accepted after seeing the report (a request made beforehand to "add the tasks" is not acceptance), created by the skill they were routed to.
- If the project is not initialised (`.mobile-framework/config` missing): write only the report, and mention `/mobile:project-init`.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include the scope, features reviewed and how (code, rendered, user data), competitors and source counts by label, proposals per priority, the Top 5, what could not be checked, and the decision needed from the user.
