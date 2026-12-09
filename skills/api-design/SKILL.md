---
name: api-design
description: Design or review the contract between the mobile app and its backend, BaaS or third-party APIs - resources and operations, authentication (OAuth 2.0 / OIDC with PKCE, token refresh, token storage on device), error model, pagination, versioning and backward compatibility with old app versions still installed, minimum supported app version, idempotency of retried writes, rate limits, offline write queues, and OpenAPI or schema files where the project uses them. Delegates to the backend specialist and writes docs/architecture/API-CONTRACTS.md. Use for "API design", "API contract", "endpoint", "OpenAPI", "GraphQL schema", "auth flow", "token refresh", "error codes", "pagination", "API versioning", "force update", "idempotency", "BaaS integration".
argument-hint: "[design | review | <FEAT-NNN> | auth | versioning]"
---

# /mobile:api-design

## Purpose
Make the boundary between the app and its data sources explicit and safe to evolve, given that released app versions stay installed and cannot be updated on demand. Produces `docs/architecture/API-CONTRACTS.md`, optional schema drafts, and ADRs for backend decisions. Designs only; it does not implement the client or the server.

## When to use
- Use: greenfield architecture (part of G3); a feature that adds or changes API calls (before gate GS); integrating a BaaS or third-party API; designing auth and session handling; planning a breaking API change; reviewing an existing API client after `/mobile:audit`.
- Do not use: for the local data model (use `/mobile:database-design`, often run together); for a security audit of existing code (use `/mobile:security`); to call production APIs.

## Inputs
- `$ARGUMENTS`: `design` (default, whole contract), `review` (existing integration), `FEAT-NNN` (one feature's operations), `auth` (identity and session only), `versioning` (compatibility policy and a planned change).
- PRD and feature specs, existing OpenAPI / GraphQL / proto files, BaaS configuration, backend repository or documentation if available. If the backend model is unknown, it is the first open question; do not assume a custom backend exists.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`.
2. `${CLAUDE_SKILL_DIR}/reference/contract-checklist.md` (auth, errors, pagination, versioning, idempotency, offline; with sources).
3. `docs/architecture/OVERVIEW.md`, existing `API-CONTRACTS.md`, `DATABASE.md`, `DATA-FLOW.md` if present, ADRs, `docs/audit/SECURITY.md` (auth and network items).
4. Platforms from `.mobile-framework/config` (`platforms=`) or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`. Then for each detected platform only: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/security.md` (secure token storage, network configuration) and `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/architecture.md` (networking layer conventions).
5. Brownfield: the API client code, interceptors, auth module, environment configuration (variable **names** only), generated clients.

## Workflow
1. **Establish the backend model** with evidence: custom backend, BaaS, third-party APIs, offline-only, or a mix. Record base URL variable names per environment (never values of keys). Unknowns go to open questions.
2. **Inventory operations.** Map every data need from the PRD / feature specs to an operation, or to an explicit "local only" decision. For each: method and path (or query/mutation/RPC), request and response schema, auth requirement, idempotency, caching, expected payload size, and which screens use it.
3. **Auth and session.** Identity provider and flow (OAuth 2.0 / OIDC authorization code with PKCE through the system browser for native apps, or the BaaS SDK's flow), token lifetimes (from the server or provider docs, or marked Unverified), refresh and rotation, revocation on sign-out, behaviour when refresh fails, multiple devices, account deletion endpoint. Tokens on device only in Keychain / Keystore-backed storage. No client secrets or service keys in the app. Draw the flow in Mermaid.
4. **Error model.** One error format for all endpoints (for HTTP APIs, consider Problem Details, see checklist), stable machine-readable codes, which errors are retryable, user-facing message ownership (server text or client mapping), and the client behaviour per class (retry, re-auth, show, force update).
5. **Lists and payloads.** Pagination style (cursor preferred for changing data; offset only for stable data), page size limits, sorting and filtering, partial responses or field selection where payloads are large, compression.
6. **Versioning and compatibility.** Policy for additive vs breaking changes; how old app versions keep working (tolerant readers, unknown enum values, optional new fields); deprecation window tied to the oldest app version still supported; minimum-supported-version check and forced or soft update UX. Every breaking change gets an ADR and a migration plan.
7. **Reliability.** Timeouts per operation class, retry policy with backoff and jitter for idempotent operations only, idempotency keys for retried writes, rate limits (documented values from the server or provider, or Unverified) and client behaviour on limit responses.
8. **Offline queue** (if the app writes offline): which operations queue, ordering, persistence (coordinate with `DATABASE.md`), replay with idempotency keys, conflicts surfaced to the user.
9. **Schema files.** If the project uses OpenAPI, GraphQL SDL or proto files, draft changes in `specs/technical/` and keep `API-CONTRACTS.md` as the readable summary pointing to them. Use the specification version the project already uses.
10. **Write** `docs/architecture/API-CONTRACTS.md` from `${CLAUDE_PLUGIN_ROOT}/templates/architecture/API-CONTRACTS.md`; ADRs for backend or BaaS choice, auth approach and breaking changes (template `${CLAUDE_PLUGIN_ROOT}/templates/architecture/ADR.md`).
11. **Approval.** As part of G3 for architecture, or GS for a feature's spec. Ask per `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`.

## Agent delegation
- `mobile:backend-specialist`: owner of the contract draft, auth flow, error model, versioning policy, BaaS evaluation (pricing and limits only from vendor pages with date).
- `mobile:mobile-architect`: fit with the overall architecture, client networking layer, ADR ownership.
- `mobile:security-reviewer`: optional read-only review of the auth and token-handling design.

## Artifacts
- `docs/architecture/API-CONTRACTS.md`; schema drafts in `specs/technical/`; ADRs in `docs/decisions/`; for `FEAT-NNN`, the API section of the feature's technical design.

## Validation
- Backend model stated with evidence, or listed as a blocking question.
- Every in-scope data need maps to an operation or an explicit local-only decision.
- Auth, error model, pagination, versioning, idempotency and timeouts are each specified or marked N/A with a reason.
- No quota, rate limit, token lifetime or price is stated without a source and date; otherwise Unverified.
- No secret, key or token value appears in any file.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Never call production APIs with write effects, change BaaS security rules or server configuration, or create API keys. Read-only requests only to non-production endpoints the user names. Adding an SDK or HTTP library is a dependency change and needs approval.

## Documentation updates
- `docs/architecture/API-CONTRACTS.md`, ADRs, `docs/architecture/OVERVIEW.md` (integration summary), `TECHNICAL-STACK.md` (Networking and Auth rows).
- Decision log in `tracking/PROJECT-STATUS.md`; tasks for app and backend in `tracking/BACKLOG.md`; `tracking/CURRENT-FOCUS.md`.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`, listing operations designed, auth flow, versioning policy, open questions, Unverified items and gate status.
