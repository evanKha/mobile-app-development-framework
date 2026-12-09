# Data design checklist

Platform persistence options and secure-storage APIs come from `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/architecture.md` and `security.md`. This file covers decisions that apply to every platform.

## Storage classes
| Data class | Acceptable on device | Never |
|---|---|---|
| Secrets (tokens, refresh tokens, keys, passwords) | Keychain / Keystore-backed storage | `UserDefaults`, `SharedPreferences`, `AsyncStorage`, Capacitor Preferences, plain files, WebView `localStorage`, unencrypted databases (framework rule) |
| Sensitive personal data (health, financial, precise location history, messages) | Encrypted database or encrypted files, keys in Keychain / Keystore; or not stored | Logs, analytics, caches without expiry |
| Personal data | Database with OS file protection; decide whether encryption is needed | Shared or public storage |
| Settings, non-sensitive flags | Key-value store | — |
| Blobs (images, documents) | App-private files with OS protection; cache directory if re-downloadable | Public directories unless the user exported them |

Platform-specific notes verified in the research doc (2026-12-09):
- `@capacitor/preferences` uses UserDefaults / SharedPreferences and is "not meant to be used as a local database"; treat it as unencrypted. Source: https://capacitorjs.com/docs/apis/preferences
- There is no official Capacitor secure-storage plugin. Source: https://capacitorjs.com/docs/apis
- Android: Room is recommended over raw SQLite; current Room 3.0.3 (`androidx.room3`, KSP required). Source: https://developer.android.com/training/data-storage/room

## Keys and identifiers
- Client-generated IDs (UUID or similar) for anything created offline; server IDs mapped if the backend assigns its own.
- Timestamps stored in UTC with an explicit type; record which clock is authoritative for conflict rules.

## Local schema versioning
- One integer schema version; every change increments it.
- A migration for every step N → N+1; upgrades chain steps. Test from the oldest supported released version.
- Failure policy: keep the old store, report, and offer recovery; do not delete user data silently. Data that can be re-downloaded may be rebuilt, and the design says which.
- Record which app version introduced each schema version.

## Sync and conflicts
| Question | Record |
|---|---|
| Which entities sync? | List |
| Direction | Up, down, both |
| Trigger | App start, resume, connectivity change, push, periodic background work (subject to OS limits) |
| Change detection | Updated-at, version counter, server change feed / cursor |
| Conflict rule per entity | Server wins / client wins / last-writer-wins (clock source) / field merge / ask user |
| Deletes | Tombstones with retention period, or hard delete with server confirmation |
| Queue | Persisted outgoing writes, idempotency key per write (see `/mobile:api-design`), retry with backoff, poison-message handling |
| Multi-user device | Wipe local data on sign-out, or partition per user |

## Retention and deletion
- Retention period per entity, and why.
- Sign-out: which local data is wiped (tokens always).
- Account deletion: local wipe, server deletion, deletion at processors, backups, and disclosed retention exceptions.

Store requirements (verified 2026-12-09):
| Requirement | Source |
|---|---|
| Apple App Review Guideline 5.1.1(v): apps that support account creation must offer in-app account deletion | https://developer.apple.com/app-store/review/guidelines/ (from research doc) |
| Google Play: apps that let users create an account from within the app must offer an in-app path and a web resource to request deletion of the account and associated data; associated data must be deleted (including at service providers); retention for reasons such as security, fraud prevention or regulatory compliance must be disclosed; the Data safety form has data-deletion questions | https://support.google.com/googleplay/android-developer/answer/13327111 (WebFetch 2026-12-09) |

Re-verify both before a release; store policies change.

## Backend / BaaS model
- Tables or collections, ownership field, access rule per operation (read, create, update, delete) per role.
- Indexes justified by the queries the app runs (from `API-CONTRACTS.md`).
- Server-side validation of every write; no trust in client-side checks.
- How server records map to local entities and which fields are not sent to the device.
