# Privacy declarations

_Target path: `docs/release/PRIVACY-DECLARATIONS.md` · Reviewed for release x.y.z on YYYY-MM-DD · Owner: release-manager, with security-reviewer_

<!--
Worksheet for Apple App Privacy details, the iOS privacy manifest and Google Play Data safety.
Every row comes from code, configuration or SDK documentation that was read (cite file:line or the SDK doc URL).
Unknown SDK behaviour is an open item, never a guess. The user enters the final answers in the consoles.
-->

## 1. Data inventory (source of truth for both stores)
| Data type | Collected by (app code file:line / SDK name + version) | Purpose | Linked to user? | Used for tracking? | Shared with third parties? | Optional for user? | Encrypted in transit? | Deletable on request? | Evidence |
|---|---|---|---|---|---|---|---|---|---|

Open items (unknown collection):
| SDK / area | Question | Asked whom | Status |
|---|---|---|---|

## 2. Third-party SDKs
| SDK | Version (lockfile) | Ships privacy manifest? (iOS) | Data it collects (per its docs, URL) | Disclosed above? |
|---|---|---|---|---|

## 3. iOS privacy manifest (`PrivacyInfo.xcprivacy`)
Source: https://developer.apple.com/documentation/bundleresources/privacy-manifest-files (verified 2026-12-09 in the framework research notes; re-verify).

| Target (app / extension) | File path | `NSPrivacyTracking` | `NSPrivacyTrackingDomains` | `NSPrivacyCollectedDataTypes` matches §1? | `NSPrivacyAccessedAPITypes` with reasons | Result |
|---|---|---|---|---|---|---|

## 4. Apple App Privacy details (App Store Connect)
Source: https://developer.apple.com/app-store/app-privacy-details/ — required for new apps and updates, must include third-party SDK data, can change without a new build.

| Data type (Apple category) | Linked to user | Used for tracking | Purposes | From §1 rows |
|---|---|---|---|---|

- Tracking (App Tracking Transparency prompt shown?): yes / no, evidence:
- Entered in App Store Connect by: user, on YYYY-MM-DD

## 5. Google Play Data safety form
Source: https://support.google.com/googleplay/android-developer/answer/10787469 — required for all published apps including closed/open testing and apps that collect no data; privacy policy link required; SDK collection must be disclosed. Internal-testing-only apps are exempt.

| Data type (Play category) | Collected | Shared | Required or optional | Purposes | From §1 rows |
|---|---|---|---|---|---|

<!-- Use the categories and questions shown in the Play Console form on the day; do not add answers the form does not ask. -->

- Data encrypted in transit: yes / no, evidence:
- Data deletion questions (account deletion, web link): see §6
- Entered in Play Console by: user, on YYYY-MM-DD

## 6. Account deletion and login
| Requirement | Applies? | Evidence (screen, file:line, URL) | Result |
|---|---|---|---|
| Apple 5.1.1(v): account creation → in-app account deletion | | | |
| Apple 4.8: third-party/social login for the primary account → equivalent login option with the listed privacy properties, unless an exception applies | | | |
| Google: in-app path to delete account and associated data | | | |
| Google: web link where users can request account and data deletion without reinstalling; shows the app or developer name as on Google Play | | | |
| Google: Data safety form declares account deletion and the web link | | | |
| Retained data after deletion disclosed in the privacy policy (reason: security, fraud, legal) | | | |

Sources: https://developer.apple.com/app-store/review/guidelines/, https://support.google.com/googleplay/android-developer/answer/13327111 (verified 2026-12-09).

## 7. Privacy policy
- URL: 
- Matches §1 (reviewed on YYYY-MM-DD by): 
- Reachable without login: ☐

## 8. Change log
| Date | Release | Change | Reason |
|---|---|---|---|
