# Lifecycle workflows

A workflow defines **order and conditions**: entry criteria, steps, approval gates, required artifacts, exit criteria and failure handling. Skills do the work and agents are the specialists, but neither decides the sequence on its own.

Every workflow uses the gates in `shared/approval-gates.md` and the task states in `shared/task-lifecycle.md`.

| Workflow | Entry command | Status |
|---|---|---|
| [new-app.md](new-app.md) | `/mobile:project-init` (greenfield) | Implemented |
| [existing-app.md](existing-app.md) | `/mobile:project-init` (brownfield), `/mobile:audit` | Implemented |
| [new-feature.md](new-feature.md) | `/mobile:feature` | Implemented by the `feature` skill |
| [idea-to-mvp.md](idea-to-mvp.md) | `/mobile:idea` → … → `/mobile:deploy` | Implemented |
| [bug-fix.md](bug-fix.md) | `/mobile:bugfix` (hotfix: `/mobile:release hotfix`) | Implemented |
| [modernization.md](modernization.md) | `/mobile:audit`, `/mobile:migrate` | Implemented |
| [app-testing.md](app-testing.md) | `/mobile:test` | Implemented |
| [app-release.md](app-release.md) | `/mobile:release`, `/mobile:deploy` | Implemented |
| [app-maintenance.md](app-maintenance.md) | `/mobile:maintain`, `/mobile:monitor` | Implemented |
