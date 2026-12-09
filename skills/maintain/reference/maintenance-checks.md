# Maintenance checks

Commands below are the read-only set this skill may run. Before and after running them, compare `git status --short`; any change to tracked files is reported and left for the user to keep or discard (do not discard it yourself). Facts verified 2026-12-09 unless marked otherwise.

## 1. Dependency health (read-only commands)
| Ecosystem | Command | What it does / caveats | Source |
|---|---|---|---|
| npm (Capacitor, React Native, Expo, web layer) | `npm outdated` (`--all` for transitive, `--long` for type/homepage) | Checks the registry and reports Current, Wanted (highest version matching the `package.json` range), Latest (`latest` tag), Location, Depended by. Only reports; `npm update` is what changes packages (not run) | https://docs.npmjs.com/cli/commands/npm-outdated |
| npm | `npm audit` (`--json`, `--omit=dev`, `--audit-level=<level>`) | Shows advisories without fixing. **Sends a description of the project's dependencies to the configured registry.** `--audit-level` sets the failing severity and does not filter output. `npm audit fix` applies remediations: never run here | https://docs.npmjs.com/cli/commands/npm-audit |
| Flutter / Dart | `flutter pub outdated` | Columns Current (from `pubspec.lock`), Upgradable (what `pub upgrade` would pick within constraints), Resolvable, Latest. If there is no `pubspec.lock`, the docs say to run `pub get` first; `pub get` can write the lockfile, so ask before running it | https://dart.dev/tools/pub/cmd/pub-outdated, `${CLAUDE_PLUGIN_ROOT}/platforms/flutter/ADAPTER.md` |
| Gradle (Android native and Android hosts) | `./gradlew :app:dependencies --configuration <name>`; `./gradlew -q :app:dependencyInsight --dependency <group:name> --configuration <name>` | Render the dependency tree and the selected version with selection reasons. Does not edit build files; may download artefacts into the Gradle cache. Configuration names come from the project | https://docs.gradle.org/current/userguide/viewing_debugging_dependencies.html |
| Swift Package Manager | Read `Package.resolved` (pinned versions). For a Swift package: `swift package show-dependencies` | `show-dependencies` is listed as read-only inspection in `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/upgrades.md`. Assumption: it may resolve and fetch packages into `.build/` when they are not present; check `git status` afterwards. `swift package update` changes pins: never run here | adapter |
| CocoaPods | Read `Podfile.lock` | Versions only; latest versions from each pod's official release page | — |
| Expo | `npx expo-doctor` | Read-only diagnostics per the adapter | `${CLAUDE_PLUGIN_ROOT}/platforms/react-native/ADAPTER.md` |
| Capacitor | `npx cap doctor` | Read-only per the adapter; do not assume what it checks | `${CLAUDE_PLUGIN_ROOT}/platforms/capacitor/ADAPTER.md` |

For each outdated or flagged package record: ecosystem, package, resolved version, latest, gap type (patch / minor / major), native code yes/no, advisory ID and severity with its URL, maintenance signals (deprecated notice, last release date from the official registry or repository). Do not judge exploitability here; send advisories that may matter to `/mobile:security`.

Unverified (do not run until checked in official docs): `pod outdated` (whether it updates the local spec repo), `yarn`/`pnpm` outdated and audit equivalents, `npx expo install --check`.

