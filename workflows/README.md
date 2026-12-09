# Lifecycle workflows

A workflow defines **order and conditions**: entry criteria, steps, approval gates, required artifacts, exit criteria and failure handling. Skills do the work and agents are the specialists, but neither decides the sequence on its own.

Every workflow uses the gates in `shared/approval-gates.md` and the task states in `shared/task-lifecycle.md`.

| Workflow | Entry command | Status |
|---|---|---|
| [new-app.md](new-app.md) | `/mobile:project-init` (greenfield) | Implemented |
| [existing-app.md](existing-app.md) | `/mobile:project-init` (brownfield), `/mobile:audit` | Implemented |
| [new-feature.md](new-feature.md) | `/mobile:feature` | Workflow defined. The `feature` skill is planned for Phase 3 |
| idea-to-mvp, bug-fix, modernization, app-testing, app-release, app-maintenance | — | Planned (Phases 3–4) |
