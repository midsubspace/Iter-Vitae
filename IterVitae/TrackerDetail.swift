import SwiftUI
import SwiftData

struct TrackerDetail: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("defaultCounterFormat") private var formatRaw = CounterFormat.detailed.rawValue
    let tracker: Tracker
    @State private var editing = false
    @State private var fullScreen = false
    @State private var deleting = false
    @State private var resetEditor: ResetDraft?
    @State private var removeReset: ResetEntry?
    @State private var error: String?
    private var format: CounterFormat { tracker.format == .automatic ? (CounterFormat(rawValue: formatRaw) ?? .detailed) : tracker.format }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let now = timeline.date
            let reading = tracker.reading(at: now)
            List {
                Section {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 12) {
                            Image(systemName: tracker.icon).font(.title2).foregroundStyle(tracker.tint)
                                .frame(width: 48, height: 48)
                                .background(tracker.tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 16))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tracker.kind.rawValue).font(.subheadline.weight(.semibold))
                                Text(tracker.category.isEmpty ? reading.label : tracker.category).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button { fullScreen = true } label: { Image(systemName: "arrow.up.left.and.arrow.down.right").accessibilityLabel("Full-screen counter") }.buttonStyle(.borderless)
                        }
                        Text(reading.label).font(.headline).foregroundStyle(.secondary)
                        CounterGrid(reading: reading, now: now, format: format, tint: tracker.tint, large: true)
                        Text(reading.date.formatted(date: .long, time: tracker.allDay ? .omitted : .shortened))
                            .font(.footnote).foregroundStyle(.secondary)
                        if let progress = tracker.progress(at: now) {
                            HStack {
                                Text("Progress").font(.caption.weight(.semibold))
                                Spacer()
                                Text(progress.formatted(.percent.precision(.fractionLength(1)))).font(.caption.monospacedDigit())
                            }
                            ProgressView(value: progress).tint(tracker.tint)
                        }
                    }.padding(.vertical, 8)
                }
                if !tracker.note.isEmpty {
                    Section(tracker.kind == .habit ? "My motivation" : "Notes") {
                        Text(tracker.note).textSelection(.enabled)
                    }
                }
                if tracker.kind == .habit {
                    if now < tracker.effectiveAnchor {
                        Section("Scheduled habit") {
                            Label("Your streak will begin automatically at the scheduled start.", systemImage: "calendar.badge.clock")
                                .foregroundStyle(.secondary)
                            if tracker.goalDays > 0 {
                                LabeledContent("Streak goal", value: "\(tracker.goalDays) days")
                            }
                        }
                    } else {
                        habitSections(now)
                    }
                } else {
                    Section("Event") {
                        LabeledContent(tracker.kind == .recurring ? "First occurrence" : "Date", value: tracker.effectiveAnchor.formatted(date: .abbreviated, time: tracker.allDay ? .omitted : .shortened))
                        if tracker.kind == .recurring {
                            LabeledContent("Repeats", value: tracker.rule.rawValue)
                            LabeledContent("Next", value: reading.date.formatted(date: .abbreviated, time: tracker.allDay ? .omitted : .shortened))
                        }
                        if tracker.kind == .countdown { LabeledContent("On completion", value: tracker.behavior.rawValue) }
                        if tracker.goalDays > 0 && tracker.kind == .countUp { LabeledContent("Goal", value: "\(tracker.goalDays) days") }
                    }
                    if tracker.kind == .countUp || (tracker.kind == .combined && now >= tracker.effectiveAnchor) {
                        milestoneSection(now)
                    }
                    if tracker.kind == .recurring {
                        let previous = TimeMath.priorOccurrences(anchor: tracker.effectiveAnchor, rule: tracker.rule, now: now)
                        Section("Past scheduled occurrences") {
                            if previous.isEmpty { Text("No occurrences yet.").foregroundStyle(.secondary) }
                            ForEach(previous, id: \.self) { date in
                                Label(date.formatted(date: .abbreviated, time: tracker.allDay ? .omitted : .shortened), systemImage: "calendar.badge.checkmark")
                            }
                        }
                    }
                }
                Section {
                    Button {
                        tracker.favorite.toggle(); save()
                    } label: { Label(tracker.favorite ? "Unpin tracker" : "Pin tracker", systemImage: tracker.favorite ? "pin.slash" : "pin") }
                    Button {
                        if tracker.isArchived(at: now) {
                            tracker.archived = false
                            if tracker.behavior == .archive { tracker.endRaw = EndBehavior.stop.rawValue }
                        } else { tracker.archived = true }
                        save()
                    } label: { Label(tracker.isArchived(at: now) ? "Restore tracker" : "Archive tracker", systemImage: "archivebox") }
                    Button(role: .destructive) { deleting = true } label: { Label("Delete tracker", systemImage: "trash") }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(tracker.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Edit") { editing = true } } }
        .sheet(isPresented: $editing) { TrackerEditor(existing: tracker, nextOrder: tracker.order, existingCategories: []) }
        .sheet(item: $resetEditor) { draft in
            ResetEditor(tracker: tracker, draft: draft)
        }
        .fullScreenCover(isPresented: $fullScreen) {
            NavigationStack {
                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    ScrollView {
                        VStack(spacing: 26) {
                            Image(systemName: tracker.icon).font(.system(size: 46)).foregroundStyle(tracker.tint)
                            Text(tracker.title).font(.largeTitle.bold()).multilineTextAlignment(.center)
                            let reading = tracker.reading(at: timeline.date)
                            Text(reading.label).font(.headline).foregroundStyle(.secondary)
                            CounterGrid(reading: reading, now: timeline.date, format: format, tint: tracker.tint, large: true)
                            if let progress = tracker.progress(at: timeline.date) {
                                ProgressView(value: progress).tint(tracker.tint)
                            }
                        }.padding(28).frame(maxWidth: 560)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(tracker.tint.opacity(0.06))
                }
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { fullScreen = false } } }
            }
        }
        .confirmationDialog("Permanently delete this tracker and all its history?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Delete tracker", role: .destructive) {
                context.delete(tracker)
                do { try context.save(); WidgetSync.refresh(context); dismiss() } catch { context.rollback(); self.error = error.localizedDescription }
            }
        }
        .confirmationDialog("Remove this reset record?", isPresented: Binding(get: { removeReset != nil }, set: { if !$0 { removeReset = nil } }), titleVisibility: .visible) {
            Button("Remove record", role: .destructive) {
                if let id = removeReset?.id { tracker.resets = tracker.resets.filter { $0.id != id }; save() }
                removeReset = nil
            }
        } message: { Text("This recalculates your streak lengths.") }
        .alert("Unable to save", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK", role: .cancel) {} } message: { Text(error ?? "") }
    }

    @ViewBuilder private func habitSections(_ now: Date) -> some View {
        let current = tracker.streakSeconds(at: now)
        let lengths = tracker.streaks(at: now)
        let days = current / 86400
        Section("Streaks") {
            LabeledContent("Current", value: TimeMath.durationDescription(current))
            LabeledContent("Longest", value: TimeMath.durationDescription(max(current, lengths.max() ?? 0)))
            LabeledContent("Average completed", value: lengths.isEmpty ? "—" : TimeMath.durationDescription(lengths.reduce(0, +) / Double(lengths.count)))
            LabeledContent("Recorded resets", value: "\(lengths.count)")
            Button {
                let resetTime = Date()
                if resetTime >= tracker.effectiveAnchor {
                    resetEditor = ResetDraft(date: resetTime)
                }
            } label: { Label("Record a reset", systemImage: "arrow.counterclockwise") }
        }
        if tracker.costPerDay > 0 || tracker.minutesPerDay > 0 || tracker.occurrencesPerDay > 0 {
            Section {
                if tracker.costPerDay > 0 {
                    LabeledContent("Money saved", value: (days * tracker.costPerDay).formatted(.currency(code: tracker.currencyCode)))
                }
                if tracker.minutesPerDay > 0 {
                    LabeledContent("Time saved", value: TimeMath.durationDescription(days * tracker.minutesPerDay * 60))
                }
                if tracker.occurrencesPerDay > 0 {
                    LabeledContent("Occurrences avoided", value: (days * tracker.occurrencesPerDay).formatted(.number.precision(.fractionLength(1))))
                }
            } header: { Text("Current streak estimates") } footer: { Text("Calculated using the daily rates you entered. These are estimates, not measured savings.") }
        }
        milestoneSection(now)
        Section("Reset history") {
            if tracker.resets.isEmpty { Text("No resets recorded.").foregroundStyle(.secondary) }
            ForEach(tracker.resets.sorted { $0.date > $1.date }) { entry in
                Button {
                    resetEditor = ResetDraft(id: entry.id, date: entry.date, note: entry.note, editing: true)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.date.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(.primary)
                        if !entry.note.isEmpty { Text(entry.note).font(.subheadline).foregroundStyle(.secondary) }
                    }
                }.swipeActions { Button(role: .destructive) { removeReset = entry } label: { Label("Remove", systemImage: "trash") } }
            }
        }
    }

    private func milestoneSection(_ now: Date) -> some View {
        let earned = tracker.milestones(at: now)
        return Section("Current milestones") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 83), spacing: 8)], spacing: 10) {
                ForEach([1, 3, 7, 14, 30, 60, 90, 180, 365], id: \.self) { days in
                    VStack(spacing: 7) {
                        Image(systemName: earned.contains(days) ? "checkmark.seal.fill" : "seal")
                            .font(.title2).foregroundStyle(earned.contains(days) ? tracker.tint : Color.secondary)
                        Text("\(days) days").font(.caption.weight(.medium))
                    }.frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(tracker.tint.opacity(earned.contains(days) ? 0.12 : 0.03), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("\(days) days, \(earned.contains(days) ? "reached" : "not reached")")
                }
            }
        }
    }

    private func save() {
        do { try context.save(); WidgetSync.refresh(context) } catch { context.rollback(); self.error = error.localizedDescription }
    }
}

