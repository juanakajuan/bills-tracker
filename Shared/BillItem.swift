import Foundation
import SwiftData

@Model
final class BillItem {
    var id: UUID = UUID()
    var name: String = ""
    var amount: Decimal = 0
    var categoryRaw: String = Category.bill.rawValue
    var ruleKind: String = "monthly"
    var ruleDay: Int = 1
    var ruleMonth: Int = 1
    var paidDueDate: Date?
    var createdAt: Date = Date()

    init(name: String, amount: Decimal, category: Category, rule: DueRule) {
        let raw = Self.encode(rule)
        self.name = name
        self.amount = amount
        self.categoryRaw = category.rawValue
        self.ruleKind = raw.kind
        self.ruleDay = raw.day
        self.ruleMonth = raw.month
    }

    var category: Category {
        get { Category(rawValue: categoryRaw) ?? .bill }
        set { categoryRaw = newValue.rawValue }
    }

    var rule: DueRule {
        get {
            switch ruleKind {
            case "weekly": .weekly(weekday: ruleDay)
            case "yearly": .yearly(month: ruleMonth, day: ruleDay)
            default: .monthly(day: ruleDay)
            }
        }
        set {
            let raw = Self.encode(newValue)
            ruleKind = raw.kind
            ruleDay = raw.day
            ruleMonth = raw.month
        }
    }

    var dueItem: DueItem { DueItem(amount: amount, rule: rule, paidDueDate: paidDueDate) }

    func currentDue(today: Date, calendar: Calendar = .current) -> Date {
        Schedule.currentDue(dueItem, today: today, calendar: calendar)
    }

    func isPaid(today: Date, calendar: Calendar = .current) -> Bool {
        Schedule.isPaid(dueItem, today: today, calendar: calendar)
    }

    private static func encode(_ rule: DueRule) -> (kind: String, day: Int, month: Int) {
        switch rule {
        case .monthly(let day): ("monthly", day, 1)
        case .weekly(let weekday): ("weekly", weekday, 1)
        case .yearly(let month, let day): ("yearly", day, month)
        }
    }
}

/// One on-device store shared by the app and the widget through the app group.
enum Store {
    static let appGroup = "group.dev.billstracker.shared"
    static let shared: ModelContainer = makeContainer()

    private static func makeContainer() -> ModelContainer {
        let schema = Schema([BillItem.self])
        let config: ModelConfiguration
        if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil {
            config = ModelConfiguration(schema: schema, groupContainer: .identifier(appGroup), cloudKitDatabase: .none)
        } else {
            config = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
        }
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not open the bills store: \(error)")
        }
    }
}
