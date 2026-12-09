# iOS deployment: TestFlight, submission, release and phased release

Verified: 2026-12-09 against the sources listed in each section.

These steps happen in the App Store Connect web UI. The agent does not sign in to App Store Connect: it gives the user the exact steps, states what each step does and whether it can be undone, and records what the user reports ("Reported by user", with time). Each step that changes who can get the build needs its own approval record (gate in brackets).

## TestFlight [G7]
Facts (https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/, verified 2026-12-09):
- Internal testing: up to 100 App Store Connect users with access to the app's content.
- External testing: up to 10,000 people. When the first build is added to an external group it is sent to App Review; "A review is required only for the first build. Subsequent builds may not require a full review." Testing starts once approved.
- Provide test information (beta app description, what to test, feedback email) before external testing; export compliance documentation may be needed (see Apple's "Cryptography and US export compliance").
- A build can be tested for up to 90 days, then becomes unavailable to testers.

Procedure:
1. Confirm the build finished processing (from `upload` mode).
2. Internal round first: the user adds the build to an internal group. Record group name and time.
3. External round only after the internal round has evidence (qa-engineer report or user report) and test information + export compliance answers from `/mobile:app-store-preparation` are ready. The user adds the build to the external group; record whether beta review was triggered and its result.
4. Record tester feedback that blocks release as `BUG-NNN` (via `/mobile:bugfix` when the user wants it tracked).
5. Note the 90-day expiry date of the build in `docs/release/IOS-CHECKLIST.md` if testing is long-running.

## Submit for App Review [G7]
Facts (https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-for-review, verified 2026-12-09):
- Each platform has one app version submission under review at a time; platforms are submitted separately.
- Submissions may not be reviewed in the order submitted.
- Review information (notes, contact, demo account) goes in the App Review information section of the version.

Before asking G7 for `submit`:
- G6 recorded as passed; the build attached to the version is the approved build number.
- Metadata, screenshots, App Privacy, age rating, review notes and demo account instructions from `/mobile:app-store-preparation` are complete. Demo account credentials are entered by the user in App Store Connect, never stored in the repo or chat.
- Release option chosen (next section). Default: manual.

The user selects the build on the version page, fills or confirms the remaining fields and submits. Record the submission time; set `tracking/RELEASE-STATUS.md` stage `SUBMITTED`, then `IN_REVIEW` when the user reports it. A rejection is recorded with Apple's message summary and routed to `/mobile:bugfix` or `/mobile:app-store-preparation`.

## Release option [chosen at submission; G8 if automatic]
From https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/select-an-app-store-version-release-option (verified 2026-12-09), set in the version's "App Store Version Release" section:
| Option | Effect | Framework rule |
|---|---|---|
| Manually release this version | After approval the status becomes Pending Developer Release; someone clicks **Release This Version** and confirms. Apple notes it may take up to 24 hours to appear | Default. Release is a separate G8 decision |
| Automatically release this version | Released when approved | Approving the submission also approves the release: ask G7 and G8 together, explicitly, before submit |
| Automatically release after App Review, no earlier than <date> | Released on approval but not before the date | Same as automatic: G7 + G8 before submit |
Apple sends a reminder if a version stays in Pending Developer Release for more than 30 days. Each platform's version is released separately.

## Release [G8]
1. Version status is Pending Developer Release (user reports it).
2. G8 evidence: `docs/release/ROLLBACK-PLAN.md` exists for this version, monitoring is set up (`/mobile:monitor` thresholds come from the rollback plan), phased release decision recorded.
3. The user clicks Release This Version and confirms. Record time; stage `ROLLING_OUT` (phased) or `RELEASED`.

## Phased release [G8 for each change]
Facts (https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/, verified 2026-12-09):
- For version updates. Selected when submitting the update ("Release update over a 7-day period using phased release") while the version is in Prepare for Submission, Waiting for Review, In Review, Pending Developer Release or a rejected state. The page describes version updates only: do not plan phased release for a first version.
- Schedule for users with automatic updates on eligible devices: day 1 1%, day 2 2%, day 3 5%, day 4 10%, day 5 20%, day 6 50%, day 7 100%.
- Anyone can still download the update manually from the App Store during the phased release. Phased release limits exposure through automatic updates only.
- Pause: up to 30 days in total, no limit on the number of pauses; a resumed release continues from the day it stopped.
- **Release to All Users** ends the phased release and makes the update available to all automatic-update users.
- If the app is removed from sale, phased release stops and is not available for that version again.

Sub-actions of `phased` mode:
| Sub-action | User step | When | Reversible |
|---|---|---|---|
| enable | Select the phased release option on the version and Save (before release) | Planned in the release plan | Can be changed before release |
| `pause` | Version page → Phased Release for Automatic Updates → Pause Phased Release → Save | A `/mobile:monitor` threshold from the rollback plan is breached, or the user decides | Yes, resume within the 30-day total |
| `resume` | Same section → resume → Save | Cause understood and mitigated | Yes, pause again |
| `all-users` | Release to All Users | Monitoring clean and the user decides to finish early | No |

Pausing does not remove the update from devices that already have it. Mitigation beyond pause: server-side flags and a hotfix version through `/mobile:release` (hotfix path).

## Unverified
- App Store Connect API endpoints for TestFlight groups, submission, release and phased release: not read for this skill. Verify in Apple's API documentation before automating any of these steps.
- Typical review durations: not stated on the pages read. Do not promise dates.

## Sources
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/
- https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-for-review
- https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/select-an-app-store-version-release-option
- https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/
