# Iter Vitae

*Every moment. Every milestone. Your journey.*

Free, privacy-first iOS habit, quit, countdown and count-up tracker. Original code and branding.

## Project identity
- Bundle ID: `com.midsubspace.itervitae`
- SwiftUI, SwiftData, iOS 17+
- Initial version 1.0, build 1
- No ads, subscriptions, purchases, mandatory accounts or tracker limits.
- Local-first, offline functionality.
- GitHub Actions macOS builds, unsigned IPA for sideloading; optional signed distribution later.

## Roadmap
### 1.0: Core
- [ ] Unlimited habit trackers, live counters, custom start dates, names, icons, colors and presets
- [ ] Money and time saved, occurrences avoided, relapse logging, streak history, longest and average streaks
- [ ] Personal motivations, milestones, achievements, light/dark mode
- [ ] Unlimited countdowns and count-ups, recurring events, automatic countdown-to-count-up conversion
- [ ] Custom event dates/times, all-day events, custom backgrounds, categories/folders, pinned favorites, drag-and-drop sorting
- [ ] Custom display units, completion history, percentage progress bars, full-screen counters
- [ ] GitHub Actions build workflow

### 1.1: Reflection and reminders
- [ ] Daily motivational quotes, reward goals, check-ins, journal, craving and trigger tracking
- [ ] Progress charts, calendar history, custom reminders, event notifications and flexible recurrence intervals

### 1.2: Widgets and privacy
- [ ] Home and Lock Screen widgets for habits and events
- [ ] Face ID/PIN protection, CSV/JSON export, backup and restore

### 1.3: Advanced
- [ ] Optional iCloud sync, Apple Watch companion, advanced counter formatting, sharing cards
- [ ] Archived trackers, gradual reduction goals, combined savings dashboard, custom achievements, emergency motivation, advanced comparisons
- [ ] Apple Calendar and contact birthday integration, Live Activities subject to iOS limitations

## Technical principles
Persist dates and history rather than running background timers. Use calendar-aware recurrence and duration calculations. Preserve relapse history and support database migrations. No analytics by default. Avoid unsupported health claims and copied proprietary assets.

## Development log
- 2026-12-18: Selected Iter Vitae (Journey of Life); established project scope and proposed roadmap.
- Status: Planning only. No app source or build workflow yet. All unchecked features are planned, not implemented.
