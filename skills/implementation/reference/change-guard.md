# Change guard: changes that need approval

Check the task diff against this list before moving a task to `REVIEW`. A guarded change is allowed only if the user approved **that** change in chat and the approval is recorded (decision log, ADR or the task record). The spec naming a change is not, by itself, approval to make it.

| Category | Files or signals (examples, not exhaustive) | Why | Approval |
|---|---|---|---|
| Dependencies | `package.json` dependency sections, lockfiles (`package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`), `Podfile`, `Podfile.lock`, `Package.swift`, `Package.resolved`, `build.gradle(.kts)` dependency blocks, `libs.versions.toml`, `pubspec.yaml`/`pubspec.lock` | Supply chain, compatibility, store SDK declarations | Safety rule 6, per change |
| Native permissions | iOS `Info.plist` usage-description keys, background modes; Android `<uses-permission>` in `AndroidManifest.xml` | Privacy, store review, declarations | Per permission; record store-declaration impact |
| Entitlements and capabilities | `*.entitlements`, associated domains, App Groups, push, iCloud; Android exported components and intent filters | Security surface, provisioning | Per change |
| Signing and identity | `CODE_SIGN_*`, `DEVELOPMENT_TEAM`, provisioning settings in `project.pbxproj`, `PRODUCT_BUNDLE_IDENTIFIER`, `applicationId`, `signingConfigs`, `key.properties`, keystores | Safety rules 2–3 | Never in a normal task; route to the user |
| Build configuration | Deployment target, `minSdk`/`targetSdk`/`compileSdk`, Gradle/AGP versions, Xcode build settings, `capacitor.config.*`, `app.json`/`app.config.*`, Babel/Metro/bundler config | Affects every user and the toolchain | Per change; often belongs in `/mobile:migrate` |
| Network and security config | ATS exceptions, `network_security_config.xml`, cleartext traffic, certificate pinning, WebView settings | MASVS-NETWORK / PLATFORM | Per change + security review |
| Architecture | New module or layer, a different state/data/navigation pattern than the ADRs, new cross-module dependency direction | Long-lived cost | ADR approved (G3) |
| Data | Schema or storage-format changes of existing user data, new local storage of sensitive data | Data loss, privacy | Approved in spec, with migration and rollback |
| Tests | Deleting, skipping or loosening existing tests, raising snapshot tolerances | Hides regressions | User approval and a tracked bug |
| Generated or vendored code | `node_modules`, `Pods`, generated native projects edited by hand | Overwritten by tools | Avoid; change the source instead |

## When a guarded change is found
1. Stop before running further commands that build on it.
2. Tell the user: file, the exact change (diff excerpt), why the task needs it, alternatives, and what is reversible.
3. Approved → record it (decision log, or ADR if significant) and continue. Declined → revert only your own change for that file and find another approach, or move the task to `BLOCKED`.
