# API contracts — <app name>

_Status: Draft | Approved (YYYY-MM-DD) · Updated: YYYY-MM-DD · Drafted by: backend-specialist · Related: DATABASE.md, ADR-NNNN_

## 1. Backend model
<!-- custom backend | BaaS (<name>) | third-party APIs | offline-only | mix. Give evidence (file:line, config names) or mark as an open question. -->
| Data source | Type | Environments (base URL variable names, no secrets) | Evidence | ADR |
|---|---|---|---|---|

## 2. Schema files
| File | Format and version | Source of truth for | Generated client (generator, command) |
|---|---|---|---|

## 3. Authentication and session
- **Identity provider and flow:** <e.g. OIDC authorization code with PKCE via system browser; BaaS SDK flow>
- **Access token lifetime / refresh / rotation:** <value — source URL, date | Unverified>
- **On refresh failure:**
- **Sign-out and revocation:**
- **Token storage on device:** Keychain / Keystore-backed: <API or library>
- **Account deletion endpoint:**

```mermaid
sequenceDiagram
  participant App
  participant Browser
  participant IdP
  participant API
  App->>Browser: authorization request (PKCE)
  Browser->>IdP: sign in
  IdP-->>App: redirect with code
  App->>IdP: code + verifier
  IdP-->>App: tokens
  App->>API: request with access token
```

## 4. Operations
| ID | Operation (method + path / query / RPC) | Purpose | Used by (screen / feature) | Auth | Idempotent? | Paginated? | Cache | Offline behaviour |
|---|---|---|---|---|---|---|---|---|
| API-001 | | | | | | | | |

### 4.1 Operation details
<!-- One block per operation, or a link to the schema file section. -->
#### API-001 <name>
- **Request:** schema / example (no real data)
- **Response:** schema / example
- **Errors:** codes from §5
- **Notes:** payload size, timeouts

## 5. Error model
- **Format:** <RFC 9457 Problem Details | project format>
| Code | HTTP status (if HTTP) | Meaning | Retryable? | Client behaviour |
|---|---|---|---|---|

## 6. Pagination, filtering, payloads
- **Style:** cursor | offset — why
- **Page size:** default / maximum
- **Sorting and filters:**
- **Compression / field selection:**

## 7. Versioning and compatibility
- **API versioning scheme:**
- **Compatible change rules:** clients ignore unknown fields; unknown enum values map to <fallback>
- **Oldest supported app version:** <version> (product decision YYYY-MM-DD)
- **Deprecation window:**
- **Minimum-version mechanism and update UX:** soft / forced, how the app learns it
- **Client identification sent with requests:** app version, build, platform (header names)

| Change | Breaking? | Affected app versions | Plan | ADR |
|---|---|---|---|---|

## 8. Reliability
| Operation class | Timeout | Retry policy | Idempotency key | Notes |
|---|---|---|---|---|

- **Rate limits:** <values — source, date | Unverified>; client behaviour

## 9. Offline write queue
<!-- "N/A — online only" if not applicable. -->
| Operation | Queued? | Ordering / dependencies | Replay | Failure handling |
|---|---|---|---|---|

## 10. Open questions and risks
| ID | Question / risk | Owner | Due |
|---|---|---|---|
