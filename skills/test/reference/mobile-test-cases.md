# Mobile test case catalogue

Use this list to make sure the strategy and each feature's tests cover mobile-specific risks. Pick the cases that apply to the scope; mark the others "N/A — <reason>". Platform tools and commands come from `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/testing.md`, not from this file.

## Test layers
| Layer | Proves | Does not prove |
|---|---|---|
| Unit | Logic in isolation (formatters, reducers, view models, validators) | Wiring, platform behaviour |
| Component / widget | A screen or component renders states correctly (loading, empty, error, content) | Navigation, native bridges |
| Integration | Modules work together (API client with a mock server, persistence with a real local database, bridge or plugin with a fake native side) | Real device behaviour |
| End-to-end / UI | User flows on a running app (simulator, emulator or device) | Behaviour on OS versions or devices not in the run |
| Manual device check | Hardware and OS features (camera, biometrics, push, background limits), real network conditions, perceived quality | Anything not repeated each release unless scripted |

For hybrid apps (Capacitor) and cross-platform apps (React Native, Flutter), test shared code once at the unit layer, and test each native shell (iOS, Android) at the E2E and device layers.

## Scenario catalogue
### Network
- Offline at launch; going offline mid-request; coming back online (queued writes sent once, no duplicates).
- Slow or lossy network: timeouts surface a retry path, spinners do not hang forever.
- Server errors (4xx, 5xx, malformed body), expired token during a request (refresh then retry once).

### Permissions
For each runtime permission the feature uses (camera, location, notifications, photos, contacts, microphone, Bluetooth…):
- First request: granted, denied.
- Previously denied: the app explains and offers the system settings path.
- Revoked while the app is in the background, then resumed.
- Limited or approximate grants where the OS offers them (for example limited photo access, approximate location).

### Deep links and notifications
- Universal Link / App Link / custom scheme opens the right screen from cold start and from background.
- Link to a screen that needs sign-in: sign-in then continue to the target.
- Malformed or unknown link: safe fallback, no crash.
- Push notification tap from cold start, background and foreground.

### Lifecycle
- Background and resume during a form, a network request, media capture and a payment or auth flow.
- Process death while in background (Android "Don't keep activities", iOS memory pressure): state restored or safely reset.
- Rotation and multi-window / split view where supported; interruptions (call, alarm, system dialog).

### Upgrade and data
- Install previous store version, create data, upgrade to the candidate: data migrated, user still signed in (or signed out by design).
- Fresh install with no data. Sign out then sign in as another user: no data from the first user shown.
- Account deletion flow (if accounts exist) removes local data.

### Presentation
- Locales the app supports, plus a long-text locale and a right-to-left locale if supported.
- Dark mode, largest dynamic type / font scale, small and large screens, tablet and foldable if supported.

## Accessibility checks
Sources: https://developer.apple.com/videos/play/wwdc2023/10035/ , https://developer.android.com/guide/topics/ui/accessibility/testing , https://www.w3.org/TR/WCAG22/ (verified 2026-12-09, from `docs/research/mobile-platform-research.md`).
| Platform | Automated | Manual |
|---|---|---|
| iOS (native, and native shells of hybrid apps) | `XCUIApplication.performAccessibilityAudit()` in UI tests; Accessibility Inspector audit | VoiceOver pass of each flow in scope |
| Android | Compose testing APIs; Accessibility Scanner, Compose UI Check, Play pre-launch report (analysis) | TalkBack, Switch Access, Voice Access passes |
| All | Labels on interactive elements, touch target size, contrast, focus order, no information by colour alone | Map findings to WCAG 2.2 success criteria where relevant |

Manual passes performed by the user are recorded as "Reported by user", with date and device.

## Device and OS matrix rules
- Lowest row: the project's minimum supported OS version, read from build files (`IPHONEOS_DEPLOYMENT_TARGET`, `minSdk`, or the framework's config). Highest row: the newest OS the toolchain supports.
- Include at least one low-memory or low-end Android device class if Android is a target.
- Mark each row Simulator/Emulator or Real device. Push, biometrics, camera quality, background execution limits and performance need real devices.
- Results apply only to the rows actually run.
