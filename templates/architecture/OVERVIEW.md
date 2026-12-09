# Architecture overview — <app name>

_Updated: YYYY-MM-DD · Status: Draft | Approved (G3) · Source: <greenfield design | brownfield observation of commit <sha>>_

<!-- Brownfield: describe what IS, with file references. Do not describe what should be. -->

## System context
```mermaid
flowchart LR
  user((User)) --> app[Mobile app]
  app --> api[(Backend / BaaS)]
  app --> svc[Third-party services]
```

## Layers and modules
| Module / folder | Responsibility | Depends on | Evidence (path) |
|---|---|---|---|

## Data flow
<!-- Key flows: auth, main read path, main write path, sync/offline. -->

## State management
## Navigation
## Persistence and offline
| Data | Storage | Encrypted? | Sync strategy |
|---|---|---|---|

## Networking and API integration
## Authentication and session handling
## Native integrations
| Capability | Implementation (plugin / module / native code) | Permissions |
|---|---|---|

## Error handling, logging, monitoring
## Build, configuration and environments
## Known constraints
## Related ADRs
