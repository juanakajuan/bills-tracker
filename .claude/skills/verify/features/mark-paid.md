# Mark paid / unpaid

The circle at the left of each Upcoming row marks the item's current period paid. The row gets a strikethrough and `· Paid`, the unpaid totals drop, and the reminder moves to the next period. Tapping it again undoes this.

## Sub-features

- `paid-toggle` marks the current period paid and back from the row.
- `paid-totals` removes a paid occurrence from `Next 7 days` and `Next 30 days`.
- `paid-reminder` reschedules the reminder to the day before the next unpaid due date.
- `paid-notification` uses the reminder's `Mark paid` action. See [reminders.md](./reminders.md).

## How to get to it (user POV)

- Home → Upcoming row → tap the circle (`Mark paid` / `Mark unpaid`).
- From the reminder banner: long-press → `Mark paid`. See [reminders.md](./reminders.md).

## Driving it with XCUITest (`bin/drive`)

Preconditions:

- `bin/doctor` exits 0. The journey adds its own item, due today (`day` = today's day of month).

- **Seed through the UI.** `addItem(name: "Water <n>", amount: "25", day: <today>)`. The row subtitle is `Bill · Today`. Read `total("Next 7 days")`.
- **Mark paid.** Tap `row.buttons["Mark paid"]`. The button becomes `Mark unpaid`, the subtitle becomes `Bill · Today · Paid`, and the 7-day total drops.
- **Undo.** Tap `Mark unpaid`. The 7-day total returns to its earlier value.
- **Side effects.** Leave it paid. `store.txt` shows `paid_due` = today 00:00. `reminders.txt` shows the item firing the day before next month's due date, not tomorrow's.
- Proven by `MarkPaidJourney.testTogglePaidFromRow` (`paid-toggle`, `paid-totals`, `paid-reminder`).

## Gotchas

- Paid covers one period only. On the day after the due date the row turns unpaid again for the next period. That is expected.
- Rows are sorted by due date and then by name, so the row index changes. Always find a row by its name.
- `Next 7 days` and `Next 30 days` share one cell, and their accessibility order is not top to bottom. Use `total(...)`, which reads them by layout.
