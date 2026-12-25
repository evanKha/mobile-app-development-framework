---
name: research
description: Market, competitor, technology and platform-feasibility research for a mobile app. Delegates evidence gathering to the read-only mobile:market-researcher agent and writes docs/product/MARKET-RESEARCH.md, with every finding labelled Verified / Reported / Assumption / Unverified and carrying a source URL and access date. Use for "competitor analysis", "similar apps", "market research", "is X possible on iOS/Android", "which API/SDK supports", "feasibility check". Argument picks the scope: market, competitors, technology or feasibility.
argument-hint: "[market | competitors | technology | feasibility] [question]"
---

# /mobile:research

## Purpose
Answer specific research questions with sourced evidence so product and technical decisions do not rest on guesses. The agent gathers; this skill frames the questions, writes the document and states what remains unknown.

## When to use
- Use: before or during `/mobile:prd` (competitors, user needs, business model constraints); before `/mobile:architect` (capability and SDK feasibility on candidate platforms); when a decision depends on a store rule or platform limit.
- Do not use: reviewing this app's own features against competitors (`/mobile:product-review`); deciding MVP scope (`/mobile:prd`); choosing the stack (`/mobile:architect`, which may call this research); dependency vulnerability checks (`/mobile:security`); release-time store requirement checks (release-manager in `/mobile:release`).

## Inputs
- `$ARGUMENTS`: a scope and optionally a question.
  - `market`: audience, segments, demand signals, business models and store rules that affect monetisation.
  - `competitors`: similar apps and substitutes, features, platforms, pricing model, review themes.
  - `technology`: APIs, SDKs, services and libraries for a needed capability, with current stable versions.
  - `feasibility`: whether a required capability works on the target platforms within OS and store limits.
  - No scope: ask which decision the research supports and pick the scope with the user.
- `docs/product/IDEA-BRIEF.md`, `docs/product/PRD.md` (if any), target regions and platforms.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`.
2. `${CLAUDE_PLUGIN_ROOT}/templates/product/MARKET-RESEARCH.md`.
3. `${CLAUDE_SKILL_DIR}/reference/research-scopes.md` (question patterns, source priorities, per-scope output).
4. Existing `docs/product/MARKET-RESEARCH.md` (extend it; do not discard earlier findings).
5. `technology` / `feasibility` only: `${CLAUDE_PLUGIN_ROOT}/docs/research/mobile-platform-research.md` as a dated starting point, and `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md` for the platforms detected (`.mobile-framework/config` `platforms=`) or under evaluation. No other adapters.

## Workflow
1. **Frame the questions.** Write each research question with the decision it supports, e.g. "Can the app record location in the background on iOS and Android? → decides whether FEAT-004 is in the MVP". Two to six questions per run. Confirm them with the user.
2. **Check what is already known.** Reuse findings already in `docs/product/MARKET-RESEARCH.md` or the platform research notes, but treat them as needing re-verification if the decision depends on them.
3. **Delegate** to `mobile:market-researcher` with: the questions, the decision each supports, the scope, regions, candidate platforms, and the rule that every statement needs a label, URL and access date. Ask for the agent's output format (summary, findings table, competitor matrix or feasibility table, risks, recommendations).
4. **Review the findings before writing.** Reject or relabel any statement without a URL as Assumption or Unverified. Check that version and policy facts come from official sources (vendor docs, store policy pages, release notes). Spot-check at least one Verified item per question by opening its URL yourself.
5. **Write** `docs/product/MARKET-RESEARCH.md` from the template. Add a dated section per run (`## Run YYYY-MM-DD — <scope>`) if the document already exists. Fill "Not verified" with everything that could not be confirmed.
6. **Summarise** for the user: answer per question in two to five lines, the gaps, and which decisions can now be made.
7. **Route follow-ups.** Feasibility blockers become `BLK-NNN` entries only if they block current work; otherwise record them as risks in the document and in the PRD risks section via `/mobile:prd`.

## Agent delegation
- `mobile:market-researcher` (read-only; cannot write files): all evidence gathering. This skill writes the documents.
- `mobile:mobile-architect`: only to interpret technology or feasibility findings against an existing architecture (brownfield) or a draft architecture.

## Artifacts
- `docs/product/MARKET-RESEARCH.md` (created or extended).
- `tracking/BLOCKERS.md` entries for blocking feasibility findings, if any.

## Validation
- Every research question has an answer or "could not determine — <reason>".
- Every factual statement carries a label; every Verified or Reported item has a URL and access date (2026-12-09 format).
- No invented numbers: market sizes, downloads, ratings, revenue and pricing appear only with a source.
- Version and capability facts come from official documentation, not blogs.
- Recommendations reference specific findings rows.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Specific to research: read-only toward the app repository except the research document; do not sign up for services, accept terms, install apps or download files to collect data; quote sources briefly and summarise in your own words.

## Documentation updates
- `docs/product/MARKET-RESEARCH.md`.
- `docs/product/IDEA-BRIEF.md` "Validation status": update hypothesis rows the findings confirm or invalidate.
- `tracking/CURRENT-FOCUS.md`: research done, open questions, next action.
- `tracking/BLOCKERS.md` if a finding blocks planned work.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include the scope, the questions with one-line answers, finding counts by label, the items left unverified, and the decision that is now unblocked.
