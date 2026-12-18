# Specifications

- `capabilities/<domain>/spec.md`: **living specs**, how the app behaves today, one file per capability, requirements `REQ-<DOMAIN>-NNN` with scenarios. Updated only by archiving an approved change.
- `features/FEAT-NNN-<slug>/`: `requirements.md`, `technical-design.md`, `acceptance-criteria.md`, `tasks.md`
- `bugs/BUG-NNN-<slug>.md`: report, reproduction, root cause, fix, regression test
- `technical/`: cross-cutting technical specifications

A feature or bug spec records its delta to the living specs in "Capability changes" (ADDED / MODIFIED / REMOVED). When it is DONE, the delta is merged with the framework's `spec-archive.sh` and the change is marked Archived. A spec must be approved (gate GS) before implementation starts. Feature IDs are permanent and link PRD → spec → tasks → tests → release.

| ID | Title | Status | Spec |
|---|---|---|---|
