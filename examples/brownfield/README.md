# Example: brownfield (existing app)

Starting point: a Capacitor 9 app that already has its own `CLAUDE.md` (fixture `tests/fixtures/capacitor-app`).

## 1. Detect
`scripts/detect-platform.sh` reads the repository and reports evidence, not guesses:

```text
mode_suggestion: brownfield
platforms: capacitor
capacitor_core: ^9.1.1
existing_docs: CLAUDE.md
evidence:
  - capacitor: capacitor.config.ts
  - capacitor: package.json @capacitor/core ^9.1.1
  - ios-host-project: ios/App/App.xcodeproj (native host of a cross-platform app)
  - android-host-project: android/app/build.gradle (native host of a cross-platform app)
```

## 2. Initialise without touching existing files
`/mobile:project-init brownfield` shows the dry run first (gate GI):

```text
[dry-run] KEEP     CLAUDE.md (existing project instructions preserved; framework rules load from .claude/rules/mobile-framework.md)
[dry-run] CREATE   docs/audit/README.md
[dry-run] CREATE   tracking/BACKLOG.md
  ... 12 more CREATE lines ...
[dry-run] Summary: 14 create, 0 skip, 1 keep, 0 propose
```

The framework's rules go to `.claude/rules/mobile-framework.md`, so the project's own `CLAUDE.md` stays as written ([ADR-0003](../../docs/architecture/decisions/ADR-0003-project-instructions-injection.md)). Init never overwrites: an existing file is kept, and a differing framework-managed file gets a `*.proposed` copy.

## 3. First status
`/mobile:status` (backed by `scripts/status.sh`) right after init:

```text
Phase:          Initialisation
Health:         🟡 Initialising
Current task:   Baseline audit of the existing app
Next actions:
  1. Run `/mobile:audit` to produce the baseline documents.
```

## 4. Baseline first, changes second
Follow the [existing-app workflow](../../workflows/existing-app.md): `/mobile:audit full` is read-only and fixes nothing. Only after the baseline is reviewed do you choose work: `/mobile:bugfix`, `/mobile:feature`, `/mobile:migrate`, then `/mobile:release`.