## 2. Platform and store policy
Re-read each source now; record URL and today's date in the report. The values in the table are what the framework verified on 2026-12-09 and may already be outdated.
| Requirement | Framework value (2026-12-09) | Project value to compare | Source |
|---|---|---|---|
| Google Play target API | From 31 Aug 2026 new apps and updates target API 36 (Wear OS / Automotive 35, TV / XR 34); existing apps need 35+ to stay available to new users on newer Android | `targetSdk` of the release variant | https://developer.android.com/google/play/requirements/target-sdk |
| App Store Connect upload toolchain | Since 28 Apr 2026: Xcode 26+ with the iOS 26 SDK; no Xcode 27 deadline announced as of 2026-12-09 | Xcode version used for release archives (CI image, `xcodebuild -version`) | https://developer.apple.com/news/upcoming-requirements/ |
| Privacy manifests and third-party SDK signatures | Required-reason APIs declared; listed SDKs need manifests and signatures | SDK list from `docs/audit/DEPENDENCIES.md` | https://developer.apple.com/news/upcoming-requirements/, https://developer.apple.com/support/third-party-SDK-requirements/ |
| App Review Guidelines used by the app | 5.1.1(v) account deletion, 4.8 login | Features in `docs/features/FEATURE-INVENTORY.md` | https://developer.apple.com/app-store/review/guidelines/ |
| Data safety | Required for published apps, SDK collection included | `docs/release/PRIVACY-DECLARATIONS.md` (if present) | https://support.google.com/googleplay/android-developer/answer/10787469 |
| Framework toolchains | Capacitor, React Native/Expo, Flutter, Xcode, AGP versions and minimum OS/SDK | Lockfiles and native projects | Sources listed in `${CLAUDE_PLUGIN_ROOT}/docs/research/mobile-platform-research.md` and each adapter's "Verified versions and requirements" |

Also look for: new announcements on the same pages (record them, with URL), deprecations affecting the app's minimum OS or SDK level, and framework end-of-support notes in the official release pages. A page that cannot be read → `Unverified`; never carry the old value forward as verified.

## 3. Expiry (dates only)
| Item | Read-only method | Notes |
|---|---|---|
| Apple signing identities on this machine | `security find-identity -v -p codesigning` | Lists names and hashes, no dates. Never export or import |
| Apple certificate expiry | User reads it in the Apple Developer account, or `security find-certificate -c "<identity name>" -p \| openssl x509 -noout -subject -enddate` | Public certificate only. Assumption: the identity name matches the certificate common name |
| Provisioning profiles | `security cms -D -i <profile file>` → `Name`, `TeamIdentifier`, `ExpirationDate` | Report those fields only (method from `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md` §4) |
| App Store Connect API key, APNs key, Play service account | Ask the user for any expiry or rotation date from their records | Never open or decode the key files |
| Android upload key | Ask the user (their keystore records or `keytool -list -v`, which they run themselves because it needs the keystore password) | Play requires the key validity to end after 22 Oct 2033 (`${CLAUDE_PLUGIN_ROOT}/platforms/android-native/build-release.md` §3). `./gradlew signingReport` shows fingerprints without passwords |
| TestFlight builds | Upload date + 90 days | https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/ |
| TLS certificates of the app's own API hosts | `echo \| openssl s_client -connect <host>:443 -servername <host> 2>/dev/null \| openssl x509 -noout -enddate` | Only hosts the project owns. Critical when the app pins certificates or keys: a rotation needs an app update first |
| Universal Links / App Links association files | `curl -sI https://<domain>/.well-known/apple-app-site-association` and `.../.well-known/assetlinks.json` | HTTP status only; content checks belong to `/mobile:security` |
Flag items expiring within 60 days or before the next planned release in `tracking/RELEASE-STATUS.md`. Renewal of signing material is done by the account holder (safety rule 2).

## 4. Technical debt review
- Start from `docs/audit/TECHNICAL-DEBT.md`. For each item: still present (evidence `file:line`), resolved (commit), or changed risk (link to the dependency or policy finding).
- New deprecation warnings: from the latest build log or test report in `docs/quality/test-reports/`. If none recorded, say so rather than running a full build; a build can be proposed as a separate step.
- Patched or forked dependencies (`patch-package` patches, vendored code, forks) are debt items; list them with the reason recorded.

## 5. Routing
| Finding | Route |
|---|---|
| Major framework/SDK/toolchain upgrade, minimum OS/SDK change, dependency manager change | `/mobile:migrate` (gate GM) |
| Patch/minor dependency bump with no code change | BACKLOG task; the bump needs explicit approval (safety rule 6) |
| Advisory needing assessment | `/mobile:security` |
| Code change required by a policy (e.g. new permission behaviour) | BACKLOG task → `/mobile:feature` or `/mobile:bugfix` (gate GS) |
| Expiring signing material | User / account holder renews; record date in BLOCKERS if it blocks a release |
| Framework facts out of date | Report to the user (plugin maintainers update adapters) |
