# Iter Vitae

*Every moment. Every milestone. Your journey.*

Free, privacy-first iOS habit, quit, countdown and count-up tracker. Original code and branding.

## Project identity
- **Custom bundle ID (sideloading):** `com.midsubspace.itervitae`
- SwiftUI, SwiftData, iOS 17+
- Version 1.0, latest successful build 8 (TestFlight installation, backup restore and Home Screen widget verified by owner) (CI assigns the workflow run number)
- No ads, subscriptions, purchases, mandatory accounts or tracker limits.
- Local-first, offline functionality.
- GitHub Actions macOS builds, unsigned IPA for sideloading; signed TestFlight distribution on main.

## Roadmap
### 1.0: Core
- [x] Unlimited habit trackers, live counters, custom start dates (including future starts with an automatic countdown-to-streak transition), names, icons, colors and presets
- [x] Estimated money and time saved, occurrences avoided, editable reset logging, streak history, longest and average completed streaks
- [x] Personal motivations, duration milestones, light/dark mode
- [x] Unlimited countdowns and count-ups, daily/weekly/monthly/yearly recurring events, combined countdown-to-count-up trackers
- [x] Custom event dates/times, all-day events, user-defined categories, pinned favorites, manual drag-to-reorder in the unfiltered dashboard
- [x] Configurable time display, date-derived history, percentage progress bars and full-screen counters
- [x] On-device SwiftData persistence, edit/archive/restore/delete, confirmation for destructive tracker deletion
- [x] GitHub Actions build workflow and calendar regression test source
- [ ] Custom photo or image backgrounds, saved custom dashboards and nested folders
- [ ] Device testing, accessibility review and 1.0 stable release confirmation

### 1.1: Reflection and reminders
- [ ] Daily motivational quotes, reward goals, check-ins, journal, craving and trigger tracking
- [ ] Progress charts, calendar history, custom reminders, event notifications and flexible recurrence intervals

### 1.2: Widgets and privacy
- [x] Small, medium and large configurable Home Screen widgets for habits and events (requires compatible App Group signing)
- [ ] Lock Screen widgets
- [x] JSON export/import, restore safety copies and optional daily local backups
- [ ] Face ID/PIN protection, CSV export

### 1.3: Advanced
- [ ] Optional iCloud sync, Apple Watch companion, advanced counter formatting, sharing cards
- [ ] Gradual reduction goals, combined savings dashboard, custom achievements, emergency motivation, advanced comparisons
- [ ] Apple Calendar and contact birthday integration, Live Activities subject to iOS limitations

## Technical principles
Persist dates and history rather than running background timers. Use calendar-aware recurrence and duration calculations. Preserve relapse history and support database migrations. No analytics by default. Avoid unsupported health claims and copied proprietary assets.

