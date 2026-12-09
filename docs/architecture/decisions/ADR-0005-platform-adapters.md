# ADR-0005: Platform adapters as on-demand reference modules

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
Five platforms are supported (Capacitor, React Native, Flutter, native iOS, native Android). Loading all platform knowledge into every session wastes context. The user asked for full depth on **Capacitor, React Native and native iOS (Swift/SwiftUI)**.

## Decision
- `platforms/<id>/` holds an `ADAPTER.md` (detection signals, commands, conventions, file index) plus topic files (`build-release.md`, `native-integration.md`, `testing.md`, `security.md`, `troubleshooting.md`, ...).
- `scripts/detect-platform.sh` identifies the platform(s). Skills then read only the matching adapter files, referenced as `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/...`.
- Depth tiers: **Tier 1** (full topic set and fixtures): capacitor, react-native, ios-native. **Tier 2** (correct and essential): flutter, android-native. Android *store release* is Tier 1 because Capacitor and React Native apps ship to Google Play.
- Version numbers and store policies are written with source URL and verification date, and skills must re-verify them before a real release.

## Consequences
- Adding a platform means adding a folder and a detection rule. Core skills do not change.
- Hybrid apps (e.g. Capacitor with custom native code) load several adapters.
