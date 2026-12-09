# Architecture checklist

Reference for `/mobile:architect design` and `review`. Every area ends as a decision (with ADR if significant), "N/A — <reason>", or an open question with an owner. Stack-specific options come from `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/architecture.md` for the chosen platform only.

| Area | Decide | Document in |
|---|---|---|
| Modules and boundaries | Feature vs layer folders; module list with responsibility and allowed dependencies; shared vs platform-specific code | OVERVIEW "Layers and modules" |
| Data flow | Main read path, main write path, auth flow, sync flow, push/deep-link flow | DATA-FLOW |
| State management | Where server state, UI state and persistent state live; the library or pattern and why | OVERVIEW, ADR |
| Navigation | Library or framework mechanism; route model; deep-link and push routing; back handling (per `docs/design/NAVIGATION.md`) | OVERVIEW, ADR if a library is chosen |
| Persistence and offline | What is stored locally, where, encrypted or not, retention; offline-first vs online-only per feature (from PRD); sync and conflict policy; schema migrations | OVERVIEW table, DATA-FLOW, ADR |
| API integration | Backend type (custom, BaaS, none — decided with `mobile:backend-specialist`); client design; timeouts, retries, idempotency; error model mapped to UI states; API versioning | OVERVIEW, `docs/architecture/API-CONTRACTS.md` if needed |
| Authentication | Method (passwords, passkeys, OAuth / OIDC, social sign-in); token storage in Keychain / Keystore-backed storage; refresh and expiry; sign-out and account deletion paths | OVERVIEW, ADR |
| Native integrations | Each capability from the PRD: plugin / module / custom native code; permissions and when they are requested | OVERVIEW "Native integrations", adapter `native-integration.md` (Tier 1) |
| Security | Data classification; MASVS groups in scope (STORAGE, CRYPTO, AUTH, NETWORK, PLATFORM, CODE, RESILIENCE, PRIVACY; https://mas.owasp.org/MASVS/, verified 2026-12-09); secrets never in the app bundle; TLS; WebView hardening for Capacitor | OVERVIEW, adapter `security.md` |
| Observability | Crash reporting, logging (no personal data or secrets in logs), performance monitoring, analytics with consent | OVERVIEW "Error handling, logging, monitoring" |
| Performance | Design choices for the NFR targets the user set (startup work, list rendering, image handling, bundle size); measurement plan, not predicted numbers | OVERVIEW, adapter `performance.md` (Tier 1) |
| Configuration and environments | Dev / staging / production separation; build variants or schemes; where config values live (names only) | OVERVIEW "Build, configuration and environments" |
| Testing architecture | Seams for unit tests (dependency injection, adapters around native APIs); test levels per layer | OVERVIEW, link to `docs/quality/TEST-STRATEGY.md` if it exists |
| Accessibility and localisation | Framework support for screen readers, font scaling, RTL; string management | OVERVIEW |

## Brownfield rules
- Describe what exists from code, with file references; do not restate the baseline differently from `docs/audit/BASELINE.md` without evidence.
- New decisions must fit the existing patterns, or the ADR states why they differ and how they coexist.
- Route to `/mobile:migrate` (gate GM) when the change: replaces the framework, the state or navigation library, or the storage engine; moves or renames modules across the codebase; changes a persisted data format; or touches more than one feature area's structure. Small additive decisions (a new module following existing patterns) stay in this skill.

## Review mode
Compare each OVERVIEW and TECHNICAL-STACK statement with the code and lockfiles. Report drift as a table: statement, document, actual (file:line), suggested action. Change nothing.
