import Foundation

/// Small, read-only projection of saved trackers. No notes, financial rates, or reset history.
struct WidgetTracker: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let kindRaw: String
    let anchor: Date
    let lastReset: Date?
    let recurrenceRaw: String
    let endRaw: String
    let icon: String
    let favorite: Bool
    let archived: Bool
    let order: Int

    var kind: TrackerKind { TrackerKind(rawValue: kindRaw) ?? .habit }

    func isArchived(at now: Date) -> Bool {
        archived || (kind == .countdown && EndBehavior(rawValue: endRaw) == .archive && now >= anchor)
    }

    func reading(at now: Date) -> CounterReading {
        let resets = lastReset.map { [ResetEntry(date: $0)] } ?? []
        return TimeMath.reading(kind: kind, anchor: anchor, entries: resets,
                                rule: RepeatRule(rawValue: recurrenceRaw) ?? .yearly,
                                behavior: EndBehavior(rawValue: endRaw) ?? .stop,
                                now: now)
    }

    /// Include the transition at a scheduled start/event, or just after a recurring occurrence.
    func transition(after now: Date) -> Date? {
        let r = reading(at: now)
        if kind == .recurring { return r.date.addingTimeInterval(1) }
        return r.date > now ? r.date : nil
    }
}

enum WidgetData {
    static let groupID = "group.com.midsubspace.itervitae"
    static let kind = "IterVitaeTracker"
    static var fileURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)?
            .appendingPathComponent("widgets-v1.json")
    }

    static func read() -> [WidgetTracker] {
        guard let url = fileURL, let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([WidgetTracker].self, from: data) else { return [] }
        return records
    }

    @discardableResult
    static func write(_ trackers: [WidgetTracker]) throws -> Bool {
        guard let url = fileURL else { return false }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(trackers)
        // Avoid requesting a timeline refresh every time the unchanged app opens.
        if (try? Data(contentsOf: url)) == data { return false }
        #if os(iOS)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #else
        try data.write(to: url, options: .atomic)
        #endif
        return true
    }

    static func active(_ records: [WidgetTracker], at date: Date) -> [WidgetTracker] {
        records.filter { !$0.isArchived(at: date) }.sorted {
            if $0.favorite != $1.favorite { return $0.favorite }
            if $0.order != $1.order { return $0.order < $1.order }
            return $0.id < $1.id
        }
    }
}
