import SwiftUI
import SwiftData
import UniformTypeIdentifiers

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
            } header: { Text("Privacy") } footer: { Text("Your tracker data is saved locally. Export backups to your chosen Files location. Live sync is planned. Deleting the app can delete its data.") }
            Section {
                LabeledContent("Shared container", value: WidgetData.fileURL == nil ? "Unavailable" : "Available")
                Button("Refresh Home Screen widgets") { WidgetSync.refresh(context, force: true) }
                    .disabled(WidgetData.fileURL == nil)
            } header: { Text("Widgets") } footer: {
                Text("Add an Iter Vitae widget from the iOS Home Screen gallery. Touch and hold it, then choose Edit Widget to select a tracker. Widget data requires matching App Group signing.")
            }
            Section("Backup and restore") {
                NavigationLink("Manage backups") { BackupView() }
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

private struct BackupRecord: Codable {
    var id: UUID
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
    init(_ t: Tracker) {
        id = t.id
        title = t.title
        kindRaw = t.kindRaw
        anchor = t.anchor
        created = t.created
        progressStart = t.progressStart
        allDay = t.allDay
        repeatRaw = t.repeatRaw
        endRaw = t.endRaw
        formatRaw = t.formatRaw
        icon = t.icon
        colorName = t.colorName
        category = t.category
        favorite = t.favorite
        archived = t.archived
        order = t.order
        note = t.note
        costPerDay = t.costPerDay
        minutesPerDay = t.minutesPerDay
        occurrencesPerDay = t.occurrencesPerDay
        currencyCode = t.currencyCode
        goalDays = t.goalDays
        resetData = t.resetData
    }
    func apply(to t: Tracker) {
        t.title = title
        t.kindRaw = kindRaw
        t.anchor = anchor
        t.created = created
        t.progressStart = progressStart
        t.allDay = allDay
        t.repeatRaw = repeatRaw
        t.endRaw = endRaw
        t.formatRaw = formatRaw
        t.icon = icon
        t.colorName = colorName
        t.category = category
        t.favorite = favorite
        t.archived = archived
        t.order = order
        t.note = note
        t.costPerDay = costPerDay
        t.minutesPerDay = minutesPerDay
        t.occurrencesPerDay = occurrencesPerDay
        t.currencyCode = currencyCode
        t.goalDays = goalDays
        t.resetData = resetData
    }
    var valid: Bool {
        TrackerKind(rawValue: kindRaw) != nil && RepeatRule(rawValue: repeatRaw) != nil &&
        EndBehavior(rawValue: endRaw) != nil && CounterFormat(rawValue: formatRaw) != nil &&
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        (0...3650).contains(goalDays) &&
        [costPerDay, minutesPerDay, occurrencesPerDay].allSatisfy { $0.isFinite && $0 >= 0 && $0 <= 1_000_000 } &&
        (resetData.isEmpty || (try? JSONDecoder().decode([ResetEntry].self, from: resetData)) != nil)
    }
}

private struct BackupPayload: Codable {
    var version = 1
    var date = Date()
    var trackers: [BackupRecord]
    var preferences: [String: String]
    static let keys = ["appearance", "dashboardLayout", "defaultCounterFormat", "sortOrder", "dashboardFilter", "dashboardCategory"]
    static func capture(_ context: ModelContext) throws -> Self {
        let records = try context.fetch(FetchDescriptor<Tracker>()).map(BackupRecord.init)
        let prefs = Dictionary(uniqueKeysWithValues: keys.compactMap { key in UserDefaults.standard.string(forKey: key).map { (key, $0) } })
        return Self(trackers: records, preferences: prefs)
    }
    func validate() throws {
        guard version == 1, Set(trackers.map(\.id)).count == trackers.count, trackers.allSatisfy(\.valid) else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }
    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }
}

private struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

enum LocalBackup {
    static func folder() throws -> URL {
        let url = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("Backups", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    fileprivate static func write(_ payload: BackupPayload, safety: Bool = false) throws {
        let url = try folder()
        let prefix = safety ? "safety-" : "daily-"
        let name = prefix + UUID().uuidString + ".json"
        try payload.encoded().write(to: url.appendingPathComponent(name), options: [.atomic, .completeFileProtection])
        if !safety {
            let files = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.creationDateKey]).filter { $0.lastPathComponent.hasPrefix("daily-") }.sorted {
                ((try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast) > ((try? $1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast)
            }
            for file in files.dropFirst(7) { try? FileManager.default.removeItem(at: file) }
        }
    }
    static func daily(_ context: ModelContext) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: "automaticBackups") else { return }
        if let last = defaults.object(forKey: "lastLocalBackup") as? Date, Calendar.current.isDateInToday(last) { return }
        do {
            try write(BackupPayload.capture(context))
            defaults.set(Date(), forKey: "lastLocalBackup")
        } catch { defaults.set(error.localizedDescription, forKey: "backupError") }
    }
}

