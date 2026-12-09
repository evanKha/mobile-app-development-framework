# Navigation and information architecture — <app name>

_Updated: YYYY-MM-DD · Status: Draft | Approved (G2, YYYY-MM-DD) · Platforms: <ios, android, web>_

## Top-level structure
<!-- Tabs, stack, drawer, rail. State which on each platform and screen size. -->
```mermaid
flowchart TD
  root[App start] --> auth{Signed in?}
  auth -- no --> onboarding[Onboarding / Sign in]
  auth -- yes --> tabs[Tab container]
  tabs --> t1[Tab 1: <name>]
  tabs --> t2[Tab 2: <name>]
  t1 --> d1[Detail]
```

## Screen inventory
| Screen | Spec file | Feature | Reached from | Presentation (push / modal / sheet / tab) | Requires sign-in? |
|---|---|---|---|---|---|
| <name> | ui-specifications/FEAT-NNN-<slug>.md | FEAT-NNN | | | |

## Back behaviour
<!-- Per screen and overlay. Android system back and predictive back; iOS back button and swipe-back; Capacitor backButton handling. -->
| Screen / overlay | iOS | Android system back | Unsaved input? | At root |
|---|---|---|---|---|
| | | | confirm discard / keep draft / N/A | leave app / N/A |

## Entry points and deep links
| Entry point | Route / URL | Target screen | Signed-out behaviour | Notes |
|---|---|---|---|---|
| Cold start | — | | | |
| Push notification tap | | | | |
| Universal link / App Link | | | | Domain association is configured in architecture, not here |

## State restoration
<!-- What the user sees after the OS kills the app in the background, after sign-out, after an update. -->

## Platform convention decisions
| Pattern | Decision (shared / platform-adaptive) | Reason | Affected screens |
|---|---|---|---|
| Top-level navigation | | | |
| Back affordance | | | |
| Dialogs and sheets | | | |
| Date / time pickers | | | |

## Large screens and orientation
<!-- Tablet, foldable, landscape: layout per screen class, or "phone layout only — decision by <who>". -->

## Open questions
-
