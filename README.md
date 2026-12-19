# Iter Vitae

*Every moment. Every milestone. Your journey.*

Free, privacy-first iOS habit, quit, countdown and count-up tracker. Original code and branding.

## Project identity
- **Custom bundle ID (sideloading):** `com.midsubspace.itervitae`
- SwiftUI, SwiftData, iOS 17+
- Version 1.0, latest successful build 3 (CI assigns the workflow run number)
- No ads, subscriptions, purchases, mandatory accounts or tracker limits.
- Local-first, offline functionality.
- GitHub Actions macOS builds, unsigned IPA for sideloading; optional signed distribution later.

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
- [ ] Home and Lock Screen widgets for habits and events
- [ ] Face ID/PIN protection, CSV/JSON export, backup and restore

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

Latest successful artifact: [IterVitae-v1.0-build-3](https://github.com/midsubspace/Iter-Vitae/actions/runs/50451154863/artifacts/17294732170) (unsigned IPA inside artifact ZIP).

**Custom bundle identifier:** `com.midsubspace.itervitae`

1. Open [Actions → Build iOS IPA](https://github.com/midsubspace/Iter-Vitae/actions/workflows/build-ios.yml).
2. Select a successful build. Download the `IterVitae-v1.0-build-N` artifact and extract its ZIP to obtain the IPA.
3. Use your preferred signing/sideloading tool. Keep the same custom bundle ID and signing identity for subsequent updates to retain the existing app container. An unsigned IPA is not directly installable until signed.

The workflow compiles the Foundation calendar tests, builds with Xcode on macOS, verifies the bundle identifier and build number, and packages an unsigned device IPA. No Apple developer credentials are stored in the repository. It supports manual runs and runs on pushes to main. The build number is the workflow run number; the marketing version is 1.0.

For local macOS development, run `python3 scripts/generate_icon.py` before opening `IterVitae.xcodeproj`. The original icon is generated from source, not copied from another app. To run the date tests directly: `swiftc -swift-version 5 IterVitae/TimeMath.swift Tests/TimeMathTests.swift -o /tmp/IterVitaeTimeTests && /tmp/IterVitaeTimeTests`.

## Core behavior and remaining work

- Current streak calculations use the latest reset. Reset records can be corrected or removed; savings estimates apply to the current streak rather than lifetime totals. Average streak uses completed streaks only; the longest includes the current streak.
- Recurring events calculate dates from their original anchor. Past scheduled occurrences are derived, not confirmation of attendance, and history shows at most 30 per recurring tracker. All-day dates use local calendar midnight. Recurrence and time displays follow the device calendar/time zone.
- The dashboard defaults to cards; switch to compact rows and filter by type or category. Pin favorites above other trackers. For manual ordering, select All, clear category filtering, choose Manual sorting and tap Edit. Saved custom dashboards, nested folders and custom image backgrounds are still planned.
- This release does not implement reminders, journals, widgets, lock, backups/export, iCloud or Apple Watch. Local records may be lost if the app is deleted. No health benefits or outcomes are promised.
- Physical iPhone testing remains necessary. The first tests should cover creation/editing of each tracker type, restart persistence, recurring February/leap-day events, reset correction, archive/restore and countdown completion.
