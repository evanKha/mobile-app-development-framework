# Code review checklist

## Severity
| Severity | Meaning | Examples |
|---|---|---|
| blocker | Must not merge. Breaks the app, loses data, exposes data or credentials, or violates a safety rule | Crash path, token in plain preferences, unapproved signing change, secret in code |
| major | Must fix before testing. Wrong behaviour against the spec, missing tests for an AC, ADR deviation, unapproved guarded change | AC not implemented, permission added without approval, race condition |
| minor | Should fix. Correct but fragile, unclear or inconsistent with conventions | Missing error state, duplicated logic, weak naming |
| nit | Optional polish | Wording, formatting the linter does not enforce |

## 1. Correctness and spec conformance
- Each acceptance criterion is implemented; nothing beyond the approved scope.
- Error paths, empty states, loading, cancellation, retries, timeouts.
- Offline and poor-network behaviour as specified; no unhandled promise rejections / uncaught exceptions.
- Lifecycle: backgrounding, resume, process death and restore, rotation, multi-window where relevant.
- Concurrency: shared state, main-thread UI updates, async ordering, listener cleanup (no leaks on unmount/deinit).
- Data: migrations safe for existing users; no data loss on update.

## 2. Architecture and conventions
- Matches accepted ADRs and module boundaries; dependencies point the allowed way.
- Follows the adapter's Conventions section and existing project patterns (state, navigation, API client, error handling).
- Native bridges/plugins used through the project's existing abstraction.

## 3. Guarded changes
Compare with `${CLAUDE_PLUGIN_ROOT}/skills/implementation/reference/change-guard.md`. Any guarded change without a recorded approval is a **major** (signing or secrets: **blocker**).

## 4. Security (MASVS v2 groups; triggers `mobile:security-reviewer`)
| Path in diff | Group | Look for |
|---|---|---|
| Token/credential handling, secure storage | STORAGE, AUTH | Keychain / Keystore-backed storage only; nothing in Preferences, `UserDefaults`, `SharedPreferences`, `AsyncStorage`, logs, URLs |
| Login, session, OAuth/OIDC | AUTH | PKCE, server-side validation, logout clears state, biometric fallback |
| Crypto | CRYPTO | Platform APIs, no custom crypto, no hard-coded keys |
| HTTP clients, ATS, `network_security_config`, pinning | NETWORK | HTTPS only, no cleartext exceptions, no disabled certificate checks |
| WebView, JS bridge, Capacitor/RN native modules | PLATFORM | JS enabled only when needed, no untrusted content with bridge access, origin checks |
| Deep links, Universal/App Links, URL schemes, intents, exported components | PLATFORM | Input validation, no privileged action from an unauthenticated link, `exported` justified |
| Logging, analytics, crash reporting | PRIVACY | No personal data or secrets logged; new data collection reflected in store declarations |
| New third-party SDK | CODE, PRIVACY | Approval, privacy manifest/data-safety impact |
| Obfuscation, root/jailbreak, debug flags | RESILIENCE, CODE | Debug-only code excluded from release builds |
Sources: https://mas.owasp.org/MASVS/ (control groups, verified 2026-12-09 in `docs/research/mobile-platform-research.md`).

## 5. Tests
- New logic has unit tests; UI has component/widget tests where the project uses them; bug fixes have a regression test.
- Tests assert behaviour, not implementation details; no sleeps or order dependence; no real network or production data.
- Existing tests not deleted, skipped or loosened without approval.
- Map each AC: test / manual check / not covered.

## 6. Accessibility
- Labels/roles/hints for interactive elements (`accessibilityLabel`, `contentDescription`, SwiftUI `.accessibilityLabel`, ARIA in Capacitor web UI).
- Focus and reading order; dynamic type / font scaling without clipping; contrast; touch target size per platform guidelines; no information by colour alone.
- Reference: WCAG 2.2 (https://www.w3.org/TR/WCAG22/, verified 2026-12-09 in the research notes).

## 7. Performance
- No heavy work on the main/UI thread or JS thread during startup and scrolling.
- Lists virtualised; images sized and cached; no unbounded memory growth or listeners.
- Network calls batched/cached as designed; no polling without need; background work justified.
- Bundle/binary size impact of new assets or code noted.

## 8. Maintainability and docs
- Readable names, small functions, no dead code or commented-out blocks, no TODO without a BACKLOG ID.
- Public APIs and non-obvious decisions documented; CHANGELOG `Unreleased` updated for user-visible changes.
