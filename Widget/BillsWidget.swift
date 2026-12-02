import SwiftUI
import SwiftData
import WidgetKit

struct DueRow: Hashable {
    let name: String
    let amount: Decimal
    let due: Date
}

struct BillsEntry: TimelineEntry {
    let date: Date
    let rows: [DueRow]
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> BillsEntry {
        BillsEntry(date: .now, rows: [
            DueRow(name: "Rent", amount: 1000, due: .now),
            DueRow(name: "Phone", amount: 40, due: .now),
            DueRow(name: "Streaming", amount: 10, due: .now),
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (BillsEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : Self.load(now: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BillsEntry>) -> Void) {
        let now = Date()
        let calendar = Calendar.current
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!
        completion(Timeline(entries: [Self.load(now: now)], policy: .after(midnight)))
    }

    /// The next three unpaid due dates across all items.
    static func load(now: Date) -> BillsEntry {
        let context = ModelContext(Store.shared)
        let items = (try? context.fetch(FetchDescriptor<BillItem>())) ?? []
        let rows: [DueRow] = items
            .map { (item: BillItem) -> DueRow in
                DueRow(name: item.name, amount: item.amount, due: Schedule.nextUnpaidDue(item.dueItem, today: now))
            }
            .sorted { (a: DueRow, b: DueRow) -> Bool in
                a.due == b.due ? a.name < b.name : a.due < b.due
            }
        return BillsEntry(date: now, rows: Array(rows.prefix(3)))
    }
}

struct BillsWidgetView: View {
    let entry: BillsEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Next due")
                .font(.caption.bold())
                .foregroundStyle(.mint)
            if entry.rows.isEmpty {
                Text("Nothing due").font(.caption).foregroundStyle(.secondary)
            }
            ForEach(entry.rows, id: \.self) { row in
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(row.name).font(.caption).lineLimit(1)
                        Text(family == .systemSmall
                             ? "\(DueText.relative(row.due, today: entry.date)) · \(row.amount.currency)"
                             : DueText.relative(row.due, today: entry.date))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    if family != .systemSmall {
                        Spacer()
                        Text(row.amount.currency).font(.caption).monospacedDigit()
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.colorScheme, .dark)
        .containerBackground(Color(white: 0.11), for: .widget)
    }
}

struct BillsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BillsWidget", provider: Provider()) { BillsWidgetView(entry: $0) }
            .configurationDisplayName("Next bills")
            .description("The next three unpaid bills, subscriptions and rent.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct BillsWidgetBundle: WidgetBundle {
    var body: some Widget { BillsWidget() }
}
