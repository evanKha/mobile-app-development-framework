# Store listing

_Target path: `docs/release/STORE-LISTING.md` · Updated for release x.y.z on YYYY-MM-DD · Owner: release-manager_

<!--
Filled by /mobile:app-store-preparation. Drafts only: the user enters or approves text in App Store Connect and Play Console.
Limits below were verified 2026-12-09 at the URLs listed. Re-verify on the release day and update the "Verified" column.
Never put real account passwords in this file. Demo accounts are referenced by the name of the secret store entry that holds them.
-->

## 1. Apple App Store (per locale: <locale>)
| Field | Limit | Draft | Length | Verified (URL, date) |
|---|---|---|---|---|
| Name | 2–30 characters | | | https://developer.apple.com/help/app-store-connect/reference/app-information/app-information, 2026-12-09 |
| Subtitle | 30 characters | | | same |
| Promotional text | 170 characters; can change without a new submission | | | https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information, 2026-12-09 |
| Description | 4000 characters, plain text | | | same |
| Keywords | 100 bytes; each keyword more than two characters | | | same |
| What's New | 4000 characters; required for every version after the first | | | same |
| Support URL | Must include protocol; leads to real contact information | | | same |
| Marketing URL | Optional; must include protocol | | | same |
| Privacy policy URL | Required for iOS apps | | | app-information page, 2026-12-09 |
| Copyright | e.g. "2026 Example, Inc." | | | platform-version-information page |
| Primary / secondary category | | | | |
| Age rating | From the questionnaire: 4+, 9+, 13+, 16+, 18+ (Unrated cannot be published on the App Store) | answers in §4 | | https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions, 2026-12-09 |

Keyword byte count: multi-byte scripts use more than one byte per character. Count bytes, not characters.

### Screenshots (Apple)
Source: https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications (verified 2026-12-09). 1–10 per device size, `.jpeg`/`.jpg`/`.png`, no alpha or transparency.

| Device class | Required? | Accepted sizes (portrait) | Files | Status |
|---|---|---|---|---|
| iPhone with Dynamic Island (medium display) | Yes, at least one | 1179 x 2556 or 1206 x 2622 (or landscape equivalents) | | |
| iPad 13-inch | Yes if the app supports iPadOS | 2064 x 2752 or 2048 x 2732 (or landscape equivalents) | | |
| Other sizes | Optional; scaled from the sizes above when the UI is consistent | see source | | |

App previews (video): <!-- optional; record specs from the official page if used -->

## 2. Google Play (per language: <language>)
| Field | Limit | Draft | Length | Verified (URL, date) |
|---|---|---|---|---|
| App name | 30 characters | | | https://support.google.com/googleplay/android-developer/answer/9859152, 2026-12-09 |
| Short description | 80 characters (required) | | | same |
| Full description | 4,000 characters | | | same |
| Release notes | 500 Unicode characters per language | | | https://support.google.com/googleplay/android-developer/answer/9859348, 2026-12-09 |
| App icon | 512 x 512 px, 32-bit PNG with alpha, max 1024 KB | | | https://support.google.com/googleplay/android-developer/answer/9866151, 2026-12-09 |
| Feature graphic | Required; 1024 x 500 px, JPEG or 24-bit PNG without alpha | | | same |
| Privacy policy URL | Required with the Data safety form | | | https://support.google.com/googleplay/android-developer/answer/10787469 |
| Category, contact email, website | | | | |

Character limits apply to both full-width and half-width characters (answer/9859152).

### Screenshots (Google Play)
Source: https://support.google.com/googleplay/android-developer/answer/9866151 (verified 2026-12-09). JPEG or 24-bit PNG without alpha; up to 8 per device type; at least two across device types to publish.

| Device type | Rule | Files | Status |
|---|---|---|---|
| Phone | 2–8 screenshots, up to 8 MB each, each side 320–3,840 px, long side at most 2.3x the short side | | |
| Tablet | If the app supports tablets; rules per source page on the day | | |
| Foldables / other form factors | Per source page | | |

## 3. Review access (both stores)
| Item | Apple (App Review information) | Google (App content → Sign-in details) |
|---|---|---|
| Demo account needed? | yes / no | yes / no |
| Where the credentials are kept | <secret store entry name>; the user types them into the console | <secret store entry name> |
| Account never expires, works from any location, bypasses 2-step / OTP | ☐ | ☐ |
| One account per role (e.g. buyer / seller) | ☐ | ☐ |
| Backend live and reachable during review | ☐ | ☐ |
| Notes for the reviewer (Apple: up to 4000 bytes; Google: English) | draft below | draft below |

Reviewer notes draft (no credentials in this file):
-

Sources: https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information, https://developer.apple.com/app-store/review/guidelines/ (2.1), https://support.google.com/googleplay/android-developer/answer/15748846 (verified 2026-12-09).

## 4. Content and age rating
| Store | Questionnaire | Answers prepared (summary, no guesses) | Result | Date |
|---|---|---|---|---|
| Apple | Age rating questionnaire in App Store Connect | | | |
| Google | IARC questionnaire in Play Console | | | |

## 5. Export compliance (Apple)
- `ITSAppUsesNonExemptEncryption` in Info.plist: not set | `NO` | `YES` (+ `ITSEncryptionExportComplianceCode`)
- Basis for the answer: <!-- list encryption used by the app and SDKs; the user or their legal adviser decides whether it is exempt. Do not decide it for them. -->
- Source: https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption (verified 2026-12-09). If the key is absent, App Store Connect asks the export compliance questions on every upload.
