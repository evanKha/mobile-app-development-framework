# UI spec — <screen name>

_File: docs/design/ui-specifications/FEAT-NNN-<screen-slug>.md · Feature: FEAT-NNN · Stories: US-NNN · Updated: YYYY-MM-DD · Status: Draft | Approved (G2, YYYY-MM-DD)_
_Visual validation: not visually inspected | inspected on <device / simulator / browser> with <tool>, YYYY-MM-DD, evidence: <path>_

## Purpose
<!-- One or two sentences: what the user accomplishes here. -->

## Entry and exit
- **Reached from:**
- **Leads to:**
- **Back behaviour:** <!-- iOS / Android; see NAVIGATION.md -->

## Layout
<!-- Text or ASCII wireframe, or Mermaid. Name each component as in DESIGN-SYSTEM.md. -->
```
+--------------------------------+
| [Nav bar: title, action]       |
|                                |
| [Content]                      |
|                                |
| [Primary button]               |
+--------------------------------+
```
- **Safe areas / edge-to-edge:** <!-- which edges are inset, what draws behind system bars -->

## Components
| Component | Variant | Data shown | Interaction | Notes |
|---|---|---|---|---|

## States
<!-- Every row filled, or "N/A — <reason>". -->
| State | Trigger | What the user sees | Actions available |
|---|---|---|---|
| Loading | | | |
| Content | | | |
| Empty | | | |
| Error (server / validation) | | | |
| Offline | | | |
| Permission denied | | | |
| Session expired | | | |

## Copy
| Key | Text | Notes (length limits, localisation) |
|---|---|---|

## Interactions
- Gestures and their non-gesture alternatives:
- Keyboard (type, return action, what stays visible):
- Haptics:
- Transitions:

## Accessibility
<!-- Checklist: skills/design/reference/accessibility.md. Cite sources for numeric targets. -->
| Element | Accessible name | Role | Focus order | Touch target | Contrast (light / dark) |
|---|---|---|---|---|---|

- **Largest text size behaviour (Dynamic Type / font scale):**
- **Screen reader announcements (loading, errors, results):**
- **Reduced motion:**
- **Colour independence:**

## Platform differences
| Element | iOS | Android | Web (Capacitor) |
|---|---|---|---|

## Acceptance criteria (UI)
- [ ] <!-- Given / When / Then, traceable to the feature's acceptance-criteria.md -->

## Open questions
-
