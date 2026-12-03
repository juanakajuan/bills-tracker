---
name: verify
description: Drive the Bills iPhone app (SwiftUI, SwiftData, reminders, home-screen widget) on a fresh, dedicated iOS simulator the way a user taps it, and capture proof (named screenshots, the stored items, the scheduled reminders). Use to prove a change to adding, editing, paying, totals, reminders or the widget works in the real app, not only in unit tests.
---

# Verify the Bills app

The app is iPhone-only SwiftUI. There is no server and no CLI: the surface is the simulator screen. You drive it with **XCUITest journeys** (Swift files in `harness/Journeys/`), run through `bin/drive`, on a simulator that `bin/launch` creates for this run alone. Side effects users cannot see on Home (the SwiftData store, pending reminders) are read straight from that simulator's data dir by `bin/inspect`.

All commands run from the repo root. Paths below are relative to `.claude/skills/verify/`.

## Launch

```sh
.claude/skills/verify/bin/launch            # or: bin/launch "iPhone 17"  (any installed iPhone device type)
```

It creates a new simulator named `Bills Verify <run id>` on the newest iOS runtime that supports the device, boots it, generates the harness project (`harness/project.yml`, which includes the repo's `project.yml` and adds the `VerifyUITests` target) into `build/verify/<run>/work/`, builds, installs the app, then launches it once and checks it is still running after 3 s. **Ready** is the last line `READY <run dir>`. Any other ending is a failure; the build log is `build/verify/<run>/work/build.log`.

The run directory is `build/verify/<run id>/` (`build/` is gitignored); `build/verify/latest` points to the newest run. Every other script defaults to `latest`, or takes the run dir as an argument.

The simulator starts empty: no items, notification permission not yet asked. That is the seed state every journey assumes. There is no seed-data step; a journey creates what it needs through the UI.

Takes about 1–2 minutes (first build), then each `bin/drive` is 30–60 s.

## Doctor

```sh
.claude/skills/verify/bin/doctor             # read-only; exit 0 = worth driving
```

Checks: the simulator exists and its name carries this run's id (so it is ours), it is booted, the app is installed, the app-group container exists, the harness project is generated. It prints the installed build's version and build time, and the item count in the store. Run it first whenever anything looks off. If the build time predates your source change, run `bin/drive` (it rebuilds) or relaunch.

## Drive

```sh
.claude/skills/verify/bin/drive AddItemJourney                     # a whole journey class
.claude/skills/verify/bin/drive MarkPaidJourney/testTogglePaidFromRow
```

`bin/drive` regenerates the harness project, runs `xcodebuild test` for just that journey (incremental build, so your app or journey edits are picked up), exports the journey's named screenshots, runs `bin/inspect` into the same folder, prints the pass/fail lines and exits with the test's status.

To verify something new, write a journey: add `harness/Journeys/<Name>Journey.swift` subclassing `Journey` (in `Harness.swift`). The app is launched for you in `setUp`. Helpers:

| Helper | Does |
|---|---|
| `addItem(name:amount:category:repeats:day:weekday:month:)` | Opens New item from the empty state or the toolbar `Add`, fills it, saves, answers the notification prompt |
| `fillForm(...)`, `pick(label, option)`, `replaceText(field, with:)` | Edit the form fields one by one |
| `row(name)` | The Upcoming row for an item |
| `label(in: row, startingWith: "Bill · ")` | The row's subtitle, e.g. `Bill · Today · Paid` |
| `total("Next 7 days")` / `total("Next 30 days")` | The amount shown under that total |
| `allowNotificationsIfAsked()` | Taps `Allow` on the system prompt if it shows |
| `shot("02-paid")` | A named screenshot kept as evidence |

Stable handles in this app (use these, not coordinates):

- Home: nav bar `Bills`; toolbar button `Add`; empty state text `No bills yet` and button `Add your first item`; section headers `Upcoming`, `Monthly by category`; total titles `Next 7 days`, `Next 30 days`.
- Row: the paid toggle is a button labelled `Mark paid` / `Mark unpaid`; the subtitle reads `<Category> · <Today|Tomorrow|In N days|Mon D>[ · Paid]`; tapping the row opens Edit; swipe left shows `Delete`.
- Form: nav bar `New item` / `Edit item`; buttons `Cancel`, `Save` (disabled until name and a positive amount); text fields `Name`, `Amount`; segmented `Monthly` / `Weekly` / `Yearly`; pickers are buttons labelled `Category`, `Day of month, <n>`, `Day, <weekday>`, `Month, <month>`; edit-only button `Delete item`.

When a selector misses, the failed run's evidence folder has `app-accessibility-tree.txt` (the app's real tree at failure) and a screen recording. Read the tree before guessing a new selector.

## Evidence

Each `bin/drive` writes `build/verify/<run>/evidence/<Journey>-<HHMMSS>/`:

- `NN-<state>.png`: the journey's `shot(...)` screenshots, one before and one after each action
- `store.txt`: every stored item (name, amount, category, rule, day, month, paid due date)
- `reminders.txt`: pending reminders (fire time, title, body, category `BILL_DUE`, the due date and item id)
- `test.log`, `result.xcresult`; on failure also `app-accessibility-tree.txt`, `Screen Recording ….mp4`

Read the store or reminders any time without driving: `bin/inspect` (stdout) or `bin/inspect <run dir> <out dir>`. To read only reminders: `bin/pending-reminders <udid>`.

Proof standards:

- Drive the real user path: taps and typing through the UI. Do not write to the store, call app code, or add launch flags to reach a state.
- Capture the action and the result: a screenshot before and after each step that matters, not only the final screen.
- Verify side effects as well as the screen. An add or edit must show up in `store.txt`. Anything that changes an item must reschedule its line in `reminders.txt`: the reminder fires at 09:00 the day before the next **unpaid** due date.
- Assert values the app computes from today's date by computing them in the journey (see `MarkPaidJourney`). Never hard-code dates.
- No mocks: the app has no network or external system.
- Report a journey that cannot reach its precondition as a failure, with the reason. Never weaken a journey to make it pass.

## Cleanup

```sh
.claude/skills/verify/bin/cleanup            # or: bin/cleanup build/verify/<run id>
```

It shuts down and deletes this run's simulator by UDID, but only if its name carries this run's id. It never touches simulators by name pattern, so your own `iPhone 18 Pro` and other projects' simulators are safe. It removes `work/` (the project, DerivedData). It keeps `build/verify/<run>/evidence/`, which is where proof lives after teardown. Delete old run folders by hand when you no longer need them.

## Isolation

Each `bin/launch` gets its own simulator, so runs can go side by side; pass the run dir to each script so they don't fall back to `latest`. Never drive a simulator this skill didn't create: the user's booted simulator holds their own data.

## Feature map

`features/README.md` indexes the user-facing features and how to prove each. Drive every entry point a feature file lists. A proof through one convenient path is incomplete when the map names others.

## Files

- `bin/launch`, `bin/doctor`, `bin/drive`, `bin/inspect`, `bin/pending-reminders`, `bin/cleanup`: run as shown above. `bin/common.sh` is sourced by the others.
- `harness/project.yml`: the XcodeGen spec for the harness. It includes `../../../../project.yml`.
- `harness/Journeys/*.swift`: `Harness.swift` (the `Journey` base class) plus one journey per proven flow.
