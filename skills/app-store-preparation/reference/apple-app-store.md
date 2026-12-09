# Apple App Store preparation checklist

Facts verified 2026-12-09 at the URL given in each row. Re-read each source on the release day and record the date in `docs/release/STORE-LISTING.md` / `PRIVACY-DECLARATIONS.md`; if a page changed, the page wins.

## 1. Metadata (App Store Connect)
| Field | Rule | Source |
|---|---|---|
| Name | 2–30 characters | https://developer.apple.com/help/app-store-connect/reference/app-information/app-information |
| Subtitle | Up to 30 characters | same |
| Privacy policy URL | Required for iOS apps | same |
| Age rating | Required; generated from the questionnaire; values 4+, 9+, 13+, 16+, 18+; an Unrated app cannot be published on the App Store; some regions use their own values | https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions |
| Promotional text | Up to 170 characters; can be updated without a new submission | https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information |
| Description | Up to 4000 characters, plain text (no HTML) | same |
| Keywords | Up to 100 bytes; each keyword longer than two characters | same |
| What's New | Up to 4000 characters; required for every version after the first | same |
| Support URL | Required; include the protocol; must lead to real contact information | same |
| Marketing URL | Include the protocol | same |
| Copyright | e.g. "2026 Example, Inc." (the © symbol is added automatically) | same |

Checks: count characters (keywords: bytes) with a command, not by eye; no placeholder text, empty websites or temporary content (Guideline 2.1(a), https://developer.apple.com/app-store/review/guidelines/); URLs load (`curl -sI <url>` read-only; record the status code).

## 2. Screenshots
Source: https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
- 1 to 10 screenshots per device size; `.jpeg`, `.jpg` or `.png`; no alpha channel or transparency.
- Required: at least one for **iPhone with Dynamic Island (medium display)** (portrait 1179 x 2556 or 1206 x 2622, or the landscape equivalents); at least one for **iPad 13-inch** if the app supports iPadOS (portrait 2064 x 2752 or 2048 x 2732, or landscape equivalents).
- When the UI is consistent across sizes and localizations, screenshots for the highest required resolution are scaled down for smaller sizes. Supply other sizes only for exact control.
- Check every file: dimensions and alpha with `sips -g pixelWidth -g pixelHeight -g hasAlpha <file>` (macOS, read-only). Record results per file.
- Content: screenshots show the current build's real UI. Do not show features absent from this version.
- App previews (video) are optional; if used, read the current preview specifications page before preparing them (not verified here).

## 3. App Review information
Source: https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information and Guideline 2.1.
- Contact name, email, phone (international format with `+` and country code). Not visible to customers.
- Sign-in required → demo account user name and password entered **by the user** in App Store Connect. The demo account must not expire. Extra accounts go in Notes. If the app uses a single sign-on service, include that service's demo login.
- Notes: up to 4000 bytes; app-specific settings, test registration or account details, test stream URL if streaming video over cellular.
- Guideline 2.1(a): include demo account info and keep the backend live during review; a built-in demo mode instead of a demo account needs Apple's prior approval.
- Framework rule: credentials are never written to the repo, chat or these notes drafts. STORE-LISTING records only the name of the secret store entry.

## 4. Export compliance
Source: https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption
- `ITSAppUsesNonExemptEncryption` (Boolean, Info.plist). `NO`: the app, including linked third-party libraries, uses no encryption or only exempt encryption. `YES`: non-exempt encryption; usually also `ITSEncryptionExportComplianceCode` with a code Apple provides after reviewing documentation.
- Key absent: App Store Connect asks the export compliance questionnaire on every upload of a new version.
- The agent lists the encryption it finds (TLS via system APIs, crypto libraries, SDKs) with file:line evidence. **The user decides** which value applies; the agent does not give a legal determination. Adding the key to Info.plist is a code change agreed with the user.

## 5. Privacy
Sources: https://developer.apple.com/app-store/app-privacy-details/, https://developer.apple.com/documentation/bundleresources/privacy-manifest-files, https://developer.apple.com/support/third-party-SDK-requirements/ (research notes, verified 2026-12-09).
- App Privacy details: required for new apps and updates; include third-party SDK data; can change without a new build. Answers come from PRIVACY-DECLARATIONS §1, filled with `/mobile:security privacy` evidence.
- Privacy manifest `PrivacyInfo.xcprivacy` for the app and each extension; keys `NSPrivacyTracking`, `NSPrivacyTrackingDomains`, `NSPrivacyCollectedDataTypes`, `NSPrivacyAccessedAPITypes`. Collected data types must agree with App Privacy answers.
- Listed third-party SDKs need their own privacy manifest (and signature when shipped as binaries).
- Purpose strings exist for every permission the app requests (checked in `/mobile:ios-deployment readiness`).

## 6. Guideline checks relevant to most apps
Source: https://developer.apple.com/app-store/review/guidelines/
| Guideline | Check |
|---|---|
| 5.1.1(v) | Account creation in the app → account deletion offered within the app. Without significant account-based features, the app works without login |
| 4.8 | Third-party or social login for the primary account → also offer an equivalent login service that limits data to name and email, lets users keep their email private, and does not collect interactions for advertising without consent. Exceptions: own account system only, alternative marketplace login, education/enterprise accounts, government or industry-backed eID, client apps for a specific third-party service |
| 2.1 | Final build, working URLs, demo account or approved demo mode, backend live |

Other guidelines (payments, user-generated content, kids category, health) apply by app type: read the relevant section on the day and record it; do not summarise from memory.
