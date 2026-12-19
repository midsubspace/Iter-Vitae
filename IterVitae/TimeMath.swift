import Foundation

enum TrackerKind: String, CaseIterable, Identifiable, Codable {
    case habit = "Habit / quit"
    case countUp = "Count up"
    case countdown = "Countdown"
    case recurring = "Recurring event"
    case combined = "Countdown + count up"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .habit: return "leaf"
        case .countUp: return "clock.arrow.circlepath"
        case .countdown: return "hourglass"
        case .recurring: return "repeat"
        case .combined: return "arrow.left.and.right"
        }
    }
}

enum RepeatRule: String, CaseIterable, Identifiable, Codable {
    case daily = "Daily", weekly = "Weekly", monthly = "Monthly", yearly = "Yearly"
    var id: String { rawValue }
    var component: Calendar.Component {
        switch self {
        case .daily: return .day
        case .weekly: return .weekOfYear
        case .monthly: return .month
        case .yearly: return .year
        }
    }
}

enum EndBehavior: String, CaseIterable, Identifiable {
    case stop = "Stop at zero", countUp = "Count up afterward", archive = "Archive when reached"
    var id: String { rawValue }
}

enum CounterFormat: String, CaseIterable, Identifiable {
    case automatic = "Use app setting", detailed = "Years to seconds", days = "Days, hours, minutes", hours = "Total hours", weeks = "Weeks and days", seconds = "Total seconds"
    var id: String { rawValue }
}

struct ResetEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var note: String = ""
}

struct CounterReading {
    var date: Date
    var label: String
    var seconds: TimeInterval
}

enum TimeMath {
    static func occurrence(anchor: Date, rule: RepeatRule, index: Int, calendar: Calendar = .current) -> Date {
        // Always calculate from the original anchor, not from the previous occurrence.
        // This avoids drifting from the 31st to the 28th in shorter months.
        guard index > 0 else { return anchor }
        return calendar.date(byAdding: rule.component, value: index, to: anchor) ?? anchor
    }

    static func nextIndex(anchor: Date, rule: RepeatRule, now: Date, calendar: Calendar = .current) -> Int {
        if now <= anchor { return 0 }
        let guess = calendar.dateComponents([rule.component], from: anchor, to: now).value(for: rule.component) ?? 0
        var index = max(0, guess)
        while index > 0 && occurrence(anchor: anchor, rule: rule, index: index - 1, calendar: calendar) >= now {
            index -= 1
        }
        while occurrence(anchor: anchor, rule: rule, index: index, calendar: calendar) < now {
            let next = occurrence(anchor: anchor, rule: rule, index: index + 1, calendar: calendar)
            guard next > occurrence(anchor: anchor, rule: rule, index: index, calendar: calendar) else { break }
            index += 1
        }
        return index
    }

    static func nextOccurrence(anchor: Date, rule: RepeatRule, now: Date, calendar: Calendar = .current) -> Date {
        occurrence(anchor: anchor, rule: rule, index: nextIndex(anchor: anchor, rule: rule, now: now, calendar: calendar), calendar: calendar)
    }

    static func priorOccurrences(anchor: Date, rule: RepeatRule, now: Date, limit: Int = 30, calendar: Calendar = .current) -> [Date] {
        guard now >= anchor, limit > 0 else { return [] }
        let next = nextIndex(anchor: anchor, rule: rule, now: now, calendar: calendar)
        let last = occurrence(anchor: anchor, rule: rule, index: next, calendar: calendar) <= now ? next : next - 1
        guard last >= 0 else { return [] }
        return stride(from: last, through: max(0, last - limit + 1), by: -1).map {
            occurrence(anchor: anchor, rule: rule, index: $0, calendar: calendar)
        }
    }

    static func validResets(start: Date, entries: [ResetEntry], now: Date) -> [ResetEntry] {
        entries.filter { $0.date >= start && $0.date <= now }.sorted { $0.date < $1.date }
    }

    static func currentStreakSeconds(start: Date, entries: [ResetEntry], now: Date) -> TimeInterval {
        guard now >= start else { return 0 }
        let latestStart = validResets(start: start, entries: entries, now: now).last?.date ?? start
        return max(0, now.timeIntervalSince(latestStart))
    }

    static func completedStreaks(start: Date, entries: [ResetEntry], now: Date) -> [TimeInterval] {
        var previous = start
        return validResets(start: start, entries: entries, now: now).map {
            let length = max(0, $0.date.timeIntervalSince(previous))
            previous = $0.date
            return length
        }
    }

    static func reading(kind: TrackerKind, anchor: Date, entries: [ResetEntry] = [], rule: RepeatRule = .yearly,
                        behavior: EndBehavior = .stop, now: Date, calendar: Calendar = .current) -> CounterReading {
        if kind == .habit || kind == .countUp {
            let start = kind == .habit ? (validResets(start: anchor, entries: entries, now: now).last?.date ?? anchor) : anchor
            return CounterReading(date: start, label: now < start ? "Starts in" : (kind == .habit ? "Current streak" : "Time since"), seconds: abs(now.timeIntervalSince(start)))
        }
        let target = kind == .recurring ? nextOccurrence(anchor: anchor, rule: rule, now: now, calendar: calendar) : anchor
        if now < target || (kind == .recurring && now == target) {
            return CounterReading(date: target, label: "Time until", seconds: max(0, target.timeIntervalSince(now)))
        }
        if kind == .combined || behavior == .countUp {
            return CounterReading(date: target, label: "Time since", seconds: max(0, now.timeIntervalSince(target)))
        }
        return CounterReading(date: target, label: "Event reached", seconds: 0)
    }

    static func components(reading: CounterReading, now: Date, format: CounterFormat, calendar: Calendar = .current) -> [(String, Int)] {
        let total = Int(max(0, reading.seconds.rounded(.down)))
        if reading.label == "Event reached" { return [("days", 0), ("hours", 0), ("min", 0)] }
        switch format {
        case .seconds:
            return [("sec", total)]
        case .hours:
            return [("hours", total / 3600), ("min", total % 3600 / 60), ("sec", total % 60)]
        case .weeks:
            return [("weeks", total / 604800), ("days", total % 604800 / 86400)]
        case .days:
            let c = calendar.dateComponents([.day, .hour, .minute, .second], from: min(now, reading.date), to: max(now, reading.date))
            return [("days", c.day ?? 0), ("hours", c.hour ?? 0), ("min", c.minute ?? 0), ("sec", c.second ?? 0)]
        case .automatic, .detailed:
            let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: min(now, reading.date), to: max(now, reading.date))
            var parts = [("years", c.year ?? 0), ("months", c.month ?? 0), ("days", c.day ?? 0), ("hours", c.hour ?? 0), ("min", c.minute ?? 0), ("sec", c.second ?? 0)]
            while parts.count > 4 && parts.first?.1 == 0 { parts.removeFirst() }
            return parts
        }
    }

    static func progress(from start: Date, to end: Date, now: Date) -> Double? {
        guard end > start else { return nil }
        return min(1, max(0, now.timeIntervalSince(start) / end.timeIntervalSince(start)))
    }

    static func durationDescription(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds))
        let days = total / 86400
        let hours = total % 86400 / 3600
        let minutes = total % 3600 / 60
        if days > 0 { return "\(days)d \(hours)h" }
        if hours > 0 { return "\(hours)h \(minutes)m" }
        if minutes > 0 { return "\(minutes)m \(total % 60)s" }
        return "\(total)s"
    }
}
