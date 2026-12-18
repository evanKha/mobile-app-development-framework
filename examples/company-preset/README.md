# Example company preset

A preset is a folder whose `templates/` mirrors the framework's `templates/`. Any file it contains replaces the framework's file of the same path, for every project initialised with it. Use it to share one standard across several apps. See [CUSTOMISING.md](../../docs/guides/CUSTOMISING.md).

This example:
- `templates/scaffold/.claude/rules/project.md`: the company's default project rules (each app can still edit its copy).
- `templates/specification/feature/acceptance-criteria.md`: acceptance criteria with a mandatory Maestro flow column.
- `preset.conf`: display name and a suggested profile (`no-backend`: the backend team owns API and database design).

Try it on a scratch copy of an app:

```bash
scripts/init.sh --target /path/to/app --mode brownfield --preset examples/company-preset
```
