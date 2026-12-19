import SwiftUI
import SwiftData

struct TrackerEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Tracker.order) private var allTrackers: [Tracker]
    let existing: Tracker?
    let nextOrder: Int
    let existingCategories: [String]

    @State private var title = ""
    @State private var kind = TrackerKind.habit
    @State private var date = Date()
    @State private var allDay = false
    @State private var repeatRule = RepeatRule.yearly
    @State private var endBehavior = EndBehavior.stop
    @State private var displayFormat = CounterFormat.automatic
    @State private var icon = "leaf"
    @State private var color = "Lagoon"
    @State private var category = ""
    @State private var favorite = false
    @State private var note = ""
    @State private var cost = 0.0
    @State private var minutes = 0.0
    @State private var occurrences = 0.0
    @State private var currency = Locale.current.currency?.identifier ?? "USD"
    @State private var goalDays = 0
    @State private var progressStart = Date()
    @State private var error: String?
    @State private var loaded = false

    private var anchor: Date { allDay ? Calendar.current.startOfDay(for: date) : date }
    private var hasPastResets: Bool { !(existing?.resets.isEmpty ?? true) }
    private var categories: [String] { Array(Set(existingCategories + allTrackers.map(\.category)).filter { !$0.isEmpty }).sorted() }
    private var isElapsed: Bool { kind == .habit || kind == .countUp }
    private var titleValid: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section("Tracker") {
                    TextField("Name", text: $title)
                    Picker("Type", selection: $kind) {
                        ForEach(TrackerKind.allCases) { Label($0.rawValue, systemImage: $0.symbol).tag($0) }
                    }.disabled(hasPastResets)
                    if existing == nil {
                        Menu("Use a preset") {
                            Button("Quit a habit") { preset("New habit", .habit, "leaf", "Health") }
                            Button("Birthday") { preset("Birthday", .recurring, "gift", "Birthdays") }
                            Button("Anniversary") { preset("Anniversary", .recurring, "heart", "Personal") }
                            Button("Payday") { preset("Payday", .recurring, "dollarsign.circle", "Finances"); repeatRule = .weekly }
                            Button("Vacation") { preset("Vacation", .countdown, "airplane", "Travel") }
                            Button("New job") { preset("New job", .countUp, "briefcase", "Work") }
                        }
                    }
                    Toggle("Pin to dashboard", isOn: $favorite)
                }
                Section {
                    Toggle("All-day", isOn: $allDay)
                    DatePicker(isElapsed ? "Start date" : "Event date", selection: $date, displayedComponents: allDay ? [.date] : [.date, .hourAndMinute])
                    if kind == .countdown {
                        Picker("When reached", selection: $endBehavior) {
                            ForEach(EndBehavior.allCases) { Text($0.rawValue).tag($0) }
                        }
                    }
                    if kind == .recurring {
                        Picker("Repeats", selection: $repeatRule) {
                            ForEach(RepeatRule.allCases) { Text($0.rawValue).tag($0) }
                        }
                    }
                    if !isElapsed {
                        DatePicker("Progress begins", selection: $progressStart, displayedComponents: [.date, .hourAndMinute])
                    } else {
                        Stepper(goalDays == 0 ? "No duration goal" : "Goal: \(goalDays) days", value: $goalDays, in: 0...3650)
                        if goalDays > 0 || kind == .habit {
                            HStack {
                                Text("Goal days (0 = none)")
                                Spacer()
                                TextField("0", value: $goalDays, format: .number).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 86)
                            }
                        }
                    }
                } header: { Text("Timing") } footer: {
                    if kind == .habit {
                        Text("You can choose a past, current, or future start date. A future habit counts down to its start, then automatically begins its streak. All-day dates use local midnight.")
                    } else {
                        Text(kind == .recurring ? "Repeats are anchored to the original date. Short months use the nearest valid date." : "All-day dates use local midnight. Live counters are calculated from saved dates.")
                    }
                }
                Section("Personalize") {
                    TextField("Category (optional)", text: $category)
                    if !categories.isEmpty {
                        Menu("Choose existing category") {
                            ForEach(categories, id: \.self) { item in Button(item) { category = item } }
                        }
                    }
                    Picker("Counter display", selection: $displayFormat) {
                        ForEach(CounterFormat.allCases) { Text($0.rawValue).tag($0) }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.adaptive(minimum: 36)), count: 1), spacing: 12) {
                        ForEach(Palette.names, id: \.self) { item in
                            Button { color = item } label: {
                                ZStack {
                                    Circle().fill(Palette.color(item)).frame(width: 32, height: 32)
                                    if color == item { Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white) }
                                }.frame(minWidth: 44, minHeight: 44)
                            }.buttonStyle(.plain).accessibilityLabel(item).accessibilityAddTraits(color == item ? .isSelected : [])
                        }
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 8) {
                        ForEach(Palette.icons, id: \.self) { item in
                            Button {
                                icon = item
                            } label: {
                                Image(systemName: item).frame(width: 44, height: 44)
                                    .foregroundStyle(icon == item ? Color.white : Palette.color(color))
                                    .background(icon == item ? Palette.color(color) : Palette.color(color).opacity(0.10), in: RoundedRectangle(cornerRadius: 11))
                            }.buttonStyle(.plain).accessibilityLabel(item.replacingOccurrences(of: ".", with: " ")).accessibilityAddTraits(icon == item ? .isSelected : [])
                        }
                    }
                }
                if kind == .habit {
                    Section {
                        numberField("Spending per day", value: $cost)
                        TextField("Currency code (USD, EUR…)", text: $currency)
                            .textInputAutocapitalization(.characters).autocorrectionDisabled()
                        numberField("Minutes per day", value: $minutes)
                        numberField("Occurrences per day", value: $occurrences)
                    } header: { Text("Estimated savings") } footer: { Text("Optional estimates based on your previous daily habits. Use zero for any metric you do not want to track.") }
                }
                Section(kind == .habit ? "Why I’m doing this" : "Notes") {
                    TextField("Add something meaningful…", text: $note, axis: .vertical).lineLimit(3...8)
                }
            }
            .navigationTitle(existing == nil ? "New tracker" : "Edit tracker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(!titleValid) }
            }
            .onAppear { if !loaded { load(); loaded = true } }
            .onChange(of: kind) { old, new in
                if existing == nil, icon == old.symbol { icon = new.symbol }
                if existing == nil && date <= Date() && new != .habit && new != .countUp {
                    date = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
                }
            }
            .alert("Could not save tracker", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(error ?? "") }
        }
    }

    private func numberField(_ label: String, value: Binding<Double>) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0", value: value, format: .number.precision(.fractionLength(0...2)))
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(maxWidth: 100)
        }
    }

    private func preset(_ name: String, _ type: TrackerKind, _ symbol: String, _ group: String) {
        title = name; kind = type; icon = symbol; category = group
    }

    private func load() {
        guard let t = existing else { return }
        title = t.title; kind = t.kind; date = t.anchor; allDay = t.allDay
        repeatRule = t.rule; endBehavior = t.behavior; displayFormat = t.format
        icon = t.icon; color = t.colorName; category = t.category; favorite = t.favorite
        note = t.note; cost = t.costPerDay; minutes = t.minutesPerDay; occurrences = t.occurrencesPerDay
        currency = t.currencyCode; goalDays = t.goalDays; progressStart = t.progressStart
    }

    private func save() {
        guard titleValid else { return }
        if kind == .habit, let first = existing?.resets.map(\.date).min(), anchor > first {
            error = "The start date must be on or before your earliest recorded reset."; return
        }
        if !isElapsed && anchor > Date() && progressStart >= anchor {
            error = "The progress start must be earlier than the event."; return
        }
        guard (0...3650).contains(goalDays), [cost, minutes, occurrences].allSatisfy({ $0.isFinite && $0 >= 0 && $0 <= 1_000_000 }) else {
            error = "Use nonnegative values within the supported range."; return
        }
        let code = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard kind != .habit || Locale.commonISOCurrencyCodes.contains(code) else {
            error = "Enter a valid three-letter currency code, such as USD."; return
        }
        let t = existing ?? Tracker(title: title, kind: kind, anchor: anchor, order: nextOrder)
        t.title = title.trimmingCharacters(in: .whitespacesAndNewlines); t.kindRaw = kind.rawValue
        t.anchor = anchor; t.allDay = allDay; t.repeatRaw = repeatRule.rawValue; t.endRaw = endBehavior.rawValue
        t.formatRaw = displayFormat.rawValue; t.icon = icon; t.colorName = color
        t.category = category.trimmingCharacters(in: .whitespacesAndNewlines); t.favorite = favorite
        t.note = note; t.costPerDay = cost; t.minutesPerDay = minutes; t.occurrencesPerDay = occurrences
        t.currencyCode = code; t.goalDays = goalDays; t.progressStart = progressStart
        if existing == nil { context.insert(t) }
        do { try context.save(); WidgetSync.refresh(context); dismiss() } catch { context.rollback(); self.error = error.localizedDescription }
    }
}
