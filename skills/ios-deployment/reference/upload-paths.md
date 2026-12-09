# iOS deployment: upload paths

Verified: 2026-12-09 against the sources listed in each section.

Every path below sends a build to Apple. It is a **gate G7** action and needs the approval record for this exact version, build and artifact. Use the path the project already uses; do not introduce a new tool without asking.

## Supported upload tools (Apple)
Apple's "Upload builds" page lists Xcode, Swift Playground, `altool` and Transporter as ways to upload a build, plus the App Store Connect API and Xcode Cloud. It does not describe `altool` as deprecated and states "Upload for all target types is supported for Transporter and altool." Source: https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds (verified 2026-12-09).

Apple also states that the bundle ID and version number associate the build with the app and version record, and that "the build string is used to uniquely identify the build throughout the system". Use a new build number for every upload.

## Path matrix
| Path | Who runs it | Steps / command | Notes |
|---|---|---|---|
| Xcode Organizer | User (signed in to Xcode) | Window → Organizer → Archives → select archive → **Validate App** (optional) → **Distribute App** → "TestFlight & App Store" or "TestFlight Internal Only" → Distribute | "TestFlight & App Store" can update the build number, perform automatic signing and upload symbols. "TestFlight Internal Only" prevents App Store submission of that build. Source: https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases (read via the JSON data endpoint, verified 2026-12-09) |
| `xcodebuild -exportArchive` with `destination` = `upload` | Agent after approval, or CI | `xcodebuild -exportArchive -archivePath build/<App>.xcarchive -exportPath build/export -exportOptionsPlist <existing reviewed ExportOptions.plist>` | `destination=upload` uploads; `export` (default) only writes an IPA. Keys in `${CLAUDE_PLUGIN_ROOT}/platforms/ios-native/build-release.md` §5. Writing or editing `ExportOptions.plist` is guarded (safety rule 2); read the existing file and confirm `method`, `destination`, `manageAppVersionAndBuildNumber`, `testFlightInternalTestingOnly` before running. The guard hook asks for every `-exportArchive` |
| Transporter app | User | Open Transporter (Mac App Store), sign in, add the IPA, Deliver | User-run; the agent supplies the IPA path and checksum |
| `xcrun altool` | Agent after approval, or CI | `xcrun altool --validate-app -f <ipa> -t ios <auth>` then `xcrun altool --upload-app -f <ipa> -t ios <auth>` | Auth without a password in the command: `--api-key <KEY_ID> --api-issuer <ISSUER_ID>` with the `.p8` placed by the user in one of the directories altool searches (`./private_keys`, `~/private_keys`, `~/.private_keys`, `~/.appstoreconnect/private_keys`, or `$API_PRIVATE_KEYS_DIR`), or `-u <apple-id> -p @keychain:<item>`. Never `-p <password>` in plain text. Flags from `xcrun altool --help`, altool 27.0.5 with Xcode 27.1, run locally 2026-12-09. The guard hook asks for every `altool` call |
| App Store Connect API | CI | Not covered here | Apple lists it as an upload option; endpoint details were not verified for this skill. Read Apple's API documentation before use |
| Xcode Cloud | Configured by the team | Workflow with a TestFlight/App Store post-action | Only if the project already uses it; not covered further |
| `eas submit -p ios` (Expo, third-party service by Expo) | Agent after approval, or user | `eas submit --platform ios --profile <profile>` | Uploads the IPA to App Store Connect; the build appears in TestFlight after processing; App Review submission is still done in App Store Connect. Non-interactive runs need an App Store Connect API key (or `ascApiKeyPath`, `ascApiKeyIssuerId`, `ascApiKeyId` in `eas.json`) and `ascAppId`. `eas build --auto-submit` also submits. Source: https://docs.expo.dev/submit/ios/ (verified 2026-12-09). Guarded (`eas submit`) |
| `flutter build ipa` then upload | Agent/user | Build per the Flutter adapter, then Transporter, Organizer or `altool` with the IPA from `build/ios/ipa/` | `flutter build ipa` itself does not upload |
| fastlane `upload_to_testflight` (alias `pilot`), third-party, optional | Agent after approval, or CI | Project's existing lane | `api_key_path` takes an App Store Connect API key JSON file (path by name only). Defaults: `distribute_external` false; `submit_beta_review` true. Source: https://docs.fastlane.tools/actions/upload_to_testflight/ (verified 2026-12-09). Guarded |
| fastlane `upload_to_app_store` (alias `deliver`), third-party, optional | Agent after approval, or CI | Project's existing lane | Defaults: `submit_for_review` false, `phased_release` false; `automatic_release` releases after approval (G8). Read the lane: if it sets `submit_for_review` or `automatic_release`, the run is also a `submit` (G7) or `release` (G8) action and needs that approval too. Source: https://docs.fastlane.tools/actions/upload_to_app_store/ (verified 2026-12-09). Guarded |

## Before running any path
1. Approval record matches gate G7, action `upload`, version, build number, artifact path and SHA-256 (`shasum -a 256 <ipa>`).
2. Artifact built from the release commit recorded in `docs/release/IOS-CHECKLIST.md`.
3. Secrets: name the environment variable, key ID variable or keychain item used; never print values. If the key file is missing, the user places it; the agent does not create or download keys.
4. State what is irreversible: the build number is consumed once uploaded.

## After upload
- Record tool output excerpt (no tokens), time and the delivery identifier if shown.
- The user confirms in App Store Connect → the app → TestFlight that the build finished processing; record "Reported by user" or the tool's own status output. With altool, `xcrun altool --build-status --delivery-id <id> <auth>` reports processing status (read-only, but the guard hook still asks because it matches `altool`).
- Update `tracking/RELEASE-STATUS.md` (iOS build, stage `SUBMITTED` only after App Review submission; after upload alone keep `READY` and note "uploaded").

## Sources
- https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds
- https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases
- https://docs.expo.dev/submit/ios/
- https://docs.fastlane.tools/actions/upload_to_testflight/
- https://docs.fastlane.tools/actions/upload_to_app_store/
- `xcrun altool --help` (altool 27.0.5, Xcode 27.1, run locally 2026-12-09)
