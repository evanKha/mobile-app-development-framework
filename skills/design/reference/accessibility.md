# Accessibility reference for design

Reference for `/mobile:design`. Numbers below were read in official sources on 2026-12-09. Re-open the source if a decision depends on an exact value. Do not add numbers from memory.

## Sourced targets

| Topic | Value | Source | Verified |
|---|---|---|---|
| Standard | WCAG 2.2 is the current W3C Recommendation | https://www.w3.org/TR/WCAG22/ | 2026-12-09 |
| Text contrast (SC 1.4.3, AA) | At least 4.5:1; large-scale text at least 3:1 | https://www.w3.org/TR/WCAG22/ | 2026-12-09 |
| Non-text contrast (SC 1.4.11, AA) | UI components and graphical objects at least 3:1 against adjacent colours | https://www.w3.org/TR/WCAG22/ | 2026-12-09 |
| Resize text (SC 1.4.4, AA) | Text resizable up to 200 percent without loss of content or functionality | https://www.w3.org/TR/WCAG22/ | 2026-12-09 |
| Target size minimum (SC 2.5.8, AA) | At least 24 by 24 CSS pixels, with listed exceptions | https://www.w3.org/TR/WCAG22/ | 2026-12-09 |
| Focus not obscured (SC 2.4.11, AA) | A focused component is not entirely hidden by author-created content | https://www.w3.org/TR/WCAG22/ | 2026-12-09 |
| Dragging movements (SC 2.5.7, AA) | Dragging functions need a single-pointer alternative (read the SC for exceptions) | https://www.w3.org/TR/WCAG22/ | 2026-12-09 |
| Accessible authentication (SC 3.3.8, AA) | No cognitive function test in sign-in without an alternative (read the SC for exceptions) | https://www.w3.org/TR/WCAG22/ | 2026-12-09 |
| iOS / iPadOS control size | Default 44x44 pt; minimum 28x28 pt | https://developer.apple.com/design/human-interface-guidelines/accessibility | 2026-12-09 |
| iOS contrast (Accessibility Inspector guidance) | Up to 17 pt: 4.5:1; 18 pt or bold: 3:1. Check both light and dark appearances; offer higher contrast when Increase Contrast is on | https://developer.apple.com/design/human-interface-guidelines/accessibility | 2026-12-09 |
| Android touch target | At least 48dp x 48dp per interactive element | https://developer.android.com/guide/topics/ui/accessibility/apps | 2026-12-09 |
| Android text contrast | Text smaller than 18sp (or bold smaller than 14sp): at least 4.5:1; other text at least 3:1 | https://developer.android.com/guide/topics/ui/accessibility/apps | 2026-12-09 |
| iOS testing | Accessibility Inspector audits; `XCUIApplication.performAccessibilityAudit()` in UI tests | https://developer.apple.com/videos/play/wwdc2023/10035/ | framework research notes, 2026-12-09 |
| Android testing | TalkBack, Switch Access, Voice Access (manual); Accessibility Scanner, Compose UI Check, Play pre-launch report; Compose testing APIs | https://developer.android.com/guide/topics/ui/accessibility/testing | framework research notes, 2026-12-09 |

The Apple HIG page renders with JavaScript; the values above were read from its data endpoint (`https://developer.apple.com/tutorials/data/design/human-interface-guidelines/accessibility.json`). Pick the stricter applicable target when platforms differ (e.g. design to 44 pt / 48dp, not the WCAG 24 px minimum).

## Per-screen checklist
For each screen spec, fill the Accessibility section of the UI-SPEC template:

1. **Names and roles.** Every interactive element has an accessible name that states purpose, not appearance ("Share", not "Share button" or "arrow icon"). Decorative images are hidden from assistive technology. Roles (button, switch, heading, link, image) are stated.
2. **Reading and focus order.** Numbered order for VoiceOver and TalkBack. Headings marked. Modals trap focus and return it on close. Focus is not hidden by sticky headers, keyboards or banners.
3. **Text scaling.** Behaviour at the largest Dynamic Type size (iOS) and largest font scale (Android, text in sp): which text wraps, which layout stacks vertically, what truncates (avoid truncating essential content). In a WebView, text sizes in relative units and no fixed-height text containers.
4. **Touch targets.** Size of every control against the table, including icon buttons and list-row actions; spacing between adjacent targets.
5. **Contrast.** Each text and icon colour pair with its computed ratio, in light and dark themes.
6. **Colour independence.** Errors, status and selection are not shown by colour alone (icon, text or shape too).
7. **Motion.** Animations respect Reduce Motion (iOS) and the system animation setting (Android) / `prefers-reduced-motion` (web content); no essential information only in motion.
8. **Input.** Labels visible (not placeholder-only); error messages announced and linked to the field; correct keyboard type and autofill hints; no time limits without extension.
9. **Gestures.** Every swipe, drag or multi-finger gesture has a single-tap alternative.
10. **Authentication.** Password managers and paste allowed; no puzzles without an alternative.
11. **States announced.** Loading, errors and result changes are announced to screen readers (live regions / accessibility announcements).

## Verification wording
- "Specified" = written into the spec. "Verified" = inspected on a rendered UI in this session with a named tool (Accessibility Inspector, Accessibility Scanner, TalkBack, VoiceOver, browser devtools). Use the second only with evidence.
