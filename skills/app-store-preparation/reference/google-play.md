# Google Play preparation checklist

Facts verified 2026-12-09 at the URL given in each row. Re-read each source on the release day and record the date in `docs/release/STORE-LISTING.md` / `PRIVACY-DECLARATIONS.md`; if a page changed, the page wins.

## 1. Store listing text
| Field | Rule | Source |
|---|---|---|
| App name | Up to 30 characters; one localized name per language | https://support.google.com/googleplay/android-developer/answer/9859152 |
| Short description | Up to 80 characters; required to publish the listing | same; https://support.google.com/googleplay/android-developer/answer/9866151 |
| Full description | Up to 4,000 characters | https://support.google.com/googleplay/android-developer/answer/9859152 |
| Character counting | Limits apply to full-width and half-width characters alike | same |
| Release notes | Up to 500 Unicode characters per language | https://support.google.com/googleplay/android-developer/answer/9859348 |

Avoid repetitive or irrelevant keywords in title and descriptions (Play metadata policy; read https://support.google.com/googleplay/android-developer/answer/9898842 on the day before writing listing text).

## 2. Graphics
Source: https://support.google.com/googleplay/android-developer/answer/9866151
| Asset | Rule |
|---|---|
| App icon | 512 x 512 px, 32-bit PNG with alpha, max 1024 KB |
| Feature graphic | Required; 1024 x 500 px; JPEG or 24-bit PNG without alpha |
| Screenshots | JPEG or 24-bit PNG without alpha; up to 8 per device type; at least two across device types to publish |
| Phone screenshots | 2–8, up to 8 MB each, each side 320–3,840 px, long side at most 2.3 times the short side |
| Other form factors (tablet, foldables, XR) | Only if supported; rules per the source page on the day |

Check every file's dimensions and alpha with a read-only command (`sips` on macOS, or `file` / `identify` if installed). Record results per file.

## 3. App content declarations (Play Console → App content)
| Declaration | Rule | Source |
|---|---|---|
| Data safety form | Required for all published apps, including closed and open testing and apps that collect no data; privacy policy link required; include SDK data collection. Apps only on internal testing are exempt | https://support.google.com/googleplay/android-developer/answer/10787469 |
| Data deletion questions | Every developer answers them; apps that allow account creation disclose whether account deletion is offered and give the web link | https://support.google.com/googleplay/android-developer/answer/13327111 |
| Content rating | IARC rating from the Play Console questionnaire, required for every app | https://support.google.com/googleplay/android-developer/answer/9898843 |
| Sign-in details for review | Required when all or part of the app is restricted by login, membership, location or other authentication; credentials accessible at all times, reusable, valid from any location; in English; bypass 2-step verification / OTP; extra access details for content behind a paywall | https://support.google.com/googleplay/android-developer/answer/15748846 |

Other App content items (ads, target audience, news, government apps, financial features, health) apply by app type: read the current Play Console page and policy on the day; do not answer from memory.

## 4. Account deletion policy
Source: https://support.google.com/googleplay/android-developer/answer/13327111
- Applies to apps that let users create an account, in the app or through a flow the app opens outside it, even if some features work without an account.
- In-app path to delete the account and associated data, easy to find (for example account settings).
- A web link where users can request account and data deletion without the app; the page must load, show the app or developer name as on Google Play, and make the deletion path prominent. Extra steps (for example cancelling a subscription first) must be explained with a support path.
- Associated data is deleted with the account; data kept for security, fraud prevention or legal reasons must be disclosed (for example in the privacy policy). Ask service providers to delete data they hold.
- Exemptions on the page: permanently private apps, enterprise device management apps; non-mobile apps (TV, Wear OS) need only the web option.
- Evidence to record: the screen path in the app (with build), the web URL and its HTTP status, the Data safety answers.

## 5. Production access and testing (first production release)
- Personal developer accounts created after 13 Nov 2023 need a closed test with at least 12 opted-in testers for at least 14 consecutive days before applying for production access (https://support.google.com/googleplay/android-developer/answer/14151465). Ask the user which account type the app uses; do not guess. Track the dates in `docs/release/ANDROID-CHECKLIST.md`.
- Target API level for new apps and updates: re-read https://developer.android.com/google/play/requirements/target-sdk on the day (checked in `/mobile:android-deployment readiness`).

## 6. Unverified here (check the official page before relying on it)
- Tablet and Chromebook screenshot requirements beyond the general rules above.
- Promo video requirements.
- Review durations and whether closed or open testing releases are reviewed.
