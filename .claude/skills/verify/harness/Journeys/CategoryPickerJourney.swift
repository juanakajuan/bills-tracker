import XCTest

/// features/add-item.md: the Category picker offers only Bill and Subscription (Rent was removed).
final class CategoryPickerJourney: Journey {
    func testPickerOffersBillAndSubscriptionOnly() {
        XCTAssertTrue(app.staticTexts["No bills yet"].waitForExistence(timeout: 5), "run on a fresh simulator: bin/launch")
        XCTAssertTrue(app.staticTexts["Add your bills and subscriptions to see what's due and get a reminder the day before."].exists)
        shot("01-empty-state")

        app.buttons["Add your first item"].tap()
        XCTAssertTrue(app.navigationBars["New item"].waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", "Category", "Category, ")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Bill"].firstMatch.waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Subscription"].firstMatch.exists)
        XCTAssertFalse(app.buttons["Rent"].exists, "Rent must not be offered")
        shot("02-category-menu-open")

        app.buttons["Subscription"].firstMatch.tap()
        fillForm(name: "Streaming 1", amount: "12", repeats: "Monthly", day: 20)
        shot("03-form-filled")
        app.navigationBars["New item"].buttons["Save"].tap()
        allowNotificationsIfAsked()
        XCTAssertTrue(row("Streaming 1").waitForExistence(timeout: 5))
        XCTAssertNotNil(label(in: row("Streaming 1"), startingWith: "Subscription · "))
        shot("04-home-with-subscription")
    }
}
