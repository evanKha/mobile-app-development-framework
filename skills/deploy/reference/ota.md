# Over-the-air (OTA) updates

`/mobile:deploy ota` ships JavaScript, web and asset changes to users of an **already released** binary, without a store build. It reaches users faster than a store release and skips store review, so every OTA action is a **G8** decision, asked and recorded exactly like a rollout step.

## 1. Supported setups
| Platform | OTA mechanism | Procedure source |
|---|---|---|
| React Native with `expo-updates` (Expo or bare) | EAS Update | `${CLAUDE_PLUGIN_ROOT}/platforms/react-native/security.md` §8 and the commands in §4 below |
| Capacitor | A live-update plugin or service the project already integrates | `${CLAUDE_PLUGIN_ROOT}/platforms/capacitor/build-release.md` → "Live updates (OTA)". Commands come from that service's official docs, read on the day |
| Native iOS, native Android, Flutter | none covered by the framework | Refuse `ota`; the fix ships as a store release (`/mobile:release hotfix <BUG-NNN>`) |

The framework never adds an OTA service to a project from this skill. Integrating one is a feature (`/mobile:feature`) with an ADR, because it changes the binary, the security model and the store declarations.

## 2. Preconditions (all required before the G8 question)
1. **OTA policy recorded** in `docs/release/` (the RELEASE-PLAN of the target version or a standing OTA section of ROLLBACK-PLAN): channels or branches, who may publish, how updates are tied to compatible binaries (EAS: `runtimeVersion`), the rollback command, and whether updates are code-signed.
2. **Compatible binary.** The update targets a binary that is RELEASED or ROLLING_OUT in RELEASE-STATUS. For EAS Update, the update's `runtimeVersion` equals the installed binary's. A mismatch is refused.
3. **No native change.** The diff from the binary's release tag to the update commit touches no native project files, native dependencies, permissions, entitlements, `Info.plist`, `AndroidManifest.xml`, or plugin/native module versions. Show the `git diff --stat <tag>..<commit>` evidence. Any native change → store release instead.
4. **Same quality gates as a release, at the update's scope.** The change has a VERIFIED BUG-NNN or DONE tasks with G4 evidence, and `/mobile:test` (G5) passed on the update commit against the target binary.
5. **Store rules re-verified today.** Read the current Apple App Review Guidelines section on downloaded and interpreted code and the current Google Play policy on apps that update themselves outside Google Play; record URL, date and the rule in the RELEASE-PLAN. If either cannot be read, the rule is Unverified and the G8 question must say so.
6. **Thresholds and monitoring** exactly as for any G8 action (approvals-and-records §3), including source maps or symbols for the update uploaded to the crash service the project uses (`${CLAUDE_PLUGIN_ROOT}/platforms/react-native/build-release.md`).

## 3. Actions
| Action | Effect | Gate | Reversible? |
|---|---|---|---|
| `ota publish <channel> [percent]` | Publish an update to the channel, optionally to a percentage of users | G8 | Partly: devices that already downloaded it keep it until the next update or rollback reaches them |
| `ota rollout <channel> <percent>` | Change the rollout percentage of the latest update | G8, every increase | Yes, by rollback |
| `ota rollback <channel>` | Re-serve the previous update, or the binary's embedded bundle | G8 | Yes, by publishing again |

Rules: one approval per action per update; never increase a percentage automatically; never publish to a production channel an update that was not first tested on a non-production channel or build, unless the user overrides with that risk stated in the question.

## 4. EAS Update commands (React Native)
Verified 2026-12-18 at https://docs.expo.dev/eas/cli/ and https://docs.expo.dev/eas-update/rollouts/. Re-check flags with `eas update --help` on the day.

| Action | Command |
|---|---|
| publish | `eas update --channel <channel> --message "<text>"` (add `--rollout-percentage <1-100>` for a percentage rollout; add `--private-key-path <path>` when code signing is configured) |
| rollout | `eas update:edit <group id> --rollout-percentage <1-100>` |
| rollback to the previous update | `eas update:rollback <group id>` (the group must be the latest for its branch and runtime version) |
| roll back to the embedded bundle | `eas update:roll-back-to-embedded --channel <channel> --runtime-version <version>` |
| republish a known good update | `eas update:republish --group <group id>` |

The plugin guard (`scripts/hooks/guard.sh`) asks for confirmation on every `eas update` command; that prompt does not replace the G8 question.

## 5. Request format
Use approvals-and-records §2 with these fields:
- Action: `ota publish | ota rollout <n>% | ota rollback`
- Platform / binary: iOS and/or Android, store version and build the update targets, runtime version
- Update: commit SHA, channel or branch, update group ID (after publish), message
- Evidence: native-change check (diff stat), G5 report path, store rules re-verified (URLs and date)
- Reversible?: from the table in §3

## 6. Records
- `tracking/RELEASE-STATUS.md` → "OTA updates" row: channel, runtime version, update group, commit, rollout %, status, updated date.
- `docs/release/RELEASE-HISTORY.md` → "OTA updates" row for every publish, rollout change and rollback.
- Decision-log row in `tracking/PROJECT-STATUS.md` before the command runs (gate G8 and OTA action; platform; target binary version and build; commit; channel; percentage; date).
- `docs/release/ROLLBACK-PLAN.md` outcome log for every rollback.

## 7. Unverified
- Store review outcomes for apps that use OTA updates; whether a given change is acceptable under store rules is the user's decision after reading the rules re-verified in §2.5.
- Commands and rollout features of Capacitor live-update services.
