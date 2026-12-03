# Home totals and monthly by category

Home shows the unpaid amount due in the next 7 and 30 days (today counts as day 1, and weekly items count once per occurrence). It also shows a monthly equivalent per category: weekly × 52 / 12, yearly / 12.

## Sub-features

- `totals-7-30` shows unpaid totals for 7 and 30 days, starting today.
- `totals-weekly` counts a weekly item once for each occurrence in the window.
- `category-monthly` shows the monthly equivalent per category (Bill, Subscription, Rent).

## How to get to it (user POV)

- Home, top card (`Next 7 days`, `Next 30 days`) and section `Monthly by category`. These are visible once at least one item exists.

## Driving it with XCUITest (`bin/drive`)

Preconditions:

- A fresh `bin/launch`, or a journey that computes expected totals from what `store.txt` shows before it starts. Totals cover every item on the simulator, not only the journey's own items.

- **Seed.** Add a weekly `Subscription` of `10` on today's weekday, and a yearly `Rent` of `1200`.
- **Read.** `total("Next 7 days")` is `$10.00` (one weekly occurrence) and `total("Next 30 days")` is `$40.00` or `$50.00`, depending on how many of that weekday fall in the 30 days. Compute the count in the journey.
- **Category.** The `Subscription` row in `Monthly by category` shows `$43.33` (10 × 52 / 12), and `Rent` shows `$100.00`.

## Gotchas

- Items from earlier journeys on the same simulator count too. Use a fresh launch, or compute the totals from the store.
- Currency formatting follows the simulator locale (en_US by default: `$1,200.00`).
- No journey exists yet.
