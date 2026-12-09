---
name: idea
description: Validate an app idea or a problem before product definition. Captures the problem, target audience, current alternatives, value proposition and constraints in docs/product/IDEA-BRIEF.md, names the riskiest assumptions, proposes cheap validation experiments, labels every statement Assumption or Verified, and ends with a continue / pivot / stop recommendation with reasons. Use for "validate my idea", "is this worth building", "problem validation", "idea brief", or before /mobile:prd. Never invents market numbers.
argument-hint: "[short idea description | update]"
---

# /mobile:idea

## Purpose
Decide, with evidence, whether an idea is worth defining further. The output is an idea brief that separates what is known from what is assumed, and a recommendation the user can act on.

## When to use
- Use: a new app idea; a new product direction inside an existing app; revisiting a brief after experiments return results (`update`).
- Do not use: writing requirements or MVP scope (use `/mobile:prd`); competitor or technology research in depth (use `/mobile:research`); a single feature for an existing product that is already validated (use `/mobile:feature`).

## Inputs
- `$ARGUMENTS`: a short description of the idea, or `update` to revise an existing brief with new evidence.
- The user's own knowledge: who has the problem, how they cope today, any evidence they hold (interviews, support tickets, analytics, reviews).
- Existing `docs/product/IDEA-BRIEF.md` if present.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `${CLAUDE_PLUGIN_ROOT}/templates/product/IDEA-BRIEF.md`.
3. `${CLAUDE_SKILL_DIR}/reference/validation-methods.md` (assumption mapping, experiment types, decision rules).
4. Existing `docs/product/*` and `tracking/CURRENT-FOCUS.md`. Brownfield: also `docs/features/FEATURE-INVENTORY.md` to see whether the idea overlaps existing features.

## Workflow
1. **Capture the idea in the user's words.** Restate it in one paragraph and confirm. Do not reframe it into a different product.
2. **Ask only for gaps.** Problem (who, when, how often, current workaround), audience segments, use cases, platform targets, constraints (budget, team skills, deadline, compliance, offline), success criteria. Ask at most five questions at a time. Offer a default for each gap and mark it **Assumption**.
3. **Alternatives.** List what the audience uses today: competing apps, web tools, spreadsheets, manual processes, doing nothing. Each entry is labelled. If the user wants evidence about competitors, delegate a narrow question to `mobile:market-researcher` (step 5) or suggest `/mobile:research competitors`.
4. **Riskiest assumptions.** List every hypothesis the idea depends on (problem, solution, market, feasibility, business). Rank by impact if wrong × how little evidence exists. Name the top three as the riskiest.
5. **Evidence (optional, bounded).** For the riskiest assumptions only, ask `mobile:market-researcher` for public evidence. Record what returns with its label, URL and date. If nothing is found, keep the label **Assumption** or **Unverified**.
6. **Validation experiments.** For each riskiest assumption, propose one cheap experiment from the reference file: what to do, who runs it, the signal that would confirm or invalidate it, and a pass/fail threshold **set by the user**. Do not run experiments that contact people or spend money; the user runs them.
7. **Write or update** `docs/product/IDEA-BRIEF.md` from the template. Fill "Validation status" with one row per hypothesis, numbered `H-NN` (experiments `E-NN`; both IDs are local to the brief). Add two sections at the end of the document: `## Riskiest assumptions and experiments` and `## Recommendation`.
8. **Recommend** continue, pivot or stop, applying the decision rules in the reference file. State the reasons as links to hypotheses rows. A recommendation to continue while the riskiest assumptions are still unvalidated is allowed, but it must say so.
9. **Confirm with the user** that the brief reflects their intent. Set the brief status (Draft, Validated or Rejected) only from the user's answer.

## Agent delegation
- `mobile:market-researcher` (read-only): specific evidence questions about the problem, audience or alternatives. Give it the question and the decision it supports; it returns labelled findings. This skill writes the document.
- `mobile:product-manager`: only when the user asks to move straight on to vision or MVP framing; otherwise hand off through `/mobile:prd`.

## Artifacts
- `docs/product/IDEA-BRIEF.md` (created or updated).
- Optional: rows in `tracking/BACKLOG.md` for experiments the user wants tracked (as tasks with `Feature: none`).

## Validation
- Every statement in the brief carries a label: **Verified** (source URL and date, or evidence the user supplied and named), **Reported**, **Assumption** or **Unverified**.
- No market size, download count, revenue, conversion rate or user quote appears without a source.
- Alternatives section lists at least the "do nothing / current workaround" option.
- Top three riskiest assumptions each have an experiment with a user-set threshold, or "threshold TBD — user".
- The recommendation is one of continue / pivot / stop and cites the hypothesis rows it rests on.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Specific to this skill: never invent statistics, personas presented as real, or interview results; never contact users, post surveys, sign up for services or spend money to validate; the user runs experiments that involve other people.

## Documentation updates
- `docs/product/IDEA-BRIEF.md`.
- `tracking/CURRENT-FOCUS.md`: idea validation state and the next action (an experiment, `/mobile:research`, or `/mobile:prd`).
- `tracking/PROJECT-STATUS.md` decision log: the user's continue / pivot / stop decision, if they made one.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include counts of hypotheses by label, the three riskiest assumptions, the recommendation with its reasons, and the next step (usually an experiment, `/mobile:research`, or `/mobile:prd`).