private struct BackupView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("automaticBackups") private var automatic = false
    @State private var document = BackupDocument()
    @State private var exporting = false
    @State private var importing = false
    @State private var pending: BackupPayload?
    @State private var confirming = false
    @State private var message = ""
    @State private var files: [URL] = []
    var body: some View {
        Form {
            Section("Cloud or local files") {
                Button("Export backup") {
                    do { document = BackupDocument(data: try BackupPayload.capture(context).encoded()); exporting = true }
                    catch { message = error.localizedDescription }
                }
                Button("Restore from Files") { importing = true }
                Text("Choose iCloud Drive or another installed Files provider. Backups contain private tracker information and are not password encrypted.").font(.footnote)
            }
            Section("Automatic local backups") {
                Toggle("Daily backup on app open", isOn: $automatic)
                Button("Create local backup now") {
                    do { try LocalBackup.write(BackupPayload.capture(context)); reload() }
                    catch { message = error.localizedDescription }
                }
                ForEach(files, id: \.self) { url in
                    Button {
                        do { try preview(Data(contentsOf: url)) } catch { message = error.localizedDescription }
                    } label: {
                        VStack(alignment: .leading) {
                            Text(url.lastPathComponent.hasPrefix("safety-") ? "Safety backup" : "Local backup")
                            Text((try? url.resourceValues(forKeys: [.creationDateKey]).creationDate)?.formatted() ?? url.lastPathComponent).font(.caption)
                        }
                    }
                }
                Text("Local backups are not cloud copies and may disappear if the app is deleted. Seven daily copies are retained.").font(.footnote)
            }
            if !message.isEmpty { Section { Text(message) } }
        }
        .navigationTitle("Backups")
        .onAppear { reload() }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "IterVitae-backup-" + Date().formatted(.iso8601.year().month().day())) { result in
            switch result { case .success: message = "Backup exported."; case .failure(let error): message = error.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                try preview(Data(contentsOf: url))
            } catch { message = error.localizedDescription }
        }
        .confirmationDialog("Replace all current trackers?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Restore backup", role: .destructive) { restore() }
            Button("Cancel", role: .cancel) { pending = nil }
        } message: {
            if let pending { Text("\(pending.trackers.count) trackers from \(pending.date.formatted()). A local safety backup will be created first.") }
        }
    }
    private func reload() {
        files = (try? FileManager.default.contentsOfDirectory(at: LocalBackup.folder(), includingPropertiesForKeys: [.creationDateKey]))?.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent } ?? []
    }
    private func preview(_ data: Data) throws {
        let payload = try JSONDecoder().decode(BackupPayload.self, from: data)
        try payload.validate()
        pending = payload
        confirming = true
    }
    private func restore() {
        guard let payload = pending else { return }
        do {
            try payload.validate()
            try LocalBackup.write(BackupPayload.capture(context), safety: true)
            let current = try context.fetch(FetchDescriptor<Tracker>())
            let incoming = Set(payload.trackers.map(\.id))
            let byID = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })
            for t in current where !incoming.contains(t.id) { context.delete(t) }
            for record in payload.trackers {
                if let t = byID[record.id] { record.apply(to: t) }
                else {
                    let t = Tracker(title: record.title, kind: TrackerKind(rawValue: record.kindRaw) ?? .habit, anchor: record.anchor)
                    t.id = record.id
                    record.apply(to: t)
                    context.insert(t)
                }
            }
            try context.save()
            for key in BackupPayload.keys {
                if let value = payload.preferences[key] { UserDefaults.standard.set(value, forKey: key) }
                else { UserDefaults.standard.removeObject(forKey: key) }
            }
            WidgetSync.refresh(context, force: true)
            message = "Backup restored."
            reload()
        } catch { context.rollback(); message = error.localizedDescription }
        pending = nil
    }
}
