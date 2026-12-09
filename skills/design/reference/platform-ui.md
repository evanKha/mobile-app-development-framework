# Platform UI conventions

Reference for `/mobile:design`. Decide per pattern whether the app uses one shared look or adapts to each platform, and record the decision in `docs/design/NAVIGATION.md`. Facts with a source were read on 2026-12-09; anything else here is design guidance, not a platform rule.

Primary guidelines (open the relevant page when a decision depends on detail):
- Apple Human Interface Guidelines: https://developer.apple.com/design/human-interface-guidelines/
- Material Design 3: https://m3.material.io/
- Android accessibility and back navigation: https://developer.android.com/guide/topics/ui/accessibility/apps, https://developer.android.com/guide/navigation/custom-back/predictive-back-gesture

## Pattern comparison

| Pattern | iOS (HIG) | Android (Material) | Web content in Capacitor |
|---|---|---|---|
| Top-level navigation | Tab bar at the bottom | Navigation bar at the bottom, or navigation rail / drawer on larger screens | Implemented in HTML/CSS; choose per the decision below |
| Back | Back button top-left in the navigation bar, plus edge swipe-back | System back (gesture or button), including predictive back | No system back by default on iOS; Android system back must be handled (see below) |
| Secondary actions | Toolbar items, context menus, action sheets | Top app bar actions, menus, bottom sheets | Same as the chosen visual language |
| Modal content | Sheets | Dialogs, bottom sheets, full-screen dialogs | Avoid stacking modals over WebView navigation history without handling back |
| Typography | System font, Dynamic Type text styles | Type scale in sp, follows the user's font size | Relative units (`rem`, `em`); respect the OS text size if the stack supports it |
| Controls | Default 44x44 pt, minimum 28x28 pt (HIG accessibility) | At least 48dp x 48dp touch target | Design to the stricter platform value |

## Decision guidance (cross-platform stacks)
- **Platform-adaptive** where users rely on muscle memory: back behaviour, date and time pickers, share sheets, permission prompts (always system), keyboards, text selection.
- **Shared** where the brand dominates and conventions are loose: content cards, colour, illustration, empty states.
- Record each choice: pattern, decision (shared / adaptive), reason, affected screens.

## Safe areas and edge-to-edge
- iOS: content must stay clear of the notch / Dynamic Island, home indicator and rounded corners. Native UI uses the safe area layout guides.
- Android: Capacitor 9 lists edge-to-edge on Android among its breaking changes (https://capacitorjs.com/docs/updating/9-0, framework research notes 2026-12-09). Specs must say which screens draw behind the system bars and how content is inset.
- Web content (Capacitor, or any WebView): with `<meta name="viewport" content="width=device-width, viewport-fit=cover">` the page fills the display, and MDN recommends using the safe-area inset variables so content is not hidden (https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/meta/name/viewport, verified 2026-12-09). The variables are `env(safe-area-inset-top | -right | -bottom | -left)` (https://developer.mozilla.org/en-US/docs/Web/CSS/env, verified 2026-12-09). Specs state which edges each fixed header, tab bar and floating button pads.

## Back navigation
- Android predictive back is enabled by default for apps that support it; apps opt out with `android:enableOnBackInvokedCallback="false"` (https://developer.android.com/guide/navigation/custom-back/predictive-back-gesture, verified 2026-12-09). Design specs state, per screen, what back does: pop, close modal, confirm discard of unsaved input, or leave the app at the root.
- Capacitor: the `@capacitor/app` `backButton` listener is Android only; registering it disables the default back behaviour, and `App.exitApp()` is meant for use with that handler when navigation is complete (https://capacitorjs.com/docs/apis/app, verified 2026-12-09). The spec must define back behaviour for every screen and overlay so the developer can implement the handler.
- iOS: no system back button; every pushed screen needs a visible back affordance, and swipe-back must not conflict with horizontal gestures in the content.

## Keyboard
- Specs state for each form: keyboard type, return-key action, which field scrolls into view, what stays visible above the keyboard (submit button, error text).
- Capacitor: `@capacitor/keyboard` exposes `keyboardWillShow`, `keyboardDidShow`, `keyboardWillHide`, `keyboardDidHide`; the iOS `resize` mode is one of `native` (default, resizes the WebView and affects `vh`), `body`, `ionic`, `none` (https://capacitorjs.com/docs/apis/keyboard, verified 2026-12-09). Layouts that use `vh` units must be checked with the keyboard open.
- Native iOS / Android / React Native / Flutter: the architect and adapter decide the mechanism; the design spec only defines the expected visible result.

## Other platform differences to specify
- Pull-to-refresh, swipe actions on list rows (provide a non-gesture alternative).
- Haptics: which events, and none for routine taps.
- Dark mode: both themes specified; check contrast in both.
- Large screens: tablets, foldables, landscape. State the layout or "phone layout only, letterboxed — decision by <who>".

## Unverified
- Exact Material 3 component dimensions and HIG layout margins: open the guideline page before stating them.
