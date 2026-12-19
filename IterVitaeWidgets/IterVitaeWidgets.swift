import AppIntents
import SwiftUI
import WidgetKit

struct TrackerChoice: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Tracker")
    static var defaultQuery = TrackerChoiceQuery()

    var id: String
    var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }

    init(_ record: WidgetTracker) {
        id = record.id
        name = record.title
    }
}

struct TrackerChoiceQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [TrackerChoice] {
        let records = WidgetData.read()
        return identifiers.compactMap { id in records.first(where: { $0.id == id }).map(TrackerChoice.init) }
    }

    func suggestedEntities() async throws -> [TrackerChoice] {
        WidgetData.active(WidgetData.read(), at: Date()).map(TrackerChoice.init)
    }
}

struct SelectTrackerIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Select a tracker"
    static var description = IntentDescription("Choose a habit, countdown, or count-up. Leave empty to show your first pinned or active tracker.")
    @Parameter(title: "Tracker") var tracker: TrackerChoice?
}

struct TrackerWidgetEntry: TimelineEntry {
    let date: Date
    let record: WidgetTracker?
    let unavailable: Bool
    let selectedMissing: Bool
}

struct TrackerWidgetProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> TrackerWidgetEntry {
        let now = Date()
        let demo = WidgetTracker(id: "preview", title: "My milestone", kindRaw: TrackerKind.habit.rawValue,
                                 anchor: now.addingTimeInterval(-9100), lastReset: nil,
                                 recurrenceRaw: RepeatRule.yearly.rawValue, endRaw: EndBehavior.stop.rawValue,
                                 icon: "leaf", favorite: true, archived: false, order: 0)
        return TrackerWidgetEntry(date: now, record: demo, unavailable: false, selectedMissing: false)
    }

    private func entry(configuration: SelectTrackerIntent, date: Date, records: [WidgetTracker]) -> TrackerWidgetEntry {
        let active = WidgetData.active(records, at: date)
        let record: WidgetTracker?
        if let choice = configuration.tracker {
            // Never silently substitute a different tracker when a selected one is deleted or archived.
            record = active.first { $0.id == choice.id }
        } else {
            record = active.first
        }
        return TrackerWidgetEntry(date: date, record: record,
                                  unavailable: WidgetData.fileURL == nil,
                                  selectedMissing: configuration.tracker != nil && record == nil)
    }

    func snapshot(for configuration: SelectTrackerIntent, in context: Context) async -> TrackerWidgetEntry {
        if context.isPreview { return placeholder(in: context) }
        return entry(configuration: configuration, date: Date(), records: WidgetData.read())
    }

    func timeline(for configuration: SelectTrackerIntent, in context: Context) async -> Timeline<TrackerWidgetEntry> {
        let now = Date()
        let records = WidgetData.read()
        let initial = entry(configuration: configuration, date: now, records: records)
        var entries = [initial]
        // Timer text is rendered dynamically by the system. Only state changes need entries.
        if let transition = initial.record?.transition(after: now), transition > now, transition <= now.addingTimeInterval(3600) {
            entries.append(entry(configuration: configuration, date: transition, records: records))
        }
        let refresh = max(now.addingTimeInterval(3600), (entries.last?.date ?? now).addingTimeInterval(60))
        return Timeline(entries: entries, policy: .after(refresh))
    }
}

struct TrackerWidgetView: View {
    let entry: TrackerWidgetEntry
    @Environment(\.widgetFamily) private var family

    private var tint: Color { Color.teal }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let tracker = entry.record {
                let reading = tracker.reading(at: entry.date)
                HStack {
                    Image(systemName: tracker.icon).foregroundStyle(tint)
                    Spacer(minLength: 0)
                    if tracker.favorite { Image(systemName: "pin.fill").font(.caption2).foregroundStyle(tint) }
                }
                Text(tracker.title)
                    .font(family == .systemSmall ? .headline : .title2.bold())
                    .lineLimit(family == .systemSmall ? 2 : 1)
                Spacer(minLength: 2)
                Text(reading.label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                timer(reading)
                    .font(.system(family == .systemSmall ? .title2 : .largeTitle, design: .rounded, weight: .semibold))
                    .monospacedDigit().foregroundStyle(tint).lineLimit(2).minimumScaleFactor(0.5)
                if family != .systemSmall {
                    Text(reading.date, style: .date).font(.caption).foregroundStyle(.secondary)
                }
            } else {
                Image(systemName: "clock").foregroundStyle(tint).font(.title2)
                Spacer(minLength: 2)
                Text(entry.unavailable ? "Widgets unavailable" : entry.selectedMissing ? "Tracker unavailable" : "No trackers yet").font(.headline)
                Text(entry.unavailable ? "Check shared App Group signing." : entry.selectedMissing ? "Edit this widget to choose another tracker." : "Open Iter Vitae to add a tracker.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .privacySensitive()
        .containerBackground(for: .widget) {
            Color.teal.opacity(0.08)
        }
    }

    @ViewBuilder private func timer(_ reading: CounterReading) -> some View {
        if reading.label == "Event reached" {
            Text("0:00")
        } else if reading.date > entry.date {
            // Clamps a countdown at zero until WidgetKit applies the next timeline entry.
            Text(timerInterval: entry.date...reading.date, countsDown: true, showsHours: true)
        } else {
            Text(reading.date, style: .timer)
        }
    }
}

@main
struct IterVitaeTrackerWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetData.kind, intent: SelectTrackerIntent.self, provider: TrackerWidgetProvider()) { entry in
            TrackerWidgetView(entry: entry)
        }
        .configurationDisplayName("Iter Vitae Tracker")
        .description("View a habit streak, scheduled habit, countdown, or count-up.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
