import SwiftUI
import SwiftData

private struct HistoryItem: Identifiable {
    let id: String
    let title: String
    let detail: String
    let date: Date
    let icon: String
    let tint: Color
    let tracker: Tracker
}

struct HistoryView: View {
    @Query(sort: \Tracker.order) private var trackers: [Tracker]
    @State private var filter = "All"
    private func items(now: Date) -> [HistoryItem] {
        var result: [HistoryItem] = []
        for t in trackers {
            if t.kind == .habit && filter != "Events" {
                result.append(contentsOf: t.resets.map {
                    HistoryItem(id: $0.id.uuidString, title: t.title, detail: $0.note.isEmpty ? "Streak reset" : "Reset · " + $0.note, date: $0.date, icon: "arrow.counterclockwise", tint: t.tint, tracker: t)
                })
            }
            if t.kind != .habit && filter != "Habits" {
                let dates = t.kind == .recurring ? TimeMath.priorOccurrences(anchor: t.effectiveAnchor, rule: t.rule, now: now) : (t.effectiveAnchor <= now ? [t.effectiveAnchor] : [])
                result.append(contentsOf: dates.map {
                    HistoryItem(id: t.id.uuidString + String($0.timeIntervalSinceReferenceDate), title: t.title, detail: t.kind == .recurring ? "Scheduled occurrence" : "Date reached", date: $0, icon: t.icon, tint: t.tint, tracker: t)
                })
            }
        }
        return result.sorted { $0.date > $1.date }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { time in
            let records = items(now: time.date)
            List {
                Picker("History filter", selection: $filter) {
                    ForEach(["All", "Habits", "Events"], id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.segmented).listRowBackground(Color.clear)
                if records.isEmpty {
                    ContentUnavailableView("No history yet", systemImage: "clock.arrow.circlepath", description: Text("Reset records and reached event dates will appear here.")).listRowBackground(Color.clear)
                } else {
                    Section {
                        ForEach(records) { item in
                            NavigationLink { TrackerDetail(tracker: item.tracker) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: item.icon).foregroundStyle(item.tint).frame(width: 30)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.title).font(.headline)
                                        Text(item.detail).font(.subheadline).foregroundStyle(.secondary)
                                        Text(item.date.formatted(date: .abbreviated, time: item.tracker.allDay && item.tracker.kind != .habit ? .omitted : .shortened))
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    } header: { Text("Recent history") } footer: { Text("Event history is derived from scheduled dates; up to 30 recent occurrences are shown per recurring tracker.") }
                }
            }.listStyle(.insetGrouped)
        }
        .navigationTitle("History")
    }
}

struct StatisticsView: View {
    @Query(sort: \Tracker.order) private var trackers: [Tracker]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let now = timeline.date
            let habits = trackers.filter { $0.kind == .habit }
            List {
                Section("Overview") {
                    LabeledContent("Active trackers", value: "\(trackers.filter { !$0.isArchived(at: now) }.count)")
                    LabeledContent("Archived", value: "\(trackers.filter { $0.isArchived(at: now) }.count)")
                    ForEach(TrackerKind.allCases) { kind in
                        LabeledContent { Text("\(trackers.filter { $0.kind == kind }.count)") } label: { Label(kind.rawValue, systemImage: kind.symbol) }
                    }
                }
                Section("Habit records") {
                    if habits.isEmpty { Text("Create a habit tracker to see streak statistics.").foregroundStyle(.secondary) }
                    ForEach(habits) { t in
                        NavigationLink { TrackerDetail(tracker: t) } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                Label(t.title, systemImage: t.icon).font(.headline).foregroundStyle(t.tint)
                                if now < t.effectiveAnchor {
                                    LabeledContent("Starts in", value: TimeMath.durationDescription(t.reading(at: now).seconds))
                                    Text("Streak not started").font(.caption).foregroundStyle(.secondary)
                                } else {
                                    let current = t.streakSeconds(at: now)
                                    let streaks = t.streaks(at: now)
                                    let best = max(current, streaks.max() ?? 0)
                                    LabeledContent("Current", value: TimeMath.durationDescription(current))
                                    ProgressView(value: best > 0 ? current / best : 0).tint(t.tint)
                                    LabeledContent("Longest", value: TimeMath.durationDescription(best))
                                    LabeledContent("Completed average", value: streaks.isEmpty ? "—" : TimeMath.durationDescription(streaks.reduce(0, +) / Double(streaks.count)))
                                }
                            }.padding(.vertical, 4)
                        }
                    }
                }
            }.listStyle(.insetGrouped)
        }
        .navigationTitle("Statistics")
    }
}

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("dashboardLayout") private var layout = "Cards"
    @AppStorage("defaultCounterFormat") private var format = CounterFormat.detailed.rawValue

    var body: some View {
        Form {
            Section("Appearance") {
                Picker("Theme", selection: $appearance) {
                    ForEach(["System", "Light", "Dark"], id: \.self) { Text($0).tag($0) }
                }
                Picker("Dashboard", selection: $layout) {
                    Text("Cards").tag("Cards")
                    Text("Compact list").tag("List")
                }
                Picker("Default counter", selection: $format) {
                    ForEach(CounterFormat.allCases.filter { $0 != .automatic }) { Text($0.rawValue).tag($0.rawValue) }
                }
            }
            Section {
                Label("On-device storage", systemImage: "internaldrive")
                Label("No account required", systemImage: "person.crop.circle.badge.checkmark")
                Label("No ads or analytics", systemImage: "hand.raised")
            } header: { Text("Privacy") } footer: { Text("Your tracker data is saved locally. Backup, export and optional sync are planned for later releases. Deleting the app can delete its data.") }
            Section {
                LabeledContent("Shared container", value: WidgetData.fileURL == nil ? "Unavailable" : "Available")
                Button("Refresh Home Screen widgets") { WidgetSync.refresh(context, force: true) }
                    .disabled(WidgetData.fileURL == nil)
            } header: { Text("Widgets") } footer: {
                Text("Add an Iter Vitae widget from the iOS Home Screen gallery. Touch and hold it, then choose Edit Widget to select a tracker. Widget data requires matching App Group signing.")
            }
            Section("About") {
                LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                LabeledContent("Build", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1")
                Text(Bundle.main.bundleIdentifier ?? "com.midsubspace.itervitae").font(.caption).textSelection(.enabled)
                Link(destination: URL(string: "https://github.com/midsubspace/Iter-Vitae")!) { Label("Project and roadmap", systemImage: "arrow.up.right.square") }
            }
        }.navigationTitle("Settings")
    }
}
