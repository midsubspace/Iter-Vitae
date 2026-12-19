import Foundation
import SwiftData
import WidgetKit

enum WidgetSync {
    @MainActor
    static func refresh(_ context: ModelContext, force: Bool = false) {
        // Read from the original local store only. Widget extensions never open SwiftData.
        guard WidgetData.fileURL != nil else { return }
        do {
            let trackers = try context.fetch(FetchDescriptor<Tracker>())
            let records = trackers.map { tracker in
                WidgetTracker(id: tracker.id.uuidString, title: tracker.title, kindRaw: tracker.kindRaw,
                              anchor: tracker.effectiveAnchor,
                              lastReset: tracker.resets.filter { $0.date >= tracker.effectiveAnchor && $0.date <= Date() }.map(\.date).max(),
                              recurrenceRaw: tracker.repeatRaw, endRaw: tracker.endRaw, icon: tracker.icon,
                              favorite: tracker.favorite, archived: tracker.archived, order: tracker.order)
            }.sorted { $0.id < $1.id }
            if try WidgetData.write(records) || force {
                WidgetCenter.shared.reloadTimelines(ofKind: WidgetData.kind)
            }
        } catch {
            // Failure to publish a widget snapshot must never disrupt main app saves.
            print("Widget refresh unavailable.")
        }
    }
}
