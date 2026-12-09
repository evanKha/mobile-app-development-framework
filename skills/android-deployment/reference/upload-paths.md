# Android deployment: upload paths

Verified: 2026-12-09 against the sources listed in each section.

Every path below sends an AAB to Google Play. It is a **gate G7** action and needs the approval record for this exact package, versionCode, AAB (path and SHA-256 from `shasum -a 256 <aab>`), track and release status. Use the path the project already uses; do not introduce a new tool without asking. **Always set the track and release status explicitly**: several tools default to a completed release, and fastlane defaults to the production track.

## Path matrix
| Path | Who runs it | Steps / command | Notes |
|---|---|---|---|
| Play Console web UI | User | On the chosen track's page (internal, closed, open, production): create a release, upload the AAB, add release notes, review, then save as draft or roll out (menu names change; follow the current Play Console) | The first upload also sets up Play App Signing if not done. The user signs in; the agent supplies AAB path, checksum, versionCode and release notes |
| Play Developer Publishing API (Google) | CI or a script the project already has | Edits workflow: `edits.insert` → `edits.bundles.upload` (uploads an AAB to the edit) → `edits.tracks.update` or `edits.tracks.patch` (assign the versionCode to a track with a release) → `edits.commit` (changes go live if validation passes; can take hours) | Release `status` values: `draft` (not served), `inProgress` (served to `userFraction`), `halted` (no longer served; users who have it unaffected), `completed`. `userFraction` can only be set with `inProgress` or `halted`. Authentication with a service account whose JSON key is referenced by name/location only. Sources: https://developers.google.com/android-publisher/edits, https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks, https://developers.google.com/android-publisher/api-ref/rest/v3/edits.bundles/upload (verified 2026-12-09). The guard hook does not detect API calls |
| `eas submit --platform android` (Expo, third-party service) | Agent after approval, or user | `eas submit --platform android --profile <profile>`; `eas.json` submit profile keys `serviceAccountKeyPath`, `track`, `releaseStatus` (`draft` uploads without rolling out) | Needs an app created in Play Console, a Google service account key uploaded to Expo or referenced by `serviceAccountKeyPath`, and a production `.aab` (APK cannot be submitted). By default the first release goes to the internal testing track. `eas build --auto-submit` also submits. Source: https://docs.expo.dev/submit/android/ (verified 2026-12-09). Guarded (`eas submit`). `rollout` key: see the eas.json reference, not verified here |
| gradle-play-publisher (third-party, "unofficial" per its README, Triple-T) | Agent after approval, or CI | Plugin `com.github.triplet.play`; `publishBundle` (all variants; per-variant tasks follow `[action][Variant][Thing]`); `promoteArtifact` promotes an existing release | Defaults: `track` = `internal`, `releaseStatus` = `COMPLETED`, `userFraction` = 0.1 (only with `IN_PROGRESS`/`HALTED`), `defaultToAppBundles` must be `true` for AAB. `serviceAccountCredentials` points to the JSON key file (path by name only, outside the repo). Source: https://github.com/Triple-T/gradle-play-publisher (verified 2026-12-09). **Not caught by the guard hook**: the agent must check the approval itself. Adding the plugin is a dependency change (safety rule 6) |
| fastlane `upload_to_play_store` (alias `supply`), third-party | Agent after approval, or CI | Project's existing lane | Options: `track` (**default `production`**), `rollout` ("setting to 1 will complete the rollout"), `release_status` (`completed`, `draft`, `halted`, `inProgress`; default `completed`), `aab`, `json_key` / `json_key_data` (credential file; name only), `mapping` (mapping.txt or native-debug-symbols.zip), `skip_upload_metadata`. Read the lane: an unset `track` means production. Source: https://docs.fastlane.tools/actions/upload_to_play_store/ (verified 2026-12-09). Guarded |
| Flutter / Capacitor / bare React Native | — | Build per adapter, then one of the paths above with the produced AAB | Their CLIs do not upload to Play |

## Recommended defaults for the first action on a new build
- Upload as `draft` or to the `internal` track. A production or rollout effect is a separate `track` / `rollout` action with its own approval.
- For production updates, start with a staged rollout percentage named in the release plan (G8). The first production publication of an app cannot be staged (see `tracks-and-rollout.md`).

## Before running any path
1. Approval record matches gate, action, package, versionCode, AAB checksum, track and release status.
2. AAB built from the release commit recorded in `docs/release/ANDROID-CHECKLIST.md`; versionCode higher than any uploaded build.
3. Secrets: name the environment variable or file location of the service-account key; never print or commit it. If it is missing, the user provides it; the agent does not create service accounts or keys.
4. State what is irreversible: the versionCode is consumed once uploaded.

## After upload
- Record tool output excerpt (no tokens), time, track and release status.
- The user confirms in Play Console (track page / App bundle explorer) that the release shows the expected versionCode; record "Reported by user" or the API response.
- Confirm the mapping file and native debug symbols are attached (bundle from AGP 4.1+ carries the deobfuscation file; see `readiness-checks.md` §4).

## Sources
- https://developers.google.com/android-publisher/edits
- https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks
- https://developers.google.com/android-publisher/api-ref/rest/v3/edits.bundles/upload
- https://docs.expo.dev/submit/android/
- https://github.com/Triple-T/gradle-play-publisher
- https://docs.fastlane.tools/actions/upload_to_play_store/
- https://support.google.com/googleplay/android-developer/answer/9848633
