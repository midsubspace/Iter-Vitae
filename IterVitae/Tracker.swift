import Foundation
import SwiftData
import SwiftUI

@Model final class Tracker {
    @Attribute(.unique) var id: UUID
    var title: String
    var kindRaw: String
    var anchor: Date
    var created: Date
    var progressStart: Date
    var allDay: Bool
    var repeatRaw: String
    var endRaw: String
    var formatRaw: String
    var icon: String
    var colorName: String
    var category: String
    var favorite: Bool
    var archived: Bool
    var order: Int
    var note: String
    var costPerDay: Double
    var minutesPerDay: Double
    var occurrencesPerDay: Double
    var currencyCode: String
    var goalDays: Int
    var resetData: Data

    init(title: String, kind: TrackerKind, anchor: Date, order: Int = 0) {
        self.id = UUID()
        self.title = title
        self.kindRaw = kind.rawValue
        self.anchor = anchor
        self.created = Date()
        self.progressStart = Date()
        self.allDay = false
        self.repeatRaw = RepeatRule.yearly.rawValue
        self.endRaw = EndBehavior.stop.rawValue
        self.formatRaw = CounterFormat.automatic.rawValue
        self.icon = kind.symbol
        self.colorName = "Lagoon"
        self.category = ""
        self.favorite = false
        self.archived = false
        self.order = order
        self.note = ""
        self.costPerDay = 0
        self.minutesPerDay = 0
        self.occurrencesPerDay = 0
        self.currencyCode = Locale.current.currency?.identifier ?? "USD"
        self.goalDays = 0
        self.resetData = Data()
    }

    var kind: TrackerKind { TrackerKind(rawValue: kindRaw) ?? .habit }
    var rule: RepeatRule { RepeatRule(rawValue: repeatRaw) ?? .yearly }
    var behavior: EndBehavior { EndBehavior(rawValue: endRaw) ?? .stop }
    var format: CounterFormat { CounterFormat(rawValue: formatRaw) ?? .automatic }
    var tint: Color { Palette.color(colorName) }
    var resets: [ResetEntry] {
        get { (try? JSONDecoder().decode([ResetEntry].self, from: resetData)) ?? [] }
        set { if let data = try? JSONEncoder().encode(newValue) { resetData = data } }
    }
    var effectiveAnchor: Date { allDay ? Calendar.current.startOfDay(for: anchor) : anchor }

    func isArchived(at now: Date) -> Bool {
        archived || (kind == .countdown && behavior == .archive && now >= effectiveAnchor)
    }

    func reading(at now: Date) -> CounterReading {
        TimeMath.reading(kind: kind, anchor: effectiveAnchor, entries: resets, rule: rule, behavior: behavior, now: now)
    }

    func streakSeconds(at now: Date) -> Double {
        let start = TimeMath.validResets(start: effectiveAnchor, entries: resets, now: now).last?.date ?? effectiveAnchor
        return max(0, now.timeIntervalSince(start))
    }

    func streaks(at now: Date) -> [TimeInterval] {
        TimeMath.completedStreaks(start: effectiveAnchor, entries: resets, now: now)
    }

    func progress(at now: Date) -> Double? {
        let cal = Calendar.current
        if kind == .habit || kind == .countUp {
            guard goalDays > 0 else { return nil }
            let start = kind == .habit ? (TimeMath.validResets(start: effectiveAnchor, entries: resets, now: now).last?.date ?? effectiveAnchor) : effectiveAnchor
            guard let end = cal.date(byAdding: .day, value: goalDays, to: start) else { return nil }
            return TimeMath.progress(from: start, to: end, now: now)
        }
        if kind == .recurring {
            let index = TimeMath.nextIndex(anchor: effectiveAnchor, rule: rule, now: now)
            let end = TimeMath.occurrence(anchor: effectiveAnchor, rule: rule, index: index)
            let start = index > 0 ? TimeMath.occurrence(anchor: effectiveAnchor, rule: rule, index: index - 1) : progressStart
            return TimeMath.progress(from: start, to: end, now: now)
        }
        return TimeMath.progress(from: progressStart, to: effectiveAnchor, now: now)
    }

    func milestones(at now: Date) -> [Int] {
        let targets = [1, 3, 7, 14, 30, 60, 90, 180, 365]
        let start = kind == .habit ? (TimeMath.validResets(start: effectiveAnchor, entries: resets, now: now).last?.date ?? effectiveAnchor) : effectiveAnchor
        return targets.filter { days in
            guard let target = Calendar.current.date(byAdding: .day, value: days, to: start) else { return false }
            return now >= target
        }
    }
}

enum Palette {
    static let names = ["Lagoon", "Indigo", "Coral", "Amber", "Forest", "Rose", "Slate", "Orchid"]
    static func color(_ name: String) -> Color {
        switch name {
        case "Indigo": return Color(red: 0.35, green: 0.36, blue: 0.84)
        case "Coral": return Color(red: 0.86, green: 0.30, blue: 0.23)
        case "Amber": return Color(red: 0.83, green: 0.51, blue: 0.12)
        case "Forest": return Color(red: 0.22, green: 0.58, blue: 0.33)
        case "Rose": return Color(red: 0.78, green: 0.28, blue: 0.48)
        case "Slate": return Color(red: 0.38, green: 0.43, blue: 0.55)
        case "Orchid": return Color(red: 0.61, green: 0.31, blue: 0.74)
        default: return Color(red: 0.10, green: 0.59, blue: 0.55)
        }
    }
    static let icons = ["leaf", "hourglass", "clock", "clock.arrow.circlepath", "repeat", "arrow.left.and.right", "calendar", "gift", "heart", "star", "flag", "airplane", "house", "briefcase", "graduationcap", "figure.walk", "cup.and.saucer", "drop", "cart", "dollarsign.circle", "book", "gamecontroller", "sun.max", "moon.stars", "sparkles", "trophy", "bell", "music.note", "pawprint", "bolt"]
}
