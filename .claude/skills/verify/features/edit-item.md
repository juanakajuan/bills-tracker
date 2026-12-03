# Edit and delete an item

Tapping a row opens `Edit item` with the item's values. Saving updates it. Changing the repeat rule clears the paid mark. An item can be deleted from the edit sheet or by swiping its row.

## Sub-features

- `edit-open` prefills the form from the tapped row.
- `edit-save` updates the name, amount, category and rule.
- `edit-rule-clears-paid` clears the paid mark when the repeat rule changes, and keeps it when the rule is unchanged.
- `delete-sheet` deletes with `Delete item` in the sheet.
- `delete-swipe` deletes by swiping left and tapping `Delete`.

## How to get to it (user POV)

- Home → tap a row (anywhere except the circle).
- Home → swipe a row left → `Delete`.

## Driving it with XCUITest (`bin/drive`)

Preconditions:

- `bin/doctor` exits 0. The journey adds its own item with `addItem`.

- **Open.** `row(name).tap()`. Nav bar `Edit item`; the `Name` field holds the name.
- **Edit.** `fillForm(amount: "55")` and tap `Save`. The row shows `$55.00`. `store.txt` amount is `55`.
- **Rule change clears paid.** Mark the item paid, reopen it, `fillForm(day: <other day>)`, and save. The row is unpaid and `store.txt` `paid_due` is empty.
- **Delete from sheet.** Reopen it and tap `Delete item`. The sheet closes and the row is gone. `store.txt` and `reminders.txt` no longer list it.
- **Delete by swipe.** `row(name).swipeLeft()` and tap `app.buttons["Delete"]`. The row is gone. Check the same side effects.

## Gotchas

- The row's circle button takes the tap if you tap its left edge. `row(name).tap()` taps the centre, which opens Edit.
- No journey exists yet. Write `EditItemJourney` before you claim this feature is verified.
