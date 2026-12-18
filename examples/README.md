# Examples

Walkthroughs with output captured by running the real scripts on the synthetic fixtures in `tests/fixtures/` (2026-12-09). They show what the framework creates and what it leaves alone. They do not show a live `/mobile:*` session, which has not been run yet (see [IMPLEMENTATION-STATUS.md](../IMPLEMENTATION-STATUS.md)).

| Example | Starts from | Shows |
|---|---|---|
| [greenfield](greenfield/README.md) | An empty repository | Init plan, created files, the first commands |
| [brownfield](brownfield/README.md) | An existing Capacitor 9 app with its own `CLAUDE.md` | Platform detection, a non-destructive init, the first audit |
| [company-preset](company-preset/README.md) | A company standard shared by several apps | A preset: default project rules, a stricter acceptance-criteria template, a suggested profile |
