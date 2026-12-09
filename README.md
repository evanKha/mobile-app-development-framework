# Mobile App Development Framework

A Claude Code plugin (`/mobile:*`) for building and maintaining mobile apps across the whole lifecycle: idea, research, product definition, UI/UX, architecture, implementation, testing, security, App Store and Google Play release, monitoring and maintenance. It supports **greenfield** apps and **brownfield** integration into existing apps, for Capacitor, React Native, native iOS (Swift/SwiftUI), Flutter and native Android.

> **Status: 0.1.0 + Phase 2 (unreleased), under construction.** Core framework and mobile engineering layer are in place: shared protocols, 12 agents, 20 of 27 skills, 5 platform adapters (Capacitor, React Native, native iOS in full depth; Flutter, native Android), templates, scripts, hooks and tests. Release and operations skills (`release`, `deploy`, `monitor`, `maintain` and the store skills) are not implemented yet. See [IMPLEMENTATION-STATUS.md](IMPLEMENTATION-STATUS.md).
>
> Run the checks: `./scripts/validate.sh` and `./tests/run.sh`.

## Install (once skills exist)

```bash
claude plugin marketplace add <owner>/mobile-app-development-framework
claude plugin install mobile@mobile-app-development-framework
```

Local development:

```bash
claude --plugin-dir /path/to/mobile-app-development-framework
```

## Documentation

- Architecture: [docs/architecture/FRAMEWORK-ARCHITECTURE.md](docs/architecture/FRAMEWORK-ARCHITECTURE.md)
- Decisions: [docs/research/technical-decisions.md](docs/research/technical-decisions.md)
- Research: [Claude Code capabilities](docs/research/claude-code-capabilities.md), [plugin architecture](docs/research/plugin-architecture-research.md), [mobile platforms](docs/research/mobile-platform-research.md)

## License

[MIT](LICENSE)
