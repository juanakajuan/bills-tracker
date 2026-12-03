import XCTest

/// features/add-item.md: empty state -> New item sheet -> saved row on Home.
final class AddItemJourney: Journey {
    func testAddMonthlyBillFromEmptyState() {
        XCTAssertTrue(app.staticTexts["No bills yet"].waitForExistence(timeout: 5), "run on a fresh simulator: bin/launch")
        shot("01-empty-state")

        app.buttons["Add your first item"].tap()
        XCTAssertTrue(app.navigationBars["New item"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["New item"].buttons["Save"].isEnabled, "Save is disabled until name and amount are set")
        fillForm(name: "Phone", amount: "40", category: "Bill", repeats: "Monthly", day: 15)
        XCTAssertTrue(app.navigationBars["New item"].buttons["Save"].isEnabled)
        shot("02-form-filled")

        app.navigationBars["New item"].buttons["Save"].tap()
        allowNotificationsIfAsked()
        XCTAssertTrue(row("Phone").waitForExistence(timeout: 5))
        XCTAssertNotNil(row("Phone").staticTexts.allElementsBoundByIndex.first { $0.label.hasSuffix("40.00") })
        XCTAssertNotNil(label(in: row("Phone"), startingWith: "Bill · "))
        shot("03-home-with-item")
    }
}
