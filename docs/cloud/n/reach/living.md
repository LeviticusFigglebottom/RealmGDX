# Lane N: a week of plain work feeds a man again

Branch `claude/cloud-n-living`, on `claude/cloud-n-b13`. T's finding of 1 January, 05:00 UTC (`test_n_week_e2e`, five rows red). Linux headless. `data/ai/land.json`, and one rule in `valley_land.gd`.

## The cause
A day costs 24 coppers: a bed 20, a meal 4. The yields of water, wood and pen were set on 22 December, when meat stood at four times its base in the home town, so low that no trade printed money. W's truer prices have since brought meat to about 8 coppers, and W raised the quarry for it. Nobody raised the others.

| A week from 150 coppers | Before | Now | What changed |
| --- | --- | --- | --- |
| Fishing, some three hours a day | 129 | **223** | the race gives four fish a day, not two |
| Hunting, four to eight hours | 76 | **218** | a deer is three to four measures, not one or two; the same for one he stalks himself in N's own hunt |
| Strip and pen, 45 minutes | 5, and no bed from the fourth night | **95, and beasts for 120** | three eggs or pails to a basket, not four; the rest of the day is a shift at the forge |
| Quarry, forge | as they were | as they were | |

- **Where meat is dear** it falls with each measure he sells (`market.want_goods`, W's rule for stone), so that the old loop does not come back. W's search for loops, `test_w_no_money_loop`, is green with it.
- **Winter paid less for dearer meat.** The season lifts it from 1.28 to 1.54 of its base, over the mark (1.5) at which a town counts as in want. There each measure sold takes 15 points off, down to a fifth: the hunter got 3 coppers a measure, where autumn paid 7. Now a full stall in want pays no less than a full stall short of want (`ValleyLand.want_floor_glut`, for `want_goods` alone; grain keeps W's rule). Winter pays 9.
- **Strip and pen were never a living:** 45 minutes of a day. The pen's card says so before he buys ("Hens pay for your supper, she says, and not for your bed."), and the test's farmer works the rest of his day.
- `WK07` asked that her purse of 320 should not stretch to 40 measures; at today's price it does. The cartload is 120 now.

## Proof (1 January)
`test_n_week_e2e` fish, hunt, farm, quarry, forge: all rows green. `test_n_land_unit`, `test_n_land_e2e`, `test_n_home_pen_e2e`, `test_w_no_money_loop` green. Fish and hunt also in winter (195 and 259 from 150), spring and summer, quarry and strip in winter: green. The seed of the test only. `test_n_copper_ahead` NOCLIFF keeps the winter rule, with the old fall planted; `test_w_grain_run_live` green. `test_w_trading_days_live` TD1, TD2 are red with and without this.

## Open
**Two hunts stood side by side:** BeastHunt took the arrows meant for ValleyHunt. The cure is on `claude/cloud-n-hunt`, offered to Y, CREATURES and WE.
