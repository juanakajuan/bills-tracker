# Add an item

A user adds a bill, subscription or rent with a name, amount, category and a repeat rule (monthly on a day, weekly on a weekday, yearly on a date). It then appears under Upcoming, sorted by next due date, and gets a reminder for 09:00 the day before it is due.

## Sub-features

- `add-empty` adds the first item from the empty state.
- `add-toolbar` adds a further item from the toolbar `Add` button.
- `add-validate` keeps `Save` disabled until the name is non-blank and the amount is a positive number.
- `add-rules` saves monthly, weekly and yearly rules. The form footer shows `Next due <date>`.
- `add-cancel` discards the sheet with `Cancel`.
- `add-permission` asks for notification permission after the first save.

## How to get to it (user POV)

- Empty Home: tap `Add your first item`.
- Home with items: tap the `+` (`Add`) toolbar button.

## Driving it with XCUITest (`bin/drive`)

Preconditions:

- `bin/doctor` exits 0. For `add-empty`, the store has 0 items, so use a fresh `bin/launch`.

- **Open the form.** Tap `Add your first item` (or `Add`). Nav bar `New item` appears, and `Save` is disabled.
- **Fill it.** `fillForm(name: "Phone", amount: "40", category: "Bill", repeats: "Monthly", day: 15)`. `Save` becomes enabled.
- **Save.** Tap `Save`, then `allowNotificationsIfAsked()`. Home shows a row `Phone` with subtitle `Bill · <when>` and `$40.00`.
- **Side effects.** `store.txt` has `Phone | 40 | bill | monthly | 15`. `reminders.txt` has `fires <due-1> 09:00 | "Phone is due tomorrow" | $40.00 · Bill`.
- Proven by `AddItemJourney.testAddMonthlyBillFromEmptyState` (`add-empty`, `add-validate`, `add-permission`).

## Gotchas

- The `Day of month` menu lists 1–31. `pick` swipes up once if the day is not visible.
- The amount is read with the simulator's locale decimal separator. The default en_US uses `.`.
- The permission prompt appears only after the first save on a fresh simulator. Later journeys see no prompt, which is why the helper waits only 3 s.
- `add-toolbar`, `add-cancel`, and weekly and yearly rules have no journey yet.
