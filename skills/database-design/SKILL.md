---
name: database-design
description: Design or review the app's data model - local persistence on the device and the backend or BaaS data model - covering entities, relationships, indexes, local schema versioning and migrations, offline sync and conflict resolution, encryption at rest, data retention and deletion (including account deletion required by the App Store and Google Play). Chooses storage options per platform from the adapter and records decisions as ADRs. Writes docs/architecture/DATABASE.md. Use for "database design", "data model", "schema", "local storage", "SQLite", "Room", "SwiftData", "Core Data", "offline sync", "conflict resolution", "migration of local data", "encryption at rest", "data retention", "account deletion".
argument-hint: "[design | review | migration <change> | <FEAT-NNN>]"
---

# /mobile:database-design

## Purpose
Make the app's data explicit: what is stored, where (device, backend, both), how it changes over app versions, how it syncs, how it is protected and how it is deleted. Produces `docs/architecture/DATABASE.md` and ADRs for the decisions. Designs only; implementation goes through tasks.

## When to use
- Use: greenfield architecture (after G1, part of G3); a feature that adds or changes persisted data; planning a local schema migration; adding offline support; preparing account deletion; reviewing an existing data layer after `/mobile:audit`.
- Do not use: for API endpoint design (use `/mobile:api-design`; the two are often run together); to run migrations against a live database (out of scope; needs a task and gate GM).

## Inputs
- `$ARGUMENTS`: `design` (default, whole app), `review` (existing data layer), `migration <description>` (one schema change), or `FEAT-NNN` (data needs of one feature).
- PRD and feature specs (data the product needs), data classification if any, offline requirements, backend model (custom, BaaS, none) from `docs/architecture/API-CONTRACTS.md` or the user.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `${CLAUDE_SKILL_DIR}/reference/data-design-checklist.md`.
3. `docs/architecture/OVERVIEW.md`, existing `DATABASE.md`, `API-CONTRACTS.md`, `DATA-FLOW.md` if present, ADRs in `docs/decisions/`, `docs/audit/SECURITY.md` (storage items).
4. Platforms from `.mobile-framework/config` (`platforms=`) or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`. Then for each detected platform only: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/architecture.md` (persistence options) and `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/security.md` (secure storage).
5. Brownfield: the existing persistence code, schema files, migration folders, and BaaS rules files (read-only).

## Workflow
1. **Establish what exists** (brownfield or `review`): storage technologies in use with exact versions from lockfiles, schema version, migration history, what is stored where, with `file:line` evidence. Do not describe behaviour from file names.
2. **Inventory data.** For each entity: fields, owner (user, shared, system), source of truth (device, server, both), sensitivity (public, personal, sensitive, secret), size and growth, retention need.
3. **Model.** Entities, relationships, keys (prefer client-generated IDs such as UUIDs for data created offline), indexes justified by named queries, constraints. Draw a Mermaid ER diagram.
4. **Choose local storage** per data class, from the options the adapter lists: key-value for small non-sensitive settings, a database for structured data, files for blobs, Keychain / Keystore-backed storage for secrets and tokens only. Record why, and record options rejected. Version and maintenance status of any library is checked at decision time with a source URL; otherwise mark it Unverified.
5. **Versioning and migrations of the local schema.** Schema version number, migration per version step, how an app upgraded from any supported older version reaches the current schema, behaviour on failure (never silently drop user data), and a test that upgrades from the previous released version (hand to `/mobile:test`). Destructive migrations need explicit user approval; migrations that restructure an existing app's data go through gate GM.
6. **Offline and sync** (if needed): what works offline, write queue and its persistence, sync trigger, change detection (timestamps, version numbers, change feeds), conflict resolution per entity (server wins, client wins, last-writer-wins with a stated clock source, field-level merge, or user prompt) and how deletes propagate (tombstones). State what happens when two devices of the same user edit the same record.
7. **Protection at rest.** For each data class: OS file protection only, database-level encryption, field-level encryption, or not stored on device. Keys live in Keychain / Keystore. Backups: which files are excluded from device backup. Record the decision as an ADR when it is a trade-off.
8. **Retention and deletion.** Retention per entity; sign-out behaviour (what local data is wiped); account deletion end-to-end: local data, server data, third-party processors, retention exceptions disclosed to users. Store requirements are in the checklist with sources.
9. **Backend data model** (custom backend or BaaS): collections or tables, access rules per entity (who can read/write), indexes, and how the backend model maps to local entities. Delegate to `mobile:backend-specialist`. Never change live BaaS rules or databases.
10. **Write** `docs/architecture/DATABASE.md` from `${CLAUDE_PLUGIN_ROOT}/templates/architecture/DATABASE.md`, and ADRs from `${CLAUDE_PLUGIN_ROOT}/templates/architecture/ADR.md`.
11. **Approval.** As part of G3 (architecture), or GM for a migration of an existing app, ask per `${CLAUDE_PLUGIN_ROOT}/shared/approval-gates.md`. Without approval the outcome is `NEEDS APPROVAL (G3)` or `(GM)`.

## Agent delegation
- `mobile:mobile-architect`: owner of `DATABASE.md`, storage choices, sync architecture and ADRs.
- `mobile:backend-specialist`: backend / BaaS data model, access rules, server-side deletion.
- `mobile:ios-specialist` / `mobile:android-specialist`: platform persistence specifics, file protection and backup exclusion.
- `mobile:security-reviewer`: optional read-only review of the protection-at-rest decisions.

## Artifacts
- `docs/architecture/DATABASE.md`; ADRs in `docs/decisions/`; for `migration`, a migration section in DATABASE.md plus tasks; for `FEAT-NNN`, the data section of the feature's technical design.

## Validation
- Every entity has owner, source of truth, sensitivity, storage location and retention.
- Every sensitive or secret item has a protection decision; no token or credential is stored outside Keychain / Keystore-backed storage.
- Every schema version has a migration path from each supported older version and a test requirement.
- Sync conflict and delete rules exist for every synced entity.
- Account deletion is covered if the app supports account creation.
- Library versions and store facts carry source and date, or are marked Unverified.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Never connect to production databases or BaaS projects with write access, change security rules, drop or truncate data, or run migrations. Never copy real user data into docs or tests. Adding a database library is a dependency change and needs approval.

## Documentation updates
- `docs/architecture/DATABASE.md`, ADRs, `docs/architecture/OVERVIEW.md` (storage summary), `TECHNICAL-STACK.md` (Local storage row).
- Decision log in `tracking/PROJECT-STATUS.md` for approvals; tasks in `tracking/BACKLOG.md`; `tracking/CURRENT-FOCUS.md`.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`, listing entities designed, decisions and ADRs, open questions, and the gate status.
