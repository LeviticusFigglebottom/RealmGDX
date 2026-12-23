# Lane N: no rest in a battle; the same goods pay less; the outlying purses

Order: INBOX_N 2026-12-22 19:58 ET. Branch `claude/cloud-n-week`, on `cloud-z-nextfix` `bb7e9ebd`. Linux headless; NOT GPU-verified.

## 1. Nobody rests while a battle is open (`test_n_battle_rest_e2e`)

`ValleyRest.fight_refusal(host, slot)` is the one rule: a battle open in the valley (`ValleyBattle.is_active()`: a war's
hosts or a siege's assault), or the slot's own fight. It holds for the wait key, the Flagon's hour and night (also on a
card that stood open when the battle began), the Flagon's hatch room, a bed anywhere in town (`TownLife.no_bed`), the
outlying inns, an owned house and the homestead's bed or blanket. Words: `valley_weave.json` `no_wait_battle`: "Not while
the lines are fighting. Nobody rests until the field is settled."
Planted: the rule as it was (blind to a battle) opens the card in mid-battle.

## 2. Why the week earned 317 a day although the market already gluts

The market did lower a good's price for each unit sold, but three things undid it:

1. the produce buyer paid the whole lot at the first unit's price, so a cartload never met its own glut;
2. half the glut was gone overnight, so two or three units a day began each morning near the full price;
3. the step was small (3% a unit).

Now (`data/ai/land.json` `market`; `ValleyLand.keep_of`, `lot_price`, `lot_sum`, `glut_after_day`):

- each unit of a lot lowers the price of the next (`ValleySurfaces.lot_payout`, with `lot_rule` set by ValleyLand), and the
  buyer's button says the sum for the lot;
- 5% a unit, down to half at most;
- four fifths of a glut are left the next day (it falls by 1.5 points at least): a full glut is back to nine tenths of
  the price after a week left alone;
- luxury, the traders' thin market (lane W), and every dearth keep their old numbers;
- goods bought out of a glut clear it by the step that made it.

The purse stays at 2000 with 160 a day, as decided.

| Copper a day over a week | Before | Now |
| --- | --- | --- |
| fishing | 88-97 | 78 |
| hunting | 97 | 79 |
| quarry | 96 | 79 |
| all the land's work, 7 to 18 o'clock, no walking | 317 | 240 |

(`test_n_week_e2e`, `N_WEEK=...`; `all` is measured, not gated.)

## 3. A week of mixed work, by keys (`test_n_mixed_week_e2e`)

See STATUS_N for the last run.

## 4. The outlying markets (`test_n_away_markets`)

- Their purses and shelves never came back. Each day that passes, the purse moves by 8% of its first sum and each good by a
  quarter of its first count, from below or above (`settlement_rules.json` `services.funds_back_bp`, `stock_back_bp`;
  `ValleySurfaces.refill_market`). That is Belorgard's own share, 160 of 2000.
- **Found on the way:** the journey's save wrote the outlying markets and inns and its loader never read them
  (`ValleySession._EconSaveAdapter.load_shared_dict`), so each Continue filled every purse and shelf. One reader now,
  `ValleySurfaces.load_places`. A save without the new `day` field opens; its first look only takes the day.

## For the PC to photograph

The produce buyer's card at Belorgard's market cross (`market_cross` + (2.5, 2.5)), by day, with six of one good: the sum
on the button, "(glutted)" in the facts and the hint under it.