struct ResetDraft: Identifiable {
    var id = UUID()
    var date: Date
    var note = ""
    var editing = false
}

struct ResetEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let tracker: Tracker
    @State var draft: ResetDraft
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Reset time", selection: $draft.date, in: tracker.effectiveAnchor...max(tracker.effectiveAnchor, Date()), displayedComponents: [.date, .hourAndMinute])
                    TextField("Optional note", text: $draft.note, axis: .vertical).lineLimit(3...6)
                } footer: {
                    Text("A reset starts a new streak. Previous records stay in your history; you can correct the date later.")
                }
            }
            .navigationTitle(draft.editing ? "Edit reset" : "Record reset")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() } }
            }
            .alert("Could not record reset", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK", role: .cancel) {} } message: { Text(error ?? "") }
        }
    }

    private func save() {
        let now = Date()
        guard now >= tracker.effectiveAnchor else { error = "This habit has not started yet."; return }
        guard draft.date >= tracker.effectiveAnchor, draft.date <= now else { error = "Choose a date between the tracker start and now."; return }
        guard !tracker.resets.contains(where: { $0.id != draft.id && abs($0.date.timeIntervalSince(draft.date)) < 1 }) else {
            error = "A reset is already recorded for this time."; return
        }
        var entries = tracker.resets.filter { $0.id != draft.id }
        entries.append(ResetEntry(id: draft.id, date: draft.date, note: draft.note))
        tracker.resets = entries
        do { try context.save(); WidgetSync.refresh(context); dismiss() } catch { context.rollback(); self.error = error.localizedDescription }
    }
}
