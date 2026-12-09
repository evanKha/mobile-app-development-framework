# Data model and persistence — <app name>

_Status: Draft | Approved (YYYY-MM-DD) · Updated: YYYY-MM-DD · Owner: mobile-architect · Related: API-CONTRACTS.md, ADR-NNNN_

## 1. Summary
<!-- Two or three sentences: where data lives (device, backend, both), the local storage technology, and whether the app works offline. -->

## 2. Storage technologies
| Use | Technology | Version (exact) | Source | Decision (ADR) |
|---|---|---|---|---|
| Structured local data | | | lockfile / build file | |
| Key-value settings | | | | |
| Secrets and tokens | Keychain / Keystore-backed: | | | |
| Files / blobs | | | | |
| Backend / BaaS | | | | |

## 3. Entities
| Entity | Purpose | Owner | Source of truth | Sensitivity | Stored on device? | Synced? | Retention |
|---|---|---|---|---|---|---|---|

### 3.1 Entity details
<!-- One block per entity. -->
#### <Entity>
| Field | Type | Required | Constraints / notes |
|---|---|---|---|
- **Keys:** primary, foreign
- **Indexes:** <index> — justified by <query>

## 4. Relationships
```mermaid
erDiagram
  USER ||--o{ ITEM : owns
```

## 5. Local schema versions and migrations
| Schema version | App version | Change | Migration | Destructive? | Test |
|---|---|---|---|---|---|
| 1 | | Initial | — | no | |

- **Failure policy:**
- **Oldest supported upgrade path:**

## 6. Offline and sync
<!-- "N/A — online only" if the app does not work offline. -->
| Entity | Direction | Trigger | Change detection | Conflict rule | Delete handling |
|---|---|---|---|---|---|

- **Write queue:** persistence, idempotency, retry/backoff, failure handling
- **Multi-device / multi-user behaviour:**

## 7. Protection at rest
| Data class | Protection | Key storage | Excluded from backup? | ADR |
|---|---|---|---|---|

## 8. Retention and deletion
| Entity | Retention | On sign-out | On account deletion | Exceptions (disclosed where) |
|---|---|---|---|---|

- **Account deletion flow:** in-app path, web resource (Google Play), server deletion, processors
- **Store requirement sources and verification date:**

## 9. Backend data model and access rules
| Collection / table | Maps to local entity | Read | Create | Update | Delete | Indexes |
|---|---|---|---|---|---|---|

## 10. Open questions and risks
| ID | Question / risk | Owner | Due |
|---|---|---|---|
