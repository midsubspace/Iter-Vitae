import SwiftUI
import SwiftData

enum TrackerFilter: String, CaseIterable, Identifiable {
    case all = "All", habits = "Habits", upcoming = "Countdowns", elapsed = "Count ups", recurring = "Recurring", favorites = "Favorites", archived = "Archived"
    var id: String { rawValue }
    func matches(_ t: Tracker, now: Date) -> Bool {
        if self == .archived { return t.isArchived(at: now) }
        guard !t.isArchived(at: now) else { return false }
        switch self {
        case .all: return true
        case .habits: return t.kind == .habit
        case .upcoming: return t.kind == .countdown || (t.kind == .combined && t.effectiveAnchor > now)
        case .elapsed: return t.kind == .countUp || (t.kind == .combined && t.effectiveAnchor <= now)
        case .recurring: return t.kind == .recurring
        case .favorites: return t.favorite
        case .archived: return false
        }
    }
}

enum SortOrder: String, CaseIterable, Identifiable {
    case manual = "Manual", name = "Name", date = "Date", duration = "Duration"
    var id: String { rawValue }
}

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Tracker.order) private var trackers: [Tracker]
    @AppStorage("dashboardLayout") private var layout = "Cards"
    @AppStorage("sortOrder") private var sortRaw = SortOrder.manual.rawValue
    @AppStorage("dashboardFilter") private var filterRaw = TrackerFilter.all.rawValue
    @AppStorage("dashboardCategory") private var category = ""
    @AppStorage("defaultCounterFormat") private var formatRaw = CounterFormat.detailed.rawValue
    @State private var creating = false
    @State private var error: String?
    private var filter: TrackerFilter { TrackerFilter(rawValue: filterRaw) ?? .all }
    private var sort: SortOrder { SortOrder(rawValue: sortRaw) ?? .manual }
    private var categories: [String] { Array(Set(trackers.map(\.category).filter { !$0.isEmpty })).sorted() }

    private func visible(at now: Date) -> [Tracker] {
        trackers.filter { filter.matches($0, now: now) && (category.isEmpty || $0.category == category) }.sorted { a, b in
            if a.favorite != b.favorite { return a.favorite }
            switch sort {
            case .manual: return a.order == b.order ? a.id.uuidString < b.id.uuidString : a.order < b.order
            case .name: return a.title.localizedStandardCompare(b.title) == .orderedAscending
            case .date: return a.effectiveAnchor < b.effectiveAnchor
            case .duration: return a.reading(at: now).seconds > b.reading(at: now).seconds
            }
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let now = timeline.date
            let rows = visible(at: now)
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(now, format: .dateTime.weekday(.wide).month(.wide).day())
                            .font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                        Text("Your journey").font(.largeTitle.bold())
                        Text("\(trackers.filter { !$0.isArchived(at: now) }.count) active trackers")
                            .font(.subheadline).foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(TrackerFilter.allCases) { item in
                                    Button { filterRaw = item.rawValue } label: {
                                        Text(item.rawValue)
                                            .font(.subheadline.weight(.semibold))
                                            .padding(.horizontal, 13).padding(.vertical, 9)
                                            .background(filter == item ? Color.accentColor : Color.secondary.opacity(0.12), in: Capsule())
                                            .foregroundStyle(filter == item ? Color.white : Color.primary)
                                    }.buttonStyle(.plain)
                                    .accessibilityAddTraits(filter == item ? .isSelected : [])
                                }
                            }.padding(.vertical, 2)
                        }
                        if !category.isEmpty {
                            Button { category = "" } label: { Label(category, systemImage: "xmark.circle.fill") }
                                .font(.subheadline).buttonStyle(.borderless)
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 10, trailing: 4))
                }
                if rows.isEmpty {
                    Section {
                        ContentUnavailableView {
                            Label(trackers.isEmpty ? "Your first milestone" : "No matching trackers", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                        } description: {
                            Text(trackers.isEmpty ? "Create a habit, countdown or count-up to start tracking your journey." : "Choose another category or create a new tracker.")
                        } actions: {
                            Button("New tracker") { creating = true }.buttonStyle(.borderedProminent)
                        }.listRowBackground(Color.clear)
                    }
                } else {
                    Section {
                        ForEach(rows) { tracker in
                            NavigationLink {
                                TrackerDetail(tracker: tracker)
                            } label: {
                                TrackerRow(tracker: tracker, now: now, compact: layout == "List", defaultFormat: CounterFormat(rawValue: formatRaw) ?? .detailed)
                            }
                            .listRowInsets(EdgeInsets(top: layout == "List" ? 10 : 14, leading: 15, bottom: layout == "List" ? 10 : 14, trailing: 15))
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button { tracker.favorite.toggle(); save() } label: {
                                    Label(tracker.favorite ? "Unpin" : "Pin", systemImage: "pin")
                                }.tint(.orange)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button {
                                    if tracker.isArchived(at: now) {
                                        tracker.archived = false
                                        if tracker.behavior == .archive { tracker.endRaw = EndBehavior.stop.rawValue }
                                    } else { tracker.archived = true }
                                    save()
                                } label: {
                                    Label(tracker.isArchived(at: now) ? "Restore" : "Archive", systemImage: "archivebox")
                                }.tint(.indigo)
                            }
                        }
                        .onMove(perform: filter == .all && category.isEmpty && sort == .manual ? { from, to in move(rows, from: from, to: to) } : nil)
                    } header: {
                        Text(filter.rawValue)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Iter Vitae")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Picker("Sort", selection: $sortRaw) {
                        ForEach(SortOrder.allCases) { Text($0.rawValue).tag($0.rawValue) }
                    }
                    Picker("Layout", selection: $layout) {
                        Label("Cards", systemImage: "rectangle.grid.1x2").tag("Cards")
                        Label("Compact list", systemImage: "list.bullet").tag("List")
                    }
                    Picker("Category", selection: $category) {
                        Text("All categories").tag("")
                        ForEach(categories, id: \.self) { Text($0).tag($0) }
                    }
                } label: { Image(systemName: "line.3.horizontal.decrease.circle").accessibilityLabel("Filter and sort") }
            }
            ToolbarItem(placement: .topBarTrailing) {
                if filter == .all && category.isEmpty && sort == .manual && trackers.count > 1 { EditButton() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { creating = true } label: { Image(systemName: "plus.circle.fill").font(.title2).accessibilityLabel("Create tracker") }
            }
        }
        .sheet(isPresented: $creating) { TrackerEditor(existing: nil, nextOrder: (trackers.map(\.order).max() ?? -1) + 1, existingCategories: categories) }
        .alert("Unable to save", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK", role: .cancel) {} } message: { Text(error ?? "") }
    }

    private func move(_ rows: [Tracker], from: IndexSet, to: Int) {
        var reordered = rows
        reordered.move(fromOffsets: from, toOffset: to)
        // Pinned trackers always remain above unpinned trackers.
        let reorderedIDs = Set(reordered.map(\.id))
        let combined = reordered + trackers.filter { !reorderedIDs.contains($0.id) }
        for (index, tracker) in combined.enumerated() { tracker.order = index }
        save()
    }

    private func save() {
        do { try context.save(); WidgetSync.refresh(context) } catch { self.error = error.localizedDescription; context.rollback() }
    }
}

