# Impact analysis checklist

Answer each area from code, config and docs you read. Cite `file:line` or the document. Write "none found (checked: <what>)" rather than leaving an area blank. Mark anything inferred as "inferred from <file:line>".

| Area | What to check | Escalate when |
|---|---|---|
| Modules and code | Screens, navigation routes, state stores, services, shared components the feature touches. Use `docs/architecture/CODEBASE-MAP.md` if present | A new module or a change to module boundaries → ADR, G3 |
| Architecture | Fit with `docs/architecture/OVERVIEW.md` and accepted ADRs (state management, data layer, navigation) | Any deviation from an ADR → stop, ADR proposal |
| APIs and backend | Endpoints used or added, request/response changes, auth scopes, versioning, error codes, rate limits. Older app versions still in the field calling the same API | Breaking API change → backend-specialist, migration/rollout plan |
| Dependencies | New libraries, plugins, SDKs, native modules. Check the project's existing ones first | Any add/upgrade/remove → separate approval (safety rule 6) |
| Native configuration | iOS: Info.plist keys and usage strings, entitlements, capabilities, background modes, URL schemes, associated domains. Android: manifest permissions, components and `exported`, intent filters, Gradle config. Cross-platform config: `capacitor.config.*`, `app.json`/`app.config.*` plugins | Any change → platform specialist; listed in the GS question |
| Permissions | New runtime permissions (camera, location, notifications, contacts, photos, Bluetooth, local network …), when and how they are requested, denial and "don't ask again" handling | New permission → explicit approval; store declaration impact |
| Data and storage | New or changed local data, schema migrations, cache, offline sync, retention, deletion. Sensitive data must use Keychain / Keystore-backed storage | Schema migration of existing user data → rollback/compat plan in the design |
| Security and privacy | MASVS groups touched (STORAGE, CRYPTO, AUTH, NETWORK, PLATFORM, CODE, RESILIENCE, PRIVACY); new personal data collected; third-party data sharing | Auth, tokens, WebView, deep links or network config touched → security review planned |
| Store declarations | App Store: App Privacy details, privacy manifest (required-reason APIs, third-party SDKs). Google Play: Data safety form, permissions declarations. Review-guideline items such as account deletion when accounts are added | Any change → record in `tracking/RELEASE-STATUS.md`; re-verify the policy from its source before release |
| Existing features (brownfield) | FEATURE-INVENTORY rows whose modules or APIs overlap; their tests; known limitations | Overlap with untested code → add regression tests to scope |
| UX and accessibility | Screens added or changed, platform conventions, screen reader, font scaling, contrast, touch targets | New flows → UI spec (G2) |
| Performance | Startup path, list rendering, images, bundle/binary size, background work, battery | Startup or main-thread work added → measure before and after |
| Analytics, flags, i18n | Events to add, feature flag or remote config for rollout, new strings and locales | — |
| Testing | Existing suites covering the area, test gaps, device/OS matrix, need for e2e or device checks | Area has no tests → add characterisation tests as a task |
| Release | Minimum OS/SDK changes, migrations on update, server rollout order, rollback | Min OS/SDK change → user decision |

## Output format (in `requirements.md` → Impact analysis)
```markdown
**Overall impact:** low | medium | high — <one-line reason>
| Area | Impact | Evidence | Action |
|---|---|---|---|
| Native configuration | iOS: NSCameraUsageDescription added | ios/App/App/Info.plist | Approval in GS question |
```
Then list "Approvals this feature needs" (dependencies, permissions, ADRs, store declarations) so the GS question can name each one.
