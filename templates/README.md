# Templates

| Folder | Used by | How |
|---|---|---|
| `scaffold/` | `scripts/init.sh` | Copied into the app repo for both modes (create-only) |
| `greenfield/`, `brownfield/` | `scripts/init.sh` | Mode overlays. A file here replaces the `scaffold/` file at the same path, or adds a new one |
| `product/`, `specification/`, `architecture/`, `design/`, `audit/`, `tracking/` | Skills | Document structures that Claude fills in. Never copied blindly |

Placeholders that `init.sh` substitutes: `{{PROJECT_NAME}}`, `{{DATE}}`, `{{MODE}}`, `{{PLATFORMS}}`, `{{FRAMEWORK_VERSION}}`.

Guidance comments (`<!-- … -->`) are instructions to the author. Remove them once the section is filled.
