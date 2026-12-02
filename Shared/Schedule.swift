import Foundation

enum Category: String, CaseIterable, Identifiable, Hashable {
    case bill, subscription, rent

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bill: "Bill"
        case .subscription: "Subscription"
        case .rent: "Rent"
        }
    }

    var symbol: String {
        switch self {
        case .bill: "doc.text"
        case .subscription: "arrow.triangle.2.circlepath"
        case .rent: "house"
        }
    }
}

/// When a recurring item falls due. Days past the end of a month land on the month's last day,
/// so "monthly on day 31" is Feb 28 (or 29), Apr 30, and so on, and "yearly on Feb 29" is Feb 28 in common years.
enum DueRule: Hashable {
    case monthly(day: Int)            // 1...31
    case weekly(weekday: Int)         // 1 = Sunday ... 7 = Saturday, as in Calendar
    case yearly(month: Int, day: Int) // month 1...12, day 1...31

    /// The first due date on or after the day that contains `date`, at the start of that day.
    func nextDue(onOrAfter date: Date, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: date)
        let parts = calendar.dateComponents([.year, .month], from: today)
        let year = parts.year!, month = parts.month!
        switch self {
        case .weekly(let weekday):
            let current = calendar.component(.weekday, from: today)
            let delta = ((weekday - current) % 7 + 7) % 7
            return calendar.date(byAdding: .day, value: delta, to: today)!
        case .monthly(let day):
            let candidate = Self.clamped(year: year, month: month, day: day, calendar)
            return candidate >= today ? candidate : Self.clamped(year: year, month: month + 1, day: day, calendar)
        case .yearly(let dueMonth, let day):
            let candidate = Self.clamped(year: year, month: dueMonth, day: day, calendar)
            return candidate >= today ? candidate : Self.clamped(year: year + 1, month: dueMonth, day: day, calendar)
        }
    }

    /// Every due date from the day of `start` through the day of `end`, inclusive.
    func occurrences(from start: Date, through end: Date, calendar: Calendar = .current) -> [Date] {
        let last = calendar.startOfDay(for: end)
        var result: [Date] = []
        var due = nextDue(onOrAfter: start, calendar: calendar)
        while due <= last {
            result.append(due)
            due = nextDue(onOrAfter: calendar.date(byAdding: .day, value: 1, to: due)!, calendar: calendar)
        }
        return result
    }

    var occurrencesPerYear: Decimal {
        switch self {
        case .monthly: 12
        case .weekly: 52
        case .yearly: 1
        }
    }

    func summary(calendar: Calendar = .current) -> String {
        switch self {
        case .monthly(let day): day > 28 ? "Monthly on day \(day) or the last day" : "Monthly on day \(day)"
        case .weekly(let weekday): "Weekly on \(calendar.weekdaySymbols[weekday - 1])"
        case .yearly(let month, let day): "Yearly on \(calendar.monthSymbols[month - 1]) \(day)"
        }
    }

    private static func clamped(year: Int, month: Int, day: Int, _ calendar: Calendar) -> Date {
        var y = year, m = month
        while m > 12 { m -= 12; y += 1 }
        let first = calendar.date(from: DateComponents(year: y, month: m, day: 1))!
        let length = calendar.range(of: .day, in: .month, for: first)!.count
        return calendar.date(from: DateComponents(year: y, month: m, day: min(max(day, 1), length)))!
    }
}

/// The scheduling facts of one item, without storage.
struct DueItem {
    var amount: Decimal
    var rule: DueRule
    /// The due date the user marked paid. It covers that one period only.
    var paidDueDate: Date?
}

enum Schedule {
    /// The current period's due date: the next one on or after today.
    static func currentDue(_ item: DueItem, today: Date, calendar: Calendar = .current) -> Date {
        item.rule.nextDue(onOrAfter: today, calendar: calendar)
    }

    static func isPaid(_ item: DueItem, today: Date, calendar: Calendar = .current) -> Bool {
        guard let paid = item.paidDueDate else { return false }
        return calendar.isDate(paid, inSameDayAs: currentDue(item, today: today, calendar: calendar))
    }

    /// The next due date that still needs paying: the current one, or the one after it once the current one is paid.
    static func nextUnpaidDue(_ item: DueItem, today: Date, calendar: Calendar = .current) -> Date {
        let current = currentDue(item, today: today, calendar: calendar)
        guard isPaid(item, today: today, calendar: calendar) else { return current }
        return item.rule.nextDue(onOrAfter: calendar.date(byAdding: .day, value: 1, to: current)!, calendar: calendar)
    }

    /// Unpaid total due within `days` calendar days starting today (today counts as day 1).
    /// Weekly items count once per occurrence in the window.
    static func totalDue(_ items: [DueItem], today: Date, days: Int, calendar: Calendar = .current) -> Decimal {
        let start = calendar.startOfDay(for: today)
        let end = calendar.date(byAdding: .day, value: days - 1, to: start)!
        var total: Decimal = 0
        for item in items {
            for due in item.rule.occurrences(from: start, through: end, calendar: calendar) {
                if let paid = item.paidDueDate, calendar.isDate(paid, inSameDayAs: due) { continue }
                total += item.amount
            }
        }
        return total
    }

    /// What an item costs per month on average: weekly is x52/12, yearly is /12.
    static func monthlyEquivalent(_ item: DueItem) -> Decimal {
        item.amount * item.rule.occurrencesPerYear / 12
    }

    /// Reminder time: the day before `due`, at `hour`:00.
    static func reminderDate(forDue due: Date, hour: Int = 9, calendar: Calendar = .current) -> Date {
        let dayBefore = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: due))!
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: dayBefore)!
    }
}

extension Decimal {
    var currency: String {
        formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
    }
}

enum DueText {
    static func relative(_ due: Date, today: Date, calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: calendar.startOfDay(for: due)).day ?? 0
        switch days {
        case ..<1: return "Today"
        case 1: return "Tomorrow"
        case 2..<7: return "In \(days) days"
        default: return due.formatted(.dateTime.month(.abbreviated).day())
        }
    }
}
