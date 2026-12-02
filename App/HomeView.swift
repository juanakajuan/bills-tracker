import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var items: [BillItem]
    @State private var today = Date()
    @State private var adding = false
    @State private var editing: BillItem?

    private var sorted: [BillItem] {
        items.sorted {
            let a = $0.currentDue(today: today), b = $1.currentDue(today: today)
            return a == b ? $0.name < $1.name : a < b
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    ContentUnavailableView {
                        Label("No bills yet", systemImage: "calendar.badge.plus")
                    } description: {
                        Text("Add your bills, subscriptions and rent to see what's due and get a reminder the day before.")
                    } actions: {
                        Button("Add your first item") { adding = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    itemList
                }
            }
            .navigationTitle("Bills")
            .toolbar {
                Button { adding = true } label: { Label("Add", systemImage: "plus") }
            }
            .sheet(isPresented: $adding) { ItemForm(item: nil) }
            .sheet(item: $editing) { ItemForm(item: $0) }
        }
        .task {
            if !items.isEmpty { await Reminders.requestAuthorization() }
            BillActions.changed(context)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { today = Date() }
        }
    }

    private var itemList: some View {
        List {
            Section {
                HStack {
                    total("Next 7 days", days: 7)
                    Divider()
                    total("Next 30 days", days: 30)
                }
            } footer: {
                Text("Unpaid amounts due, starting today.")
            }

            Section("Upcoming") {
                ForEach(sorted) { item in
                    ItemRow(item: item, today: today) {
                        BillActions.togglePaid(item, today: today, context: context)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { editing = item }
                    .swipeActions {
                        Button("Delete", role: .destructive) {
                            context.delete(item)
                            BillActions.changed(context)
                        }
                    }
                }
            }

            Section {
                ForEach(Category.allCases) { category in
                    let sum = items.filter { $0.category == category }
                        .reduce(Decimal(0)) { $0 + Schedule.monthlyEquivalent($1.dueItem) }
                    LabeledContent {
                        Text(sum.currency).monospacedDigit()
                    } label: {
                        Label(category.label, systemImage: category.symbol)
                    }
                }
            } header: {
                Text("Monthly by category")
            } footer: {
                Text("Weekly and yearly items are averaged to a monthly amount.")
            }
        }
    }

    private func total(_ title: String, days: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(Schedule.totalDue(items.map(\.dueItem), today: today, days: days).currency)
                .font(.title2.bold())
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ItemRow: View {
    let item: BillItem
    let today: Date
    let togglePaid: () -> Void

    var body: some View {
        let paid = item.isPaid(today: today)
        HStack(spacing: 12) {
            Button(action: togglePaid) {
                Image(systemName: paid ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(paid ? .mint : .secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(paid ? "Mark unpaid" : "Mark paid")

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.body).strikethrough(paid)
                Text("\(item.category.label) · \(DueText.relative(item.currentDue(today: today), today: today))\(paid ? " · Paid" : "")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(item.amount.currency)
                .monospacedDigit()
                .foregroundStyle(paid ? .secondary : .primary)
        }
    }
}
