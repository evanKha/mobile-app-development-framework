# Idea validation methods

Reference for `/mobile:idea`. Methods are general product practice, not sourced facts. Thresholds are always set by the user.

## Hypothesis types
| Type | Question it answers | Example form |
|---|---|---|
| Problem | Does the problem exist, for whom, how often, how painful? | "<segment> loses time on <task> at least weekly" |
| Solution | Would this approach solve it better than current alternatives? | "<segment> prefers a mobile flow over <current tool>" |
| Market | Are there enough reachable people, and will they adopt or pay? | "<segment> can be reached through <channel>" |
| Feasibility | Can it be built on the target platforms within the constraints? | "Background location works within OS limits for <use case>" |
| Business | Does the model work (pricing, store fees, costs, policy)? | "Users accept a subscription for <value>" |

## Ranking riskiest assumptions
Score each hypothesis 1–3 on two axes and multiply:
- **Impact if wrong:** 3 = the product fails, 2 = major rework, 1 = minor change.
- **Evidence gap:** 3 = no evidence, 2 = indirect or Reported evidence, 1 = Verified evidence.

Highest products first. Ties go to the hypothesis that is cheaper to test.

## Experiment types (cheapest first)
| Experiment | Tests | Run by | Typical signal |
|---|---|---|---|
| Desk research | Problem, market, feasibility | `mobile:market-researcher` | Sourced evidence or its absence |
| Problem interviews (5–10 people of the segment) | Problem | User | Unprompted description of the problem and current workaround |
| Review mining of alternatives | Problem, solution | `mobile:market-researcher` (public store reviews) | Recurring complaints, with links |
| Landing page or waitlist | Market | User | Sign-ups from a defined audience |
| Clickable prototype / concierge test | Solution | User (with `/mobile:design` output) | Task completion, stated willingness to switch |
| Technical spike | Feasibility | Developer, after approval | Works / fails on a real device, with evidence |

Experiments that contact people, publish pages or spend money are proposed only; the user decides and runs them.

## Decision rules
- **Continue:** no problem hypothesis invalidated, and either the riskiest assumptions are validated or the user accepts the remaining risk explicitly.
- **Pivot:** the problem is confirmed but the solution, audience or business model hypothesis is invalidated. Name what changes.
- **Stop:** the problem hypothesis is invalidated, or a feasibility or policy blocker has no workaround within the constraints.
- **Not enough evidence:** say so. Recommend the next experiment instead of forcing a decision.

## Writing the recommendation
```markdown
## Recommendation
**Continue | Pivot | Stop** — <one sentence>
- Based on: H-02 (Verified), H-05 (Invalidated), ...
- Remaining risk: H-03 (Assumption) — tested by experiment E-01
- Next step: <experiment or command>
```
