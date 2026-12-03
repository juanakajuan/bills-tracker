# Home-screen widget

The `Next bills` widget (small and medium) shows `Next due` and the next 3 unpaid items across all items, with relative due text and amounts. The small widget puts the amount in the subtitle. It reads the same store through the app group and reloads when the app changes data and at midnight.

## Sub-features

- `widget-list` shows the next 3 unpaid due dates, sorted by date and then name.
- `widget-empty` shows `Nothing due` with no items.
- `widget-paid` shows a paid item at its next period's date.
- `widget-reload` updates after a change in the app.

## How to get to it (user POV)

- Home screen → long-press → `Edit` → `Add Widget` → search `Bills` → pick small or medium → `Add Widget`.

## Driving it with XCUITest (`bin/drive`)

Preconditions:

- `bin/doctor` exits 0, and items exist.

- **Add the widget.** In a journey, `XCUIDevice.shared.press(.home)`, then drive `springboard`: long-press an empty spot, tap `Edit` → `Add Widget`, type `Bills` into the search field, choose `Bills`, choose the size, and tap `Add Widget`. Then `shot(...)` the home screen.
- **Check.** The widget's static texts include `Next due` and the expected 3 names in due order.
- **Reload.** Return to the app (`app.activate()`), mark an item paid, go home again, and take another shot. The paid item has moved to its next date, or dropped out of the top 3.

## Gotchas

- No journey exists yet. Springboard's widget-gallery labels change between iOS versions. Before you write selectors, read the tree from a failed run: XCTest auto-attaches `App UI hierarchy for com.apple.springboard.txt` to the evidence folder.
- WidgetKit can delay a reload by a few seconds. Wait for the text instead of sleeping a fixed time.
