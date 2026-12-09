---
name: design
description: Design the user experience of a mobile app or feature - user flows, navigation and information architecture, design system tokens and components, per-screen UI specifications with loading / empty / error / offline / permission-denied states, and accessibility (WCAG 2.2, Apple HIG and Material guidance, Dynamic Type and Android font scaling, VoiceOver and TalkBack, touch targets, contrast). Runs approval gate G2. Delegates to mobile:ui-ux-designer. Never claims visual validation without rendering. Use for "user flow", "wireframe", "screen spec", "navigation", "design system", "accessibility", "UI spec".
argument-hint: "[full | flows | navigation | system | screens FEAT-NNN | review]"
---

# /mobile:design

## Purpose
Specify how the app flows, looks and behaves so developers can build UI without guessing, and get the user's approval (gate G2) before UI implementation starts.

## When to use
- Use: after G1 for new scope; when a feature spec needs screens; when extending the design system; for a usability and accessibility review of existing UI (`review`).
- Do not use: product scope or priorities are undecided (`/mobile:prd` first); implementing UI in code (`/mobile:feature`); choosing UI frameworks or navigation libraries (`/mobile:architect`); running accessibility tests on a build (`/mobile:test`).

## Inputs
- `$ARGUMENTS`: `full` (default: flows, navigation, design system, screens for the approved scope), `flows`, `navigation`, `system`, `screens FEAT-NNN`, or `review` (existing UI, read-only).
- Approved `docs/product/PRD.md` (G1 recorded for the scope), feature `requirements.md` files.
- Brand assets or an existing design system; accessibility or compliance targets from the PRD NFRs.
- Brownfield: existing theme files, component library and screens (read-only), screenshots if the user has them.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. Templates: `${CLAUDE_PLUGIN_ROOT}/templates/design/USER-FLOWS.md`, `${CLAUDE_PLUGIN_ROOT}/templates/design/NAVIGATION.md`, `${CLAUDE_PLUGIN_ROOT}/templates/design/DESIGN-SYSTEM.md`, `${CLAUDE_PLUGIN_ROOT}/templates/design/UI-SPEC.md`.
3. `${CLAUDE_SKILL_DIR}/reference/accessibility.md` (sourced targets and the per-screen checklist).
4. `${CLAUDE_SKILL_DIR}/reference/platform-ui.md` (iOS HIG vs Material vs web-in-Capacitor conventions).
5. Platform: read `.mobile-framework/config` `platforms=` or run `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`, then only `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md` for those platforms (UI toolkit constraints). If no platform is chosen yet, design platform-neutral and mark platform-specific choices "pending /mobile:architect".

## Workflow
1. **Check G1** for the scope in the decision log. If missing, stop with `NEEDS APPROVAL (G1)` and point to `/mobile:prd`.
2. **Map stories to flows.** List every in-scope user story and the flow that covers it. Entry points include cold start, deep link, push tap and return from background where relevant.
3. **Flows** (`docs/design/USER-FLOWS.md`): Mermaid per flow, with branches for error, empty, offline, permission denied and session expired.
4. **Navigation and IA** (`docs/design/NAVIGATION.md`): top-level structure (tabs, stack, drawer), screen inventory, back behaviour per platform, deep-link routes, modal vs push decisions.
5. **Platform convention decisions.** For each pattern (navigation bar, tab bar, sheets, dialogs, date pickers, typography), decide shared look or platform-adaptive using `reference/platform-ui.md`, and record the decision with reasons in NAVIGATION.md.
6. **Design system** (`docs/design/DESIGN-SYSTEM.md`): tokens (colour with contrast ratios computed against their backgrounds, type scale that supports Dynamic Type / font scaling, spacing, radius, elevation), light and dark themes, component inventory with variants and states. Brownfield: document existing tokens from the theme code first; propose changes separately.
7. **Screen specs** (`docs/design/ui-specifications/FEAT-NNN-<screen-slug>.md` from the UI-SPEC template): purpose, layout wireframe (text or Mermaid), components, every state (loading, empty, error, offline, permission denied, or N/A with reason), copy, interactions, keyboard behaviour, accessibility notes, platform differences.
8. **Accessibility pass.** Run the checklist in `reference/accessibility.md` per screen. Numeric targets come only from the sourced table there or from a page opened today with its URL.
9. **Visual validation status.** If screens were rendered and inspected (prototype in a browser, simulator, design tool export), say how and attach the evidence path. Otherwise write "not visually inspected" in each spec. Never imply otherwise.
10. **Ask for G2** per the gate format: flows and screen specs for the slice, what approval unlocks (UI implementation tasks), open questions. Record the decision in the decision log and in USER-FLOWS.md status.

## Agent delegation
- `mobile:ui-ux-designer`: flows, navigation, design system, screen specs, accessibility notes and the G2 question.
- `mobile:product-manager`: scope questions raised during design (do not change scope here).
- `mobile:mobile-architect`: feasibility of a UI pattern on the chosen stack (e.g. custom transitions, native components inside a WebView).

## Artifacts
- `docs/design/USER-FLOWS.md`, `docs/design/NAVIGATION.md`, `docs/design/DESIGN-SYSTEM.md`.
- `docs/design/ui-specifications/FEAT-NNN-<screen-slug>.md`, one per screen.
- UI sections of `specs/features/FEAT-NNN-*/requirements.md` link to the screen specs.

## Validation
- Every in-scope user story maps to at least one flow and one screen spec.
- Every screen spec covers loading, empty, error, offline and permission-denied states, or marks each N/A with a reason.
- Every interactive component has an accessible name, role, focus order position and a touch-target note.
- Every numeric accessibility target cites its source and date. Colour pairs list a computed contrast ratio.
- Platform convention decisions are recorded.
- Each spec states its visual validation status truthfully.
- G2 is recorded as approved for the slice, or the outcome is `NEEDS APPROVAL (G2)`.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Specific to design: no changes to app code, themes in code or bundled assets; `review` mode is read-only; no claims of visual or accessibility conformance without inspection in this session; no guideline numbers from memory.

## Documentation updates
- The artifacts above.
- `tracking/PROJECT-STATUS.md` decision log: G2 row.
- `tracking/CURRENT-FOCUS.md`: design state and next action (`/mobile:architect` or the first feature spec).

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`. Include story-to-screen coverage (n of m), screens with all states covered, accessibility items open, visual validation status, platform decisions made, and the G2 state.
