import XCTest

/// features/mark-paid.md: the row's circle button marks the current period paid and back.
final class MarkPaidJourney: Journey {
    func testTogglePaidFromRow() {
        // Due today, so it counts in "Next 7 days" until paid.
        let today = Calendar.current.component(.day, from: Date())
        let name = "Water \(Int(Date().timeIntervalSince1970) % 10000)"
        addItem(name: name, amount: "25", category: "Bill", repeats: "Monthly", day: today)
        let row = row(name)
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertNotNil(label(in: row, startingWith: "Bill · Today"))
        let unpaidTotal = total("Next 7 days")
        shot("01-unpaid")

        row.buttons["Mark paid"].tap()
        XCTAssertTrue(row.buttons["Mark unpaid"].waitForExistence(timeout: 3))
        XCTAssertNotNil(label(in: row, startingWith: "Bill · Today · Paid"))
        XCTAssertNotEqual(total("Next 7 days"), unpaidTotal, "paying a due-today item lowers the 7-day total")
        shot("02-paid")

        row.buttons["Mark unpaid"].tap()
        XCTAssertTrue(row.buttons["Mark paid"].waitForExistence(timeout: 3))
        XCTAssertEqual(total("Next 7 days"), unpaidTotal)
        shot("03-unpaid-again")

        // Leave it paid so bin/inspect shows the stored paid date and the reminder moved to next month.
        row.buttons["Mark paid"].tap()
        XCTAssertTrue(row.buttons["Mark unpaid"].waitForExistence(timeout: 3))
        shot("04-paid-final")
    }
}