struct TrackerRow: View {
    let tracker: Tracker
    let now: Date
    let compact: Bool
    let defaultFormat: CounterFormat

    var body: some View {
        let reading = tracker.reading(at: now)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: tracker.icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(tracker.tint)
                    .frame(width: 42, height: 42)
                    .background(tracker.tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(tracker.title).font(.headline).foregroundStyle(.primary)
                    Text(tracker.kind.rawValue + (tracker.category.isEmpty ? "" : " · " + tracker.category))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                if tracker.favorite { Image(systemName: "pin.fill").font(.caption).foregroundStyle(tracker.tint).accessibilityLabel("Pinned") }
            }
            if compact {
                Text(reading.label + " · " + TimeMath.durationDescription(reading.seconds))
                    .font(.subheadline.weight(.semibold)).foregroundStyle(tracker.tint).monospacedDigit()
            } else {
                Text(reading.label.uppercased()).font(.caption2.weight(.semibold)).tracking(1.2).foregroundStyle(.secondary)
                CounterGrid(reading: reading, now: now, format: tracker.format == .automatic ? defaultFormat : tracker.format, tint: tracker.tint, large: false)
                if let progress = tracker.progress(at: now) {
                    HStack(spacing: 10) {
                        ProgressView(value: progress).tint(tracker.tint)
                        Text(progress.formatted(.percent.precision(.fractionLength(0)))).font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, compact ? 0 : 3)
    }
}

struct CounterGrid: View {
    let reading: CounterReading
    let now: Date
    let format: CounterFormat
    let tint: Color
    let large: Bool

    var body: some View {
        let parts = TimeMath.components(reading: reading, now: now, format: format)
        let cols = Array(repeating: GridItem(.flexible(minimum: 35), spacing: 4), count: min(parts.count, large ? 3 : 4))
        LazyVGrid(columns: cols, spacing: large ? 12 : 6) {
            ForEach(parts.indices, id: \.self) { i in
                VStack(spacing: 4) {
                    Text(parts[i].1.formatted(.number.grouping(.never)))
                        .font(.system(large ? .largeTitle : .title2, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(parts[i].0).font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, large ? 10 : 4)
                .accessibilityElement(children: .combine)
            }
        }.accessibilityElement(children: .contain)
    }
}
