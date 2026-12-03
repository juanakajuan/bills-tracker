# Bills verification map

This directory is the maintained source for verifying what a user can do in Bills. Read this index, then use the matching feature file as the recipe. The driver, helpers and proof standards are in `../SKILL.md`.

## Baseline preconditions

- A run started by `bin/launch` that ended in `READY`, and `bin/doctor` exits 0.
- The simulator is the run's own `Bills Verify <run id>`. Never drive the user's simulators.
- The app starts empty and notification permission has not been asked. Journeys create their own items through the UI and give them unique names (for example `Water <n>`), so they can run in any order on one simulator.

## Driving conventions

- One journey per feature file, in `../harness/Journeys/<Feature>Journey.swift`, run with `bin/drive <Feature>Journey`.
- Use the accessibility handles listed in `../SKILL.md` (labels, nav bar titles), never coordinates.
- Compute anything that depends on today's date inside the journey.
- `shot("NN-state")` before and after every action that changes state.

## Proof

- Screenshots of the action and the resulting state.
- `store.txt` shows the stored change; `reminders.txt` shows each reminder rescheduled after the change.
- Report an entry point you could not drive as not verified, with the reason. Do not count it as covered through another path.

## Features

| Feature | File | Journey |
|---|---|---|
| Add an item | [add-item.md](./add-item.md) | `AddItemJourney` (proven) |
| Mark paid / unpaid | [mark-paid.md](./mark-paid.md) | `MarkPaidJourney` (proven) |
| Edit and delete an item | [edit-item.md](./edit-item.md) | not written yet |
| Home totals and monthly by category | [home-totals.md](./home-totals.md) | not written yet |
| Reminders and the Mark paid action | [reminders.md](./reminders.md) | partly: `reminders.txt` after any journey |
| Home-screen widget | [widget.md](./widget.md) | not written yet |
