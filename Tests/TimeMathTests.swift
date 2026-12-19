import Foundation

@main
struct TimeMathTests {
    static func check(_ predicate: @autoclosure () -> Bool, _ message: String) {
        guard predicate() else {
            fputs("FAILED: \(message)\n", stderr)
            exit(1)
        }
    }

    static func main() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
            cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        }
        let anchor = date(2024,1,31)
        check(TimeMath.occurrence(anchor: anchor, rule: .monthly, index: 1, calendar: cal) == date(2024,2,29), "February clamps in leap year")
        check(TimeMath.occurrence(anchor: anchor, rule: .monthly, index: 2, calendar: cal) == date(2024,3,31), "Monthly anchor keeps original day")
        check(TimeMath.nextOccurrence(anchor: anchor, rule: .monthly, now: date(2024,3,1), calendar: cal) == date(2024,3,31), "Next monthly occurrence")
        check(TimeMath.nextOccurrence(anchor: anchor, rule: .monthly, now: anchor, calendar: cal) == anchor, "Occurrence at exact date")
        check(TimeMath.priorOccurrences(anchor: anchor, rule: .monthly, now: date(2024,4,1), calendar: cal) == [date(2024,3,31), date(2024,2,29), anchor], "Recurring history")
        check(TimeMath.occurrence(anchor: date(2024,2,29), rule: .yearly, index: 1, calendar: cal) == date(2025,2,28), "Yearly leap day clamps")
        let start = date(2024,1,1)
        let now = date(2024,1,11)
        let entries = [ResetEntry(date: date(2024,1,7)), ResetEntry(date: date(2024,1,3))]
        check(TimeMath.completedStreaks(start: start, entries: entries, now: now) == [172800, 345600], "Reset history sorted with completed lengths")
        check(TimeMath.reading(kind: .habit, anchor: start, entries: entries, now: now).seconds == 345600, "Habit reads latest reset")
        let futureStart = date(2024,2,1)
        let beforeStart = futureStart.addingTimeInterval(-60)
        let scheduled = TimeMath.reading(kind: .habit, anchor: futureStart, now: beforeStart, calendar: cal)
        check(scheduled.label == "Starts in" && scheduled.seconds == 60 && scheduled.date == futureStart, "Future habits count down to their start")
        check(TimeMath.currentStreakSeconds(start: futureStart, entries: [], now: beforeStart) == 0, "No streak or savings before start")
        check(TimeMath.completedStreaks(start: futureStart, entries: [ResetEntry(date: beforeStart)], now: beforeStart).isEmpty, "Pre-start resets are not valid")
        let started = TimeMath.reading(kind: .habit, anchor: futureStart, now: futureStart, calendar: cal)
        check(started.label == "Current streak" && started.seconds == 0, "Habit switches to zero streak at exact start")
        let afterStart = futureStart.addingTimeInterval(120)
        let active = TimeMath.reading(kind: .habit, anchor: futureStart, now: afterStart, calendar: cal)
        check(active.label == "Current streak" && active.seconds == 120, "Habit automatically counts up after start")
        check(TimeMath.currentStreakSeconds(start: futureStart, entries: [], now: afterStart) == 120, "Savings and streak use elapsed time after scheduled start")
        let reset = ResetEntry(date: futureStart.addingTimeInterval(60))
        check(TimeMath.currentStreakSeconds(start: futureStart, entries: [reset], now: afterStart) == 60, "Normal reset behavior after scheduled start")
        check(TimeMath.reading(kind: .countdown, anchor: start, now: now).seconds == 0, "Completed countdown stops")
        check(TimeMath.reading(kind: .combined, anchor: start, now: now).seconds == 864000, "Combined tracker counts up after event")
        check(TimeMath.reading(kind: .countdown, anchor: start, behavior: .countUp, now: now).seconds == 864000, "Countdown conversion")
        check(TimeMath.progress(from: start, to: now, now: date(2024,1,6)) == 0.5, "Progress")
        check(TimeMath.progress(from: start, to: now, now: date(2024,1,20)) == 1, "Progress clamped")
        var local = cal
        local.timeZone = TimeZone(identifier: "America/Chicago")!
        let spring = local.date(from: DateComponents(year: 2024, month: 3, day: 9, hour: 12))!
        let next = TimeMath.occurrence(anchor: spring, rule: .daily, index: 1, calendar: local)
        check(local.component(.hour, from: next) == 12, "Daily recurrence preserves local hour across DST")
        check(next.timeIntervalSince(spring) == 23 * 3600, "DST calendar day has 23 elapsed hours")
        let scheduledWidget = WidgetTracker(id: "scheduled", title: "Upcoming habit", kindRaw: TrackerKind.habit.rawValue, anchor: futureStart, lastReset: nil, recurrenceRaw: RepeatRule.yearly.rawValue, endRaw: EndBehavior.stop.rawValue, icon: "leaf", favorite: true, archived: false, order: 1)
        check(scheduledWidget.reading(at: beforeStart).label == "Starts in", "Widget shows scheduled habit countdown")
        check(scheduledWidget.transition(after: beforeStart) == futureStart, "Widget schedules start transition")
        check(scheduledWidget.reading(at: afterStart).seconds == 120, "Widget counts up after scheduled start")
        check(scheduledWidget.transition(after: afterStart) == nil, "Active streak needs no scheduled transition")
        let archivedWidget = WidgetTracker(id: "archived", title: "Past event", kindRaw: TrackerKind.countdown.rawValue, anchor: futureStart, lastReset: nil, recurrenceRaw: RepeatRule.yearly.rawValue, endRaw: EndBehavior.archive.rawValue, icon: "clock", favorite: false, archived: false, order: 0)
        check(WidgetData.active([archivedWidget, scheduledWidget], at: beforeStart).map(\.id) == ["scheduled", "archived"], "Widget chooses pinned tracker first")
        check(WidgetData.active([archivedWidget, scheduledWidget], at: afterStart).map(\.id) == ["scheduled"], "Completed auto-archived countdown is excluded")
        let encodedWidget = try! JSONEncoder().encode(scheduledWidget)
        check(try! JSONDecoder().decode(WidgetTracker.self, from: encodedWidget) == scheduledWidget, "Widget snapshot round trip")
        print("All TimeMath and widget snapshot checks passed.")
    }
}
