# Reminders and the Mark paid action

Each item has one local notification at 09:00 the day before its next unpaid due date: title `<name> is due tomorrow`, body `<amount> · <category>`, with a `Mark paid` action. Every add, edit, delete or pay replaces all pending reminders.

## Sub-features

- `reminder-schedule` schedules one pending reminder per item at the right time.
- `reminder-reschedule` moves the reminder after a pay, edit or delete.
- `reminder-skip-past` schedules nothing when the 09:00-the-day-before time has already passed. For example, an item due today has no reminder until it is paid.
- `reminder-action` makes `Mark paid` on the delivered notification mark that period paid without opening the app.

## How to get to it (user POV)

- Permission: the system prompt after the first save.
- The reminder banner, or Notification Center, on the day before → long-press → `Mark paid`.

## Driving it with XCUITest (`bin/drive`) and `bin/inspect`

Preconditions:

- `bin/doctor` exits 0, and notification permission is allowed (any journey that used `addItem` on this simulator).

- **Schedule.** After any journey, `reminders.txt` (or `bin/inspect`) lists `fires YYYY-MM-DD 09:00 | "<name> is due tomorrow" | … | category BILL_DUE | due <date>`. Check that `fires` is the day before `due`.
- **Reschedule.** `MarkPaidJourney` proves a paid item moves to the day before next period's due date.
- **Skip past.** Add an item due today, unpaid. `reminders.txt` has no line for it.
- **Action.** Not driven yet. A scheduled reminder only delivers at its real fire time (09:00 the day before), and `simctl` cannot move the simulator clock, so a journey can't make it appear on demand. Report `reminder-action` as unverified unless a run happens to span a fire time: add an item due tomorrow before 09:00, wait for the banner, long-press it in `springboard`, tap `Mark paid`, then check `store.txt` `paid_due`.

## Gotchas

- `bin/pending-reminders` reads the simulator's private notification store (`data/Library/UserNotifications`). If a future iOS changes that format, it prints an error. Fix the reader. Do not assume there are no reminders.
- Reminders fire in the simulator's time zone, which is the Mac's.
- `simctl push` delivers a remote push, which does not go through the app's scheduling path. Do not use it as proof of `reminder-schedule`.
