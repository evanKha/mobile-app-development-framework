---
name: app-store-preparation
description: Prepares App Store and Google Play store presence for a release - listing metadata drafts within verified field limits, screenshot and feature graphic checklist per required device class, Apple App Privacy and Google Play Data safety worksheets built from a code and SDK data inventory, iOS privacy manifest check, age rating and IARC content rating inputs, App Review notes and demo account instructions (credentials never stored in the repo), compliance checks for account deletion (Apple 5.1.1(v), Play account deletion policy) and login options (Apple 4.8), and the export compliance question (ITSAppUsesNonExemptEncryption). Store rules are re-verified on the day. Feeds gate G6. Use for "store listing", "app description", "screenshots", "App Privacy", "Data safety", "privacy nutrition label", "content rating", "review notes", "demo account", "export compliance", "account deletion requirement".
argument-hint: "[all | listing | screenshots | privacy | rating | review-access | compliance] [ios | android]"
---

# /mobile:app-store-preparation

## Purpose
Make the store-facing parts of a release correct and consistent with the app's actual behaviour, so review is not blocked by metadata, privacy or access problems. The skill drafts and checks; the user enters or approves everything in App Store Connect and Play Console.

## When to use
- Use: from `/mobile:release` before G6; before a first store submission; when data collection, SDKs, login or account features change; when a store rejects a submission for metadata or privacy reasons.
- Do not use: to build, upload or submit (`/mobile:ios-deployment`, `/mobile:android-deployment`, `/mobile:deploy`); for a full security review (`/mobile:security`); for marketing strategy or competitor research (`/mobile:research`).

## Inputs
- `$ARGUMENTS`: area (`all` default, `listing`, `screenshots`, `privacy`, `rating`, `review-access`, `compliance`) and optional platform (`ios`, `android`; default: detected platforms).
- Release version from `tracking/RELEASE-STATUS.md`; locales the app ships in; screenshot files location; whether login is required; Play developer account type (personal or organisation) for the first production release. Ask only for what files cannot answer. Never ask for passwords.

## Context to load
1. `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`, `${CLAUDE_PLUGIN_ROOT}/shared/evidence-and-verification.md`.
2. `${CLAUDE_SKILL_DIR}/reference/apple-app-store.md` and/or `${CLAUDE_SKILL_DIR}/reference/google-play.md` for the platforms in scope.
3. Templates: `${CLAUDE_PLUGIN_ROOT}/templates/release/STORE-LISTING.md`, `${CLAUDE_PLUGIN_ROOT}/templates/release/PRIVACY-DECLARATIONS.md`.
4. Existing `docs/release/STORE-LISTING.md`, `docs/release/PRIVACY-DECLARATIONS.md`, `docs/release/RELEASE-PLAN-<version>.md`, `docs/audit/SECURITY.md`, `docs/product/PRD.md` (product description and audience), `CHANGELOG.md`.
5. Platforms (`.mobile-framework/config` `platforms=` or `"${CLAUDE_PLUGIN_ROOT}/scripts/detect-platform.sh" --target .`) and `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/security.md` for privacy manifest and permission specifics.

## Workflow
1. **Re-verify sources.** Open every official page the chosen areas rely on (URLs in the reference files) and record "verified <today>" next to each rule in the documents. A page that cannot be read → the rule is Unverified and the item stays open.
2. **Listing (`listing`).** Draft name, subtitle, descriptions, keywords, promotional text, URLs per locale from the PRD and CHANGELOG. Measure every field with a command (characters; Apple keywords in bytes) and record the length. Check URLs respond (`curl -sI`, status code recorded). No claims the app cannot back up; no competitor names.
3. **Screenshots (`screenshots`).** List required device classes per store, then check each provided file's dimensions, format and alpha with a read-only command. Report missing classes. Do not generate or edit images unless the user asks.
4. **Privacy (`privacy`).** Build the data inventory in PRIVACY-DECLARATIONS §1 from code and SDKs (file:line, SDK docs URL); delegate evidence gathering to `/mobile:security privacy`. Derive Apple App Privacy, privacy manifest and Play Data safety answers from that inventory only. Unknown SDK collection is an open item, never a guessed answer.
5. **Rating (`rating`).** Prepare inputs for Apple's age rating questionnaire and Play's IARC questionnaire from the app's actual content and features, with evidence. The user answers in the consoles.
6. **Review access (`review-access`).** Decide whether review needs a login; write reviewer notes and instructions; confirm a demo account exists that does not expire, bypasses 2-step/OTP for Play, covers each role, and that the backend is live. Record only the secret-store entry name holding the credentials.
7. **Compliance (`compliance`).** Account deletion (Apple 5.1.1(v); Play in-app path, web link and Data safety answers), login options (Apple 4.8), Play closed-test requirement for new personal accounts, export compliance facts for the user's decision. Each item gets PASSED / FAILED / NOT RUN with evidence (screen path in a named build, URL status, file:line).
8. **Summarise** open items as G6 blockers for `/mobile:release`, and tasks for missing app features (for example in-app account deletion) via `/mobile:feature`.

## Agent delegation
- `mobile:release-manager`: listing drafts, worksheets, compliance checklist, summary.
- `mobile:security-reviewer` through `/mobile:security privacy`: data inventory, SDK collection, privacy manifest evidence.
- `mobile:ios-specialist` / `mobile:android-specialist`: Info.plist keys, purpose strings, manifest permissions, export compliance facts.
- `mobile:technical-writer`: listing and release-notes wording on request.
- `mobile:ui-ux-designer`: screenshot content plan on request.

## Artifacts
- `docs/release/STORE-LISTING.md` (listing, screenshots, review access, ratings, export compliance).
- `docs/release/PRIVACY-DECLARATIONS.md` (inventory, manifest, App Privacy, Data safety, account deletion).
- BACKLOG tasks for gaps the user wants tracked.

## Validation
- Every drafted field has a measured length within the limit verified today.
- Every required screenshot class has at least one checked file, or is listed as missing.
- Every privacy answer traces to an inventory row with evidence; no inventory row is unaddressed in either store's worksheet; open SDK questions are listed.
- Account deletion, login and review access items each have a result word and evidence.
- No credentials, tokens or personal data in any file.

## Safety
Follows `${CLAUDE_PLUGIN_ROOT}/shared/safety-rules.md`. Does not log in to, or change anything in, App Store Connect or Play Console; the user enters the answers. Never stores demo account passwords in the repo or chat. Does not make legal determinations (export compliance, regional rules): presents evidence and the official question for the user's decision. Never invents store rules, ratings or SDK behaviour. Info.plist or manifest edits (for example adding `ITSAppUsesNonExemptEncryption`) are code changes agreed with the user.

## Documentation updates
- The artifacts above, with verification dates.
- `tracking/RELEASE-STATUS.md`: open store-preparation items for the current release.
- `tracking/BACKLOG.md` and `tracking/BLOCKERS.md` for gaps that block G6.

## Completion report
Use `${CLAUDE_PLUGIN_ROOT}/shared/completion-report.md`: areas covered per platform, sources re-verified (URL, date), field-length table summary, screenshot classes present/missing, privacy inventory counts and open SDK questions, compliance results, and the items blocking G6.
