# Bills

A small SwiftUI app for iPhone that tracks recurring bills, subscriptions and rent and shows what is due soon. It is always in dark mode.

- Items have a name, amount, category (bill, subscription, rent), a due rule (monthly on day N, weekly on a weekday, yearly on a date) and a paid mark for the current period.
- Home lists items by next due date, with unpaid totals for the next 7 and 30 days (today counts as day 1) and a monthly total per category.
- A reminder fires at 9:00 the day before each item is due. It has a **Mark paid** action.
- A home-screen widget (small, medium) shows the next 3 unpaid items.
- Data stays on the device in SwiftData, in an app group shared with the widget. No accounts, network or analytics.

Day 29–31 in a short month falls on the month's last day. Yearly on Feb 29 falls on Feb 28 in common years.

## Build and test

Requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen
xcodebuild -scheme BillsTracker -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build test
```

Installing on a device needs your Apple team set under Signing for both the app and widget targets, and the app group `group.dev.billstracker.shared` registered for that team.

## Layout

`Shared/Schedule.swift` holds the due-date logic (pure, unit-tested in `Tests/`). `Shared/BillItem.swift` is the SwiftData model and store. `App/` is the app, reminders and actions. `Widget/` is the widget extension. `Tools/make-icon.swift` renders the app icon (`swift Tools/make-icon.swift`).
