# {{PROJECT_NAME}} — project rules

<!--
Owned by this project. The mobile framework creates this file once and never updates or overwrites it (`/mobile:update` leaves it alone).
Claude Code loads it with the framework rules in .claude/rules/mobile-framework.md. Skills apply these rules on top of the framework's.

Precedence: a project rule may ADD a requirement or make one STRICTER. It cannot remove or weaken a framework approval gate,
a safety rule, or the evidence requirement (PASSED / FAILED / PARTIAL / NOT RUN). When a rule here conflicts with those,
the framework wins and Claude says so.

Write short, checkable rules: one bullet each. Delete the examples you do not want. Empty sections are fine.
-->

## Context
<!-- Facts every session should know that are not in CLAUDE.md "Project facts": domain, users, regulatory scope, team conventions.
Example: - Banking app for SME owners in Vietnam; all user-facing text is Vietnamese first, English second. -->

## Rules

### Specs
<!-- Applied by /mobile:feature, /mobile:bugfix, /mobile:prd.
Example: - Write requirements and acceptance criteria in Vietnamese; keep IDs and SHALL/MUST in English. -->

### Tasks
<!-- Applied when tasks are created or moved (/mobile:feature, /mobile:implementation).
Example: - No task larger than one day; split it. -->

### Code
<!-- Applied by /mobile:implementation, /mobile:code-review, /mobile:migrate.
Example: - New screens use the design-system components in src/ui only. -->

### Tests
<!-- Applied by /mobile:test and the DONE check.
Example: - Every UI acceptance criterion has a Maestro flow in e2e/. -->

### Review
<!-- Applied by /mobile:code-review.
Example: - A change touching payments needs a second human reviewer before merge. -->

### Release
<!-- Applied by /mobile:release, /mobile:deploy, /mobile:app-store-preparation. Gates G4–G8 always stay.
Example: - Staged rollout starts at 5% and holds 48 hours before 20%. -->

### Documentation
<!-- Applied by /mobile:handoff and every documentation duty.
Example: - Session handoffs in Vietnamese. -->
