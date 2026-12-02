import XCTest
@testable import BillsTracker

final class ScheduleTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func day(_ y: Int, _ m: Int, _ d: Int, hour: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }

    private func next(_ rule: DueRule, _ y: Int, _ m: Int, _ d: Int) -> Date {
        rule.nextDue(onOrAfter: day(y, m, d), calendar: cal)
    }

    // MARK: Monthly, day 31 in short months

    func testMonthlyDay31FallsOnLastDayOfShortMonths() {
        let rule = DueRule.monthly(day: 31)
        XCTAssertEqual(next(rule, 2026, 2, 10), day(2026, 2, 28))   // common year February
        XCTAssertEqual(next(rule, 2028, 2, 10), day(2028, 2, 29))   // leap year February
        XCTAssertEqual(next(rule, 2026, 4, 1), day(2026, 4, 30))    // 30-day month
        XCTAssertEqual(next(rule, 2026, 1, 31), day(2026, 1, 31))   // due today counts
        XCTAssertEqual(next(rule, 2026, 3, 1), day(2026, 3, 31))    // back to 31 after a short month
    }

    func testMonthlyDay30And29InFebruary() {
        XCTAssertEqual(next(.monthly(day: 30), 2026, 2, 1), day(2026, 2, 28))
        XCTAssertEqual(next(.monthly(day: 29), 2026, 2, 1), day(2026, 2, 28))
        XCTAssertEqual(next(.monthly(day: 29), 2028, 2, 1), day(2028, 2, 29))
    }

    func testMonthlyAfterDueDayMovesToNextMonth() {
        XCTAssertEqual(next(.monthly(day: 15), 2026, 6, 16), day(2026, 7, 15))
        XCTAssertEqual(next(.monthly(day: 31), 2026, 1, 31).addingTimeInterval(86_400), day(2026, 2, 1))
        XCTAssertEqual(DueRule.monthly(day: 31).occurrences(from: day(2026, 1, 1), through: day(2026, 4, 30), calendar: cal),
                       [day(2026, 1, 31), day(2026, 2, 28), day(2026, 3, 31), day(2026, 4, 30)])
    }

    func testTimeOfDayIsIgnored() {
        XCTAssertEqual(DueRule.monthly(day: 5).nextDue(onOrAfter: day(2026, 6, 5, hour: 23), calendar: cal), day(2026, 6, 5))
    }

    // MARK: Leap years

    func testYearlyFebruary29() {
        let rule = DueRule.yearly(month: 2, day: 29)
        XCTAssertEqual(next(rule, 2026, 3, 1), day(2027, 2, 28))   // next year is common
        XCTAssertEqual(next(rule, 2027, 3, 1), day(2028, 2, 29))   // next year is leap
        XCTAssertEqual(next(rule, 2028, 2, 29), day(2028, 2, 29))
        XCTAssertEqual(next(rule, 2099, 3, 1), day(2100, 2, 28))   // 2100 is not a leap year
        XCTAssertEqual(next(rule, 2399, 3, 1), day(2400, 2, 29))   // 2400 is
    }

    // MARK: Year rollover

    func testMonthlyRollsIntoNextYear() {
        XCTAssertEqual(next(.monthly(day: 5), 2026, 12, 20), day(2027, 1, 5))
        XCTAssertEqual(next(.monthly(day: 31), 2026, 12, 31), day(2026, 12, 31))
    }

    func testYearlyRollsIntoNextYear() {
        XCTAssertEqual(next(.yearly(month: 3, day: 15), 2026, 4, 1), day(2027, 3, 15))
        XCTAssertEqual(next(.yearly(month: 1, day: 1), 2026, 12, 31), day(2027, 1, 1))
    }

    func testWeeklyRollsIntoNextYear() {
        // 2026-12-31 is a Thursday; the next Monday is 2027-01-04.
        XCTAssertEqual(cal.component(.weekday, from: day(2026, 12, 31)), 5)
        XCTAssertEqual(next(.weekly(weekday: 2), 2026, 12, 31), day(2027, 1, 4))
        XCTAssertEqual(next(.weekly(weekday: 5), 2026, 12, 31), day(2026, 12, 31))
    }

    // MARK: Paid state, totals, reminders

    func testPaidCoversOnlyThatPeriod() {
        let item = DueItem(amount: 50, rule: .monthly(day: 10), paidDueDate: day(2026, 12, 10))
        XCTAssertTrue(Schedule.isPaid(item, today: day(2026, 12, 3), calendar: cal))
        XCTAssertEqual(Schedule.nextUnpaidDue(item, today: day(2026, 12, 3), calendar: cal), day(2027, 1, 10))
        XCTAssertFalse(Schedule.isPaid(item, today: day(2026, 12, 11), calendar: cal))
    }

    func testTotalsCountEachOccurrenceAndSkipPaid() {
        // 2026-12-01 is a Tuesday. Mondays in the next 30 days: Dec 7, 14, 21, 28.
        let today = day(2026, 12, 1)
        let weekly = DueItem(amount: 10, rule: .weekly(weekday: 2))
        var monthly = DueItem(amount: 100, rule: .monthly(day: 5))
        XCTAssertEqual(Schedule.totalDue([weekly, monthly], today: today, days: 7, calendar: cal), 110)
        XCTAssertEqual(Schedule.totalDue([weekly, monthly], today: today, days: 30, calendar: cal), 140)
        monthly.paidDueDate = day(2026, 12, 5)
        XCTAssertEqual(Schedule.totalDue([weekly, monthly], today: today, days: 7, calendar: cal), 10)
        // Window boundary: day 7 is Dec 7, day 8 would be Dec 8.
        XCTAssertEqual(Schedule.totalDue([DueItem(amount: 1, rule: .monthly(day: 8))], today: today, days: 7, calendar: cal), 0)
    }

    func testReminderIsDayBeforeAtNine() {
        XCTAssertEqual(Schedule.reminderDate(forDue: day(2027, 1, 1), calendar: cal), day(2026, 12, 31, hour: 9))
        XCTAssertEqual(Schedule.reminderDate(forDue: day(2028, 3, 1), calendar: cal), day(2028, 2, 29, hour: 9))
    }

    func testMonthlyEquivalent() {
        XCTAssertEqual(Schedule.monthlyEquivalent(DueItem(amount: 120, rule: .yearly(month: 1, day: 1))), 10)
        XCTAssertEqual(Schedule.monthlyEquivalent(DueItem(amount: 3, rule: .weekly(weekday: 1))), 13)
        XCTAssertEqual(Schedule.monthlyEquivalent(DueItem(amount: 42, rule: .monthly(day: 1))), 42)
    }
}
