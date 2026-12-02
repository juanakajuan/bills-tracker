import SwiftUI
import SwiftData

struct ItemForm: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let item: BillItem?

    private enum Repeat: String, CaseIterable, Identifiable {
        case monthly = "Monthly", weekly = "Weekly", yearly = "Yearly"
        var id: String { rawValue }
    }

    @State private var name = ""
    @State private var amountText = ""
    @State private var category: Category = .bill
    @State private var repeatKind: Repeat = .monthly
    @State private var day = 1
    @State private var weekday = 2
    @State private var month = 1

    private let calendar = Calendar.current

    init(item: BillItem?) {
        self.item = item
        guard let item else { return }
        _name = State(initialValue: item.name)
        _amountText = State(initialValue: item.amount.formatted(.number.grouping(.never)))
        _category = State(initialValue: item.category)
        switch item.rule {
        case .monthly(let d):
            _repeatKind = State(initialValue: .monthly); _day = State(initialValue: d)
        case .weekly(let w):
            _repeatKind = State(initialValue: .weekly); _weekday = State(initialValue: w)
        case .yearly(let m, let d):
            _repeatKind = State(initialValue: .yearly); _month = State(initialValue: m); _day = State(initialValue: d)
        }
    }

    private var rule: DueRule {
        switch repeatKind {
        case .monthly: .monthly(day: day)
        case .weekly: .weekly(weekday: weekday)
        case .yearly: .yearly(month: month, day: day)
        }
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// The typed amount, read with the user's decimal separator. Nil until it is a positive number.
    private var amount: Decimal? {
        guard let value = Decimal(string: amountText, locale: .current), value > 0 else { return nil }
        return value
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    HStack {
                        Text(Locale.current.currencySymbol ?? "").foregroundStyle(.secondary)
                        TextField("Amount", text: $amountText)
                            .keyboardType(.decimalPad)
                    }
                    Picker("Category", selection: $category) {
                        ForEach(Category.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) }
                    }
                }

                Section {
                    Picker("Repeats", selection: $repeatKind) {
                        ForEach(Repeat.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    switch repeatKind {
                    case .monthly:
                        dayPicker
                    case .weekly:
                        Picker("Day", selection: $weekday) {
                            ForEach(1...7, id: \.self) { Text(calendar.weekdaySymbols[$0 - 1]).tag($0) }
                        }
                    case .yearly:
                        Picker("Month", selection: $month) {
                            ForEach(1...12, id: \.self) { Text(calendar.monthSymbols[$0 - 1]).tag($0) }
                        }
                        dayPicker
                    }
                } footer: {
                    Text("Next due \(rule.nextDue(onOrAfter: .now).formatted(date: .abbreviated, time: .omitted)). Days past the end of a month fall on its last day.")
                }

                if let item {
                    Section {
                        Button("Delete item", role: .destructive) {
                            context.delete(item)
                            BillActions.changed(context)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(item == nil ? "New item" : "Edit item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(trimmedName.isEmpty || amount == nil)
                }
            }
        }
    }

    private var dayPicker: some View {
        Picker("Day of month", selection: $day) {
            ForEach(1...31, id: \.self) { Text("\($0)").tag($0) }
        }
    }

    private func save() {
        guard let amount else { return }
        if let item {
            if item.rule != rule { item.paidDueDate = nil }
            item.name = trimmedName
            item.amount = amount
            item.category = category
            item.rule = rule
        } else {
            context.insert(BillItem(name: trimmedName, amount: amount, category: category, rule: rule))
        }
        BillActions.changed(context)
        dismiss()
        if item == nil {
            Task {
                await Reminders.requestAuthorization()
                BillActions.changed(context)
            }
        }
    }
}
