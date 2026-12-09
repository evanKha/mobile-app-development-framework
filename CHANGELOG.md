# Changelog

All notable changes to this framework are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the framework uses [Semantic Versioning](https://semver.org/). The framework version is independent of any application's version.

## [Unreleased]
### Added
- Shared protocols in `shared/`: safety rules, approval gates, evidence and verification, task lifecycle, project layout, documentation duties, completion report.
- 12 agents in `agents/`.
- Skills `project-init`, `audit`, `status`, `handoff`, `update`, with greenfield and brownfield references and an audit checklist.
- Templates: project scaffold, greenfield and brownfield overlays, and document templates for product, specification, architecture, design, audit and sessions.
- Scripts: `init.sh` (dry run by default, create-only), `detect-platform.sh`, `status.sh`, `update.sh` (backups and rollback), `validate.sh`.
- Hooks: a PreToolUse guard that asks before pushes, store uploads, signing-material writes and dependency changes, and a SessionStart continuity summary.
- Workflows `new-app`, `existing-app`, `new-feature`.
- Test suite (`tests/run.sh`) and six synthetic fixtures.

## [0.1.0] - 2026-12-09
### Added
- Plugin manifest (`name: mobile`) and marketplace manifest. Both pass `claude plugin validate --strict`.
- Research notes on Claude Code capabilities, plugin architecture, mobile platforms and technical decisions.
- Framework architecture document and ADR-0001 to ADR-0007.
