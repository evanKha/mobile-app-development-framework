# Data flow — <app name>

_Updated: YYYY-MM-DD · Status: Draft | Approved (G3, YYYY-MM-DD) · Source: <greenfield design | brownfield observation of commit <sha>>_

<!-- Brownfield: describe what IS, with file references. Do not describe what should be. -->

## Data inventory
| Data | Classification (public / personal / sensitive / secret) | Source of truth | Local copy (storage, encrypted?) | Retention | MASVS group |
|---|---|---|---|---|---|

## Main read path
```mermaid
sequenceDiagram
  participant UI as Screen
  participant S as State / store
  participant R as Repository
  participant C as Local cache
  participant A as API
  UI->>S: load
  S->>R: get data
  R->>C: read cached
  R->>A: fetch fresh
  A-->>R: response
  R->>C: update cache
  R-->>S: data / error
  S-->>UI: render state
```

## Main write path
<!-- Optimistic update? Queue when offline? Idempotency key? Error rollback? -->

## Authentication flow
<!-- Sign-in, token storage (Keychain / Keystore-backed; never plain preferences), refresh, expiry, sign-out, account deletion. Secret names only. -->

## Offline and sync
| Feature | Offline behaviour | Queue / sync mechanism | Conflict policy | User feedback |
|---|---|---|---|---|

## Push notifications and deep links
<!-- Payload → routing → screen; signed-out handling; data fetched on open. -->

## Error handling
| Error class | Detected where | Retry policy | UI state (link to UI spec) | Logged? (no personal data) |
|---|---|---|---|---|
| Network unavailable | | | Offline | |
| Timeout | | | Error | |
| 401 / session expired | | | Session expired | |
| Validation (4xx) | | | Error (inline) | |
| Server (5xx) | | | Error | |

## Data leaving the device
| Destination | Data sent | Purpose | Consent required? | Declared in store privacy details? |
|---|---|---|---|---|

## Related ADRs
-
