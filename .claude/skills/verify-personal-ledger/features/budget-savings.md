# Budget and savings

The user sets a monthly budget in Settings and marks special purchases as paid from Savings. The ledger header shows monthly spending against the budget ("of RM 1,600.00 · RM 1,550.00 left") and a separate savings total ("RM 120.00 from savings"). Savings purchases never change what is left of the budget.

## Sub-features

- `budget-set` saves a monthly budget from Settings, which then shows it on the `Monthly budget` row.
- `budget-left` shows the budget and what is left under the header total.
- `savings-mark` puts a purchase in Savings through the `Paid from` switch, tags its row `Savings`, and totals it separately.
- `bucket-edit` moves a purchase between buckets by editing it.
- `budget-persist` keeps the budget and each bucket after a relaunch.
- `budget-over` shows `RM X over` in red in the header, and under the month in the history drawer.

## How to get to it (user POV)

- Tap `Ledger history`, then `Settings`, then the `Monthly budget` row.
- In the Add or Edit sheet, use the `Paid from` switch: `Monthly budget` or `Savings`.

## Driving it with Maestro

Preconditions:

- Baseline state from the [map](./README.md), with no budget saved.

Run everything below with `$V flow budget-savings`.

- **Set the budget.** Open Settings. The row reads `Monthly budget, Not set`. Tap it, key in 1-6-0-0-0-0 and tap `Save`. The row reads `Monthly budget, RM 1,600.00`.
- **Spend from the budget.** Add RM 50.00 at `Kopitiam`. The header reads `of RM 1,600.00 · RM 1,550.00 left`, with no savings line.
- **Spend from savings.** Add RM 120.00 at `Birthday` with `Savings` selected. The row shows a `Savings` tag, `RM 120.00 from savings` appears, and the budget line doesn't change.
- **Move it by editing.** Edit `Birthday` and pick `Monthly budget`. The header reads `RM 170.00` and `RM 1,430.00 left`, and the savings line is gone. Move it back to `Savings`.
- **Confirm persistence.** The flow relaunches. Both header lines are unchanged.
- **Go over budget.** Add RM 1,600.00 at `Laptop`. The header reads `RM 1,650.00` and `of RM 1,600.00 · RM 50.00 over`. Open the drawer: `RM 50.00 over` sits under November. The red colour is checked by eye in screenshots 11 and 12, since Maestro can't assert colour.
- **Proof.** Run `$V db budget`: `Birthday` has `bucket` = `savings` and `Kopitiam` has `monthly`, both with positive amounts. Run `$V defaults budget`: `monthlyBudgetSchedule` maps the current `YYYY-MM` to `1600.00`.

## Gotchas

- The Settings row is one accessibility element, `Monthly budget, <value>`. Match the whole label.
- The drawer slides in. Wait for `Ledgers` and the animation to end before tapping `Settings`, or the tap misses.
- The Edit sheet opens with the number pad up, and it covers `Paid from`. A tap there types a digit into the amount (seen: RM 120.00 became RM 1,200.04). Tap the merchant field and press `Enter` first.
- A brand-new simulator from `up` can open on iOS Settings. Run `$V reset` before the flow even straight after `up`.
- **Not verified here:** an Apple Pay entry landing in Monthly budget, dark mode, the payment-method filter hiding the "left" line, and changing the budget in a later month.
