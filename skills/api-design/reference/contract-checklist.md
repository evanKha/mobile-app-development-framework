# API contract checklist

Standards cited here were read on 2026-12-09. Values specific to a provider (token lifetimes, quotas, rate limits, prices) are never taken from this file; read them from the provider's current documentation and record the URL and date.

## Auth for native apps
Source: RFC 8252 "OAuth 2.0 for Native Apps" (BCP 212), https://www.rfc-editor.org/rfc/rfc8252 (verified 2026-12-09).
- Native apps must use an external user-agent (the browser is the recommended one) for authorization requests, and must not use embedded user-agents (WebViews) for them.
- Public native clients must implement PKCE (RFC 7636), and authorization servers must support it for them.
- No client secret in the app: a value shipped in an app binary is not secret.

Framework rules (not from the RFC):
- Access and refresh tokens are stored only in Keychain / Keystore-backed storage (see `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`).
- Specify: access-token lifetime, refresh behaviour (rotation or not), what the app does when refresh fails (sign-out UX, preserve unsent data), revocation on sign-out, concurrent refresh handling (one refresh in flight, queued requests).
- BaaS SDK flows: record which SDK manages tokens and where it stores them; verify that location against the storage rule.
- Sign in with third-party providers: check Apple App Review Guideline 4.8 for the login options requirement (https://developer.apple.com/app-store/review/guidelines/, from research doc). Whether it names a specific provider is Unverified.
- Account deletion endpoint if the app supports account creation (Apple 5.1.1(v); Google Play account deletion policy https://support.google.com/googleplay/android-developer/answer/13327111, verified 2026-12-09).

## Error model
- One format across endpoints. For HTTP APIs, RFC 9457 "Problem Details for HTTP APIs" (Proposed Standard, obsoletes RFC 7807, media type `application/problem+json`) is a standard option: https://www.rfc-editor.org/rfc/rfc9457 (verified 2026-12-09). Use it or document the project's own format.
- Stable machine-readable error codes; never make the client parse human text.
- Per error class, the client behaviour:
| Class | Example | Client behaviour |
|---|---|---|
| Validation | bad input | Show field errors, no retry |
| Auth | expired / invalid token | Refresh once, then sign-in |
| Permission | forbidden | Show message, no retry |
| Not found / gone | deleted resource | Remove locally, inform |
| Conflict | version mismatch | Resolve per DATABASE.md rule |
| Rate limited | too many requests | Back off, honour server retry hint if provided |
| Unsupported client version | app too old | Soft or forced update UX |
| Server / network | 5xx, timeout | Retry idempotent operations with backoff and jitter |

## Pagination and payloads
- Cursor-based for feeds and data that changes while paging; offset only for stable data.
- Maximum page size enforced by the server; client default stated.
- Stable sort order defined; filters documented.
- Field selection or separate summary/detail endpoints when list payloads are large; compression enabled.

## Versioning and backward compatibility
Released app versions remain installed. A contract change is safe only if every supported app version still works.
- Additive changes (new optional fields, new endpoints) are compatible if clients ignore unknown fields and handle unknown enum values with a fallback. Require both in the client.
- Breaking changes (removing or renaming fields, changing types or meaning, new required inputs): new version (path, header or operation name), old version kept for the deprecation window, ADR and migration plan.
- Deprecation window tied to "oldest supported app version", which is a product decision recorded in the contract.
- Minimum-supported-version mechanism: how the app learns the minimum (config endpoint, response header, error code), soft vs forced update UX, and what still works offline.
- Send app version, build number and platform with requests (header names chosen by the project) so the server can measure version distribution and gate behaviour.

## Reliability
- Timeouts per operation class (interactive reads, uploads, background sync).
- Retries only for idempotent operations, with exponential backoff and jitter, and a maximum.
- Idempotency for retried writes: a client-generated key per logical operation, stored with the queued write, sent with every attempt; the server returns the original result for a repeated key. An IETF draft defines an `Idempotency-Key` HTTP header (draft-ietf-httpapi-idempotency-key-header, version 09 dated 2026-11-21, an Internet-Draft and not an RFC): https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/ (verified 2026-12-09). Cite it as a draft if used.
- Rate limits: values from the server or provider documentation with date, or Unverified. Client behaviour on limit responses defined.

## Offline write queue
- Which operations can be queued; which require connectivity (payments, auth) and show that state.
- Queue persisted in the local store (see `/mobile:database-design`); ordering guarantees; dependency between queued items (create before update).
- Replay with the same idempotency keys; per-item failure handling (retry, drop with user notice, conflict resolution).

## Schema files
- If the project has OpenAPI, GraphQL SDL or proto files, they are the source of truth for shapes; `API-CONTRACTS.md` summarises and links to them. Use the specification version already in the project.
- Generated clients: record the generator and command; regeneration that changes tracked files is a normal code change in a task.
