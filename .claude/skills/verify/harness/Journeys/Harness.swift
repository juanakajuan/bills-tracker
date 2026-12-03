import XCTest

/// Shared steps for journeys. Every journey drives the installed app through its accessibility tree,
/// the same way a user taps it, and attaches named screenshots that bin/drive exports as evidence.
class Journey: XCTestCase {
    let app = XCUIApplication(bundleIdentifier: "dev.billstracker.app")
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = false
        app.launch()
    }

    /// Screenshot of the whole device, kept past the test run. Name it for the state it proves.
    func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The first save of a new item asks for notification permission. Answer it if it is showing.
    func allowNotificationsIfAsked(timeout: TimeInterval = 3) {
        let allow = springboard.alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: timeout) { allow.tap() }
    }

    /// Add an item through the New item sheet. `repeats` is "Monthly", "Weekly" or "Yearly".
    /// `day` picks the "Day of month" (monthly, yearly) and `weekday` the "Day" (weekly), by visible label.
    func addItem(name: String, amount: String, category: String = "Bill", repeats: String = "Monthly",
                 day: Int? = nil, weekday: String? = nil, month: String? = nil) {
        let add = app.buttons["Add your first item"].exists ? app.buttons["Add your first item"] : app.navigationBars["Bills"].buttons["Add"]
        add.tap()
        XCTAssertTrue(app.navigationBars["New item"].waitForExistence(timeout: 5))
        fillForm(name: name, amount: amount, category: category, repeats: repeats, day: day, weekday: weekday, month: month)
        app.navigationBars["New item"].buttons["Save"].tap()
        allowNotificationsIfAsked()
        XCTAssertTrue(app.navigationBars["Bills"].waitForExistence(timeout: 5))
    }

    func fillForm(name: String? = nil, amount: String? = nil, category: String? = nil, repeats: String? = nil,
                  day: Int? = nil, weekday: String? = nil, month: String? = nil) {
        if let name { replaceText(app.textFields["Name"], with: name) }
        if let amount { replaceText(app.textFields["Amount"], with: amount) }
        if let category { pick("Category", category) }
        if let repeats { app.segmentedControls.buttons[repeats].tap() }
        if let month { pick("Month", month) }
        if let weekday { pick("Day", weekday) }
        if let day { pick("Day of month", String(day)) }
    }

    /// Form pickers render as menu buttons labelled "<label>, <current value>" (Category's label is just
    /// "Category"; its identifier is the selected symbol). Tap the row, then the option.
    func pick(_ label: String, _ option: String) {
        app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", label, label + ", ")).firstMatch.tap()
        let choice = app.buttons[option].firstMatch
        if !choice.waitForExistence(timeout: 2) {
            // Long menus (Day of month 1...31) scroll.
            app.collectionViews.firstMatch.swipeUp()
        }
        choice.tap()
    }

    func replaceText(_ field: XCUIElement, with text: String) {
        field.tap()
        if let current = field.value as? String, !current.isEmpty, current != field.placeholderValue {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        field.typeText(text)
    }

    /// The Upcoming row for an item. Its text reads "<name>, <Category> · <when>[ · Paid], <amount>".
    func row(_ name: String) -> XCUIElement {
        app.cells.containing(.staticText, identifier: name).firstMatch
    }

    func label(in row: XCUIElement, startingWith prefix: String) -> String? {
        row.staticTexts.allElementsBoundByIndex.map(\.label).first { $0.hasPrefix(prefix) }
    }

    /// The amount shown under a home total, e.g. total("Next 7 days"). Found by layout (the text directly
    /// below the title), because the accessibility order of the two totals is not top-to-bottom.
    func total(_ title: String) -> String {
        let heading = app.staticTexts[title].firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 5), "no total titled \(title)")
        let h = heading.frame
        let below = app.staticTexts.allElementsBoundByIndex
            .filter { abs($0.frame.minX - h.minX) < 2 && $0.frame.minY >= h.maxY - 1 && $0.frame.minY < h.maxY + 60 }
            .min { $0.frame.minY < $1.frame.minY }
        return below?.label ?? ""
    }

    /// On failure, attach the app's accessibility tree (XCTest attaches only Springboard's) so the next
    /// selector fix starts from what was really on screen.
    override func tearDown() {
        if let run = testRun, run.failureCount > 0 {
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "app-accessibility-tree"
            tree.lifetime = .keepAlways
            add(tree)
        }
        super.tearDown()
    }
}
