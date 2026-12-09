# User flows — <app name>

_Updated: YYYY-MM-DD · Status: Draft | Approved (G2)_

## Flow index
| ID | Flow | Feature | Entry point |
|---|---|---|---|

## UF-01: <name>
```mermaid
flowchart TD
  A[Start] --> B{Signed in?}
  B -- no --> C[Sign in]
  B -- yes --> D[Home]
```
- **Edge cases:** offline, permission denied, empty state, error
- **Accessibility notes:**