## Development log
- 2026-12-18: Selected Iter Vitae (Journey of Life); established project scope and proposed roadmap.
- 2026-12-18: Version 1.0 Build 1 source implementation and unsigned IPA workflow. Checked roadmap entries indicate source implementation, not verification on a physical device. Build 1 failed to compile due to a History screen SwiftUI section declaration; the date regression tests passed.
- 2026-12-18: Version 1.0 Build 2 corrected the section declaration. Calendar tests, unsigned device compilation, bundle-ID/build-number validation, IPA ZIP integrity check and artifact upload all passed. [Successful Build 2](https://github.com/midsubspace/Iter-Vitae/actions/runs/50449328419). Physical device testing is pending.

- 2026-12-18: Version 1.0 Build 3 scheduled-habit update: habits may be created or edited with future start dates. A countdown is displayed until the start, then the same tracker becomes a normal streak at zero. Reset recording, savings, goal progress and milestones do not begin before the scheduled time. Existing reset history must still be preserved. Regression tests covering the before/at/after-start transition, Xcode compilation, package verification and artifact upload all passed. Physical iPhone testing remains pending. [Successful Build 3](https://github.com/midsubspace/Iter-Vitae/actions/runs/50451154863).

- 2026-12-18: Version 1.0 Build 4 Home Screen widgets update: configurable tracker widgets with dynamic date display, future habit transitions, on-device snapshot synchronization after edits, and embedded WidgetKit extension. App and widget keep the same App Group; no change to the existing SwiftData schema or original local database location. Widget and calendar tests, Xcode compilation, embedded extension/bundle identifier verification and IPA artifact upload all passed. [Successful Build 4](https://github.com/midsubspace/Iter-Vitae/actions/runs/50451645496). Signed installation and physical widget testing remain pending.

## Selected design defaults
User delegated remaining design decisions to the recommended approach. These product decisions guide implementation. The roadmap above identifies what is present in the source and what remains planned.

- Unified dashboard by default, with categorized and custom dashboard options.
- Dashboard, History, Statistics and Settings navigation.
- Card layout by default; compact list alternative.
- Unlimited trackers and custom categories; built-in categories, favorites, manual/alphabetical/date/duration sorting.
- System appearance by default, with light/dark overrides.
- Configurable years/months/days/hours/minutes/seconds display; custom icons, colors and backgrounds.
- Preserve complete streak history when resetting habits; allow corrections to logged events.
- Completed countdown behavior selectable: stop at zero, count up, archive, or repeat where applicable.
- Daily/weekly/monthly/yearly recurrence, custom intervals in later stage.
- Regional currency default with manual override; savings are estimates based on user inputs.
- Optional per-tracker notifications, no mandatory permissions.
- Local-first storage, optional app lock, export/import and backup; optional cloud sync off by default.
- No ads, paywalls, subscriptions, mandatory accounts or analytics by default.
- Accessible controls, Dynamic Type, VoiceOver labels and reduced-motion support.
- Confirm destructive deletion; preserve history and allow archiving when available.
- Use original assets and interface; no unsupported medical benefit claims.

## Building and installing version 1.0

Latest successful build: [IterVitae-v1.0-build-8](https://github.com/midsubspace/Iter-Vitae/actions/runs/53160809776) (unsigned IPA inside artifact ZIP).

**Custom bundle identifier:** `com.midsubspace.itervitae`

1. Open [Actions → Build iOS IPA](https://github.com/midsubspace/Iter-Vitae/actions/workflows/build-ios.yml).
2. Select a successful build. Download the `IterVitae-v1.0-build-N` artifact and extract its ZIP to obtain the IPA.
3. Use your preferred signing/sideloading tool. Keep the same custom bundle ID and signing identity for subsequent updates to retain the existing app container. An unsigned IPA is not directly installable until signed.

The workflow compiles the Foundation calendar tests, builds with Xcode on macOS, verifies the bundle identifier and build number, and packages an unsigned device IPA. No Apple developer credentials are stored in the repository. It supports manual runs and runs on pushes to main. The build number is the workflow run number; the marketing version is 1.0.

For local macOS development, run `python3 scripts/generate_icon.py` before opening `IterVitae.xcodeproj`. The original icon is generated from source, not copied from another app. To run the date tests directly: `swiftc -swift-version 5 IterVitae/TimeMath.swift IterVitae/WidgetData.swift Tests/TimeMathTests.swift -o /tmp/IterVitaeTimeTests && /tmp/IterVitaeTimeTests`.

## Core behavior and remaining work

- Current streak calculations use the latest reset. Reset records can be corrected or removed; savings estimates apply to the current streak rather than lifetime totals. Average streak uses completed streaks only; the longest includes the current streak.
- Recurring events calculate dates from their original anchor. Past scheduled occurrences are derived, not confirmation of attendance, and history shows at most 30 per recurring tracker. All-day dates use local calendar midnight. Recurrence and time displays follow the device calendar/time zone.
- The dashboard defaults to cards; switch to compact rows and filter by type or category. Pin favorites above other trackers. For manual ordering, select All, clear category filtering, choose Manual sorting and tap Edit. Saved custom dashboards, nested folders and custom image backgrounds are still planned.
- This release does not implement reminders, journals, Lock Screen widgets, lock, automatic cloud synchronization or Apple Watch. Local records may be lost if the app is deleted. No health benefits or outcomes are promised.
- Build 8 owner testing confirmed TestFlight installation, backup restoration and a working Home Screen widget. Further physical iPhone regression testing should cover creation/editing of each tracker type, restart persistence, recurring February/leap-day events, reset correction, archive/restore and countdown completion.

## Home Screen widgets

- App bundle ID: `com.midsubspace.itervitae`
- Widget extension bundle ID: `com.midsubspace.itervitae.widgets`
- Shared App Group: `group.com.midsubspace.itervitae`

After installing a compatible signed build, open the app at least once. Touch and hold the iOS Home Screen, add Iter Vitae from the widget gallery, and choose small, medium or large. Touch and hold the widget and choose Edit Widget to select a tracker. With no selection, it shows the first pinned or active tracker. A deleted or archived selection is shown as unavailable rather than silently displaying another tracker.

The widget uses system-managed live date text and scheduled timeline entries. iOS can delay actual timeline updates, especially at transitions; the main app always recomputes from the saved dates. Widget displays may be visible to someone looking at your Home Screen. Only the minimum tracker display data is projected into the shared container; no habit notes, spending rates or full reset history are copied.

**Sideloading:** The IPA is unsigned and must be re-signed. Both the app and extension must be signed for the same team and provisioned with the exact shared App Group above. The artifact includes matching entitlements for signing. Sideloaders that strip the extension, omit App Groups, or rewrite the group ID may not support functioning widgets; free personal signing may not grant this capability. If Settings → Widgets reports an unavailable shared container, the main app still uses the original local database but widgets will not have tracker data. Do not delete the existing app just to troubleshoot widgets. No paid app subscription is required; Apple provisioning costs/limitations are separate.

## Build 5 backup update (CI passed; restore verified on Build 8)
Settings → Backup and restore supports JSON export/import through Files, including iCloud Drive and installed third-party providers. Restore previews date/count, validates records and creates a local safety copy before replacing data. Optional daily local backups retain seven copies. No schema or bundle ID changes. Cloud export is manual; automatic cloud backups, encryption and live sync remain planned. JSON exports contain sensitive information; store privately. Verify a cloud export and restore before changing signing identities. Local copies alone do not survive uninstall.

## TestFlight distribution (Build 6 onward)

The main-branch workflow retains the unsigned IPA for Sideloadly and adds a separate distribution job after the unsigned build passes. The distribution job uses Xcode 26, signs the app and WidgetKit extension using their respective App Store profiles, checks the shared App Group and uploads the exported IPA to App Store Connect. It does not submit for public App Store review. A manual run on main follows the same process. Run numbers remain shared by both jobs. Start a new workflow run rather than re-uploading an already accepted build number.

### Signing configuration / maintenance

| Target | Bundle identifier | App Store profile |
|---|---|---|
| App | `com.midsubspace.itervitae` | Iter Vitae App Store |
| Widget | `com.midsubspace.itervitae.widgets` | Iter Vitae Widgets App Store |

Both profiles must authorize `group.com.midsubspace.itervitae`, use the same Apple team and valid distribution certificate. The job imports the certificate into a temporary keychain and selects profiles using their embedded names and verifies the certificate is included in both. Repository Actions secrets required (values must never be committed):

- `APPLE_TEAM_ID`
- `BUILD_CERTIFICATE_BASE64` (distribution P12), `P12_PASSWORD`
- `BUILD_PROVISION_PROFILE_BASE64`, `WIDGET_PROVISION_PROFILE_BASE64`
- `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY` (raw P8 contents or Base64 of the P8 file)

Build 6 unsigned compilation passed; initial signed attempts failed during P12 import (corrected by using compatible PKCS#12 encryption) and profile lookup. Build 7 successfully archived and exported the distribution-signed IPA and verified the app and widget App Group entitlements. Upload stopped at API credential format validation. Build 8 accepts raw or Base64 P8 and reports individual credential format errors. On 2027-01-01, after correcting the P8 secret, [Build 8 successfully uploaded to App Store Connect](https://github.com/midsubspace/Iter-Vitae/actions/runs/53160809776). Apple reported zero errors and one warning: iOS 27 SDK/Xcode 27 or later will be required starting April 2027; update the signed workflow before that deadline while retaining the iOS 17 deployment target where supported. Apple processed Build 8; the owner completed the export compliance questionnaire, installed via internal TestFlight, restored existing tracker data and confirmed a working Home Screen widget on 2027-01-01. This establishes a device-verified baseline for those three functions. Full tracker regression, all widget sizes, scheduled transitions, and long-term persistence have not yet been verified. Future builds may declare ITSAppUsesNonExemptEncryption=NO while the app's encryption usage remains unchanged; reassess if encryption is added. In [App Store Connect](https://appstoreconnect.apple.com/apps), select Iter Vitae → TestFlight, resolve any export compliance prompts, add your Apple account to an internal testing group, then install via TestFlight. Export a JSON backup to iCloud Drive **before** replacing/removing the previous Sideloadly installation, since changing signing teams can prevent in-place updates or access to the old app container. Restore the backup after installation if needed.

### Build 8 device acceptance — 2027-01-01

- [x] TestFlight upload and processing
- [x] Internal TestFlight installation
- [x] Existing tracking data restored from backup
- [x] Home Screen widget working with signed App Group
- [ ] Full physical-device regression and public release approval

Build 8 is the verified internal-testing baseline, not a public App Store release. Preserve the bundle identifiers, App Group and backup compatibility in future builds.
