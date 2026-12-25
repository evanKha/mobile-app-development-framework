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
- Platform adapters in `platforms/`: Capacitor, React Native and native iOS (Tier 1), Flutter and native Android (Tier 2), with versions and policies sourced and dated.
- Skills `idea`, `research`, `prd`, `design`, `architect`, `feature`, `bugfix`, `implementation`, `code-review`, `migrate`, `test`, `security`, `performance-audit`, `database-design`, `api-design`, with reference checklists.
- Templates for navigation, UI specs, data flow, database, API contracts, migration plans, code reviews, test strategy and reports, and performance reports.
- `scripts/validate.sh` checks platform adapter structure.
- Skills `release`, `deploy`, `app-store-preparation`, `ios-deployment`, `android-deployment`, `monitor`, `maintain` (all 27 skills now exist). `deploy` asks for one approval per action and build and records each approval before acting.
- Release templates (release plan, rollback plan with agreed halt and hotfix thresholds, release history, store listing, privacy declarations, iOS and Android checklists) and operations templates (monitoring report, incident, maintenance report). New ID kind `INC-NNN`.
- Workflows `idea-to-mvp`, `bug-fix`, `modernization`, `app-testing`, `app-release`, `app-maintenance`.
- `scripts/validate-docs.sh` (command references, cited paths, placeholders, markdown hygiene, workflow index, ADR numbering, dated `Verified:` lines, status counts), run by `validate.sh`, and `tests/scripts/test-validate-docs.sh` with injected-defect negative tests for both validators.
- Getting-started and commands guides (`docs/guides/`), greenfield and brownfield examples (`examples/`), and a validation report (`docs/validation/`).
- Use-case coverage review (`docs/validation/USE-CASE-COVERAGE.md`): 100 assumed scenarios checked against the framework.
- `/mobile:deploy ota <publish|rollout|rollback>` for React Native (EAS Update) and Capacitor live updates, each action gate G8, with `skills/deploy/reference/ota.md`, an "OTA updates" table in RELEASE-STATUS and RELEASE-HISTORY, an OTA step in the hotfix path and a live-update section in the Capacitor adapter.
- `detect-platform.sh` reports `unsupported:` (Cordova, .NET MAUI, Xamarin, .NET, NativeScript, Kotlin Multiplatform) and `monorepo:` with candidate app directories; four new fixtures.
- Project knowledge: `docs/knowledge/LEARNINGS.md` in the scaffold (ID `L-NNN`), added to the session read order; documentation duties and skills now keep `CLAUDE.md` "Project facts" (build, test, lint, run commands), `CODEBASE-MAP.md` (greenfield too) and `FEATURE-INVENTORY.md` (both modes) current.
- `status.sh` reports milestone progress (tasks DONE / total per milestone), tasks found only in `specs/features/*/tasks.md` or with a different state there, and knowledge gaps (missing CODEBASE-MAP or FEATURE-INVENTORY, empty project facts, TECHNICAL-STACK or DEPENDENCIES older than the last build-manifest commit, CODEBASE-MAP older than the last file add/remove). `/mobile:status full` uses them.
- CURRENT-FOCUS templates have a "Feature step" line; the SessionStart hook shows phase, active milestone and feature step.
- Living capability specs (ADR-0008): `specs/capabilities/<domain>/spec.md` from `templates/specification/CAPABILITY-SPEC.md` holds each requirement (`REQ-<DOMAIN>-NNN`, SHALL/MUST, GIVEN/WHEN/THEN scenarios). Feature requirements and bug reports carry a `## Capability changes` delta (ADDED / MODIFIED / REMOVED); acceptance criteria link a requirement.
- `scripts/validate-specs.sh` (`--strict`, `--json`, optional IDs) checks capability specs, deltas, acceptance criteria, task states and evidence, duplicate IDs and parallel changes to one requirement. `/mobile:feature` and `/mobile:bugfix` run it before gate GS; `/mobile:status full` runs it.
- `scripts/spec-archive.sh` (dry run by default, `--apply`) merges a finished feature or verified bug delta into the capability specs, records removals and a change log, and marks the change Archived. Used at feature step 9 and by bugfix.
- `tests/scripts/test-specs.sh` (42 assertions).
- Team mode (ADR-0009): when `tracking/focus/` exists each person keeps `tracking/focus/<handle>.md`; the SessionStart hook and `status.sh` show your focus file and teammates' tasks; tasks have an Owner (required for active tasks in team mode). `shared/team-workflow.md` covers ownership, renumbering and merge conflicts in `tracking/` and `specs/capabilities/`.
- `scripts/next-id.sh` gives the next FEAT, TASK, BUG, BLK, INC, L, M, ADR or REQ-<DOMAIN> ID by scanning the working tree and every local and remote-tracking branch; feature, bugfix and prd use it. `validate-specs.sh` also reports duplicate BUG files.
- Project-owned rules: `.claude/rules/project.md` (Context, then rules for Specs, Tasks, Code, Tests, Review, Release, Documentation), created once by init and never updated. Project rules may tighten but never weaken gates, safety rules or the evidence requirement; code review checks the Code and Review rules; completion reports name rules that applied.
- `tests/scripts/test-team.sh` (36 assertions).
- Quick change (ADR-0010): `/mobile:feature quick` with a one-file spec (`templates/specification/QUICK-CHANGE.md`) holding the change, an eligibility table, the delta and the acceptance criteria. `validate-specs.sh` rejects it when any eligibility row is "yes". Gate GS, review, tests, archive and release gates are unchanged.
- `scripts/profile.sh`: skill profiles (`no-store`, `no-discovery`, `no-backend`, `lean`) written as Claude Code `Skill(mobile:…)` deny rules in `.claude/settings.json`; core skills cannot be turned off. `/mobile:project-init` offers it.
- Company presets: `init.sh --preset DIR` (recorded in `.mobile-framework/config`, `MOBILE_FW_PRESET` overrides); preset templates win over the framework's in init, update and skills; optional `preset.conf` with a suggested profile. Example in `examples/company-preset/`.
- `status.sh --json` (project, framework, focus, team, tasks, drift, milestones, blockers, learnings, knowledge gaps, specs summary) and `--dashboard` (one screen with progress bars); `/mobile:status dashboard|json`.
- `docs/guides/CUSTOMISING.md`; a Scripts section in `docs/guides/COMMANDS.md`.
- `tests/scripts/test-customise.sh` (50 assertions).
- Skill `product-review` (28 skills): reviews existing features from the user's side, compares them per feature with competitors and proposes prioritised improvements with a roadmap and Top 5, in `docs/product/reviews/` from `templates/product/PRODUCT-REVIEW.md`. The `no-discovery` and `lean` profiles turn it off.
- `.gitignore`, and `validate.sh` checks that it exists and that no OS or build artefacts are tracked.
### Changed
- `status.sh` collects first and then prints; text output adds Profile and Preset lines and renumbers next actions.
- `detect-platform.sh` never suggests greenfield when it recognises any stack (supported or not), a workspace root, or `.cs`, `.xaml`, `.mm` or `.svelte` sources.
- The PreToolUse guard also asks before gradle-play-publisher upload and promote tasks and `eas build --auto-submit`.
- The PreToolUse guard also asks before `flutter`/`dart pub add|remove|upgrade`, `gradlew wrapper`, `expo prebuild --clean`, `cap spm-migration-assistant`, keystore passwords on the command line, `-allowProvisioningUpdates`, `xcodebuild -exportArchive` and `swift package update`.
- Research notes: Play App Signing requirement, `EncryptedSharedPreferences` deprecation, privacy-manifest key names, Capacitor 9 build tool versions and React Native 0.88 iOS dependency status are now verified.

### Fixed
- `status.sh` misread a milestone row with an empty cell (columns shifted because `read` merges consecutive tabs).
- `config_get` aborted a `set -e` script when the key was absent.

### Removed
- `platforms/ios-native/.build/` (a SwiftPM cache committed by mistake).

## [0.1.0] - 2026-12-09
### Added
- Plugin manifest (`name: mobile`) and marketplace manifest. Both pass `claude plugin validate --strict`.
- Research notes on Claude Code capabilities, plugin architecture, mobile platforms and technical decisions.
- Framework architecture document and ADR-0001 to ADR-0007.
