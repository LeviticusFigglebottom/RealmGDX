# Grain, timber and iron in every place that trades (cloud CT, 1 January)

INTERFACE asked whether every size of place has a seller for the goods a beginner needs. Counted with the stalls' own function (`SettlementServices.points_of`), places that lay out [grain, timber, iron] of all that trade:

| Country | Villages | Towns, cities | Hamlets |
| --- | --- | --- | --- |
| number 3: Old Empire 1, Free Cities 2 | 2, 2, 2 of 2, both | all | none there |
| number 3: Frontier Colonies 5 | 2, **0**, 2 of 2 | all | none there |
| number 3: Dark Age 10 | 1, 1, 1 of 1 | all | **0**, 1, **0** of 1 |
| number 5: Old Empire 1 | 3, **2**, 3 of 3 | all | **2, 3, 4** of 10 |
| number 5: Free Cities 2 | 5, **1**, 5 of 5 | all | **9, 4, 6** of 13 |

(My first count of 04:00 UTC read the goods of the people and not of the stalls, and said far fewer.)

**The rule.** `stall_row.staples` in `settlement_people.json`: a staple that no stall of a place lays out lies beside the wares of the stall with the fewest. Nothing else is new: each place's market has always held a handful of every good
(`services.stock_other`, 4) that no stall offered. So the lead's conditions hold by themselves:
1. It comes out of the place's own storehouse and is missing there; empty is "None left today". Nothing comes back within the day, whatever he does and also after a save (`test_staples` ST6); each morning a quarter does.
2. It costs what the place's board says, which is dearer where it is not made, and one market has one price: bought and sold in one place he loses each time.
3. There is no "tomorrow" to keep: what a place has lies there, what it has not is not promised.

**One call for a page:** `SettlementServices.goods_rows(surfaces, slot, point, chronicle, session)` gives `[{good, left, buy, sell, market, why}]` for the stall `point` (`point_near`). The sum for `n` is `ValleySurfaces.trade_total`, and `submit(slot, &"buy", {good, qty, market})` takes stock and coin in one
step or neither.

An older journey has it from its next look at a stall; nothing in a purse, a pack or a stock changes.
