# Lane N: a stranger lives a week by one trade; what lies in the water

Order: INBOX_N 2026-12-22 11:45 ET. Branch `claude/cloud-n-review`. Linux headless; NOT GPU-verified.

## 1. A week by one trade (`test_n_week_e2e`)

New Journey, Needs: full, the start purse of 150. Seven days by one trade: up at first light, the trade's own buttons,
the sale at the produce buyer, a meal, the well, a room at the Flagon. The body is placed at each place by code; the
walking between places is therefore not in the hours.

Found: nobody starves and nothing dead-ends, but the land printed money. In the default journey the board holds meat and
stone at 3.4-4 times their base price, so single trades paid, in copper a day over the week:

| Trade | Before | Cause | Now |
| --- | --- | --- | --- |
| forge (six hours a day) | 27 | - | unchanged |
| fishing (2-5 hours) | 145 | pool of 8, three back a day | pool of 5, two back a day |
| hunting | 229 | 2-4 measures a deer, six deer to start with | 1-2 a deer, three deer |
| quarry (2-3 hours) | 240 | 12 loose blocks, four back a day | three, two back a day; a shift is an hour |
| hens and goats (45 minutes) | 187 | every egg and pail counted as a full market measure | four fill one measure |
| a strip of moonleaf | 1165 for one harvest | five bunches were five measures of luxury | five bunches are one measure |

Measured after (`test_n_week_e2e` 28/28, copper a day over the week, alike on `cloud-z-step34` and `cloud-z-next`): forge 26.6, fishing 97.3, hunting 97.4,
quarry 96.3, strip with hens and goats 73.0. All the land's work together, 7 to 18 o'clock (`N_WEEK=all`, before walking): 317 a day while the town's first
2000 copper lasts. All in `data/ai/land.json`; code:
`valley_land.gd` `_one_day`, `card_spec`, `_choose` ("collect", "harvest"). A lone hen can still fill a basket (the
pen keeps at least one measure's worth). A save made before holds its old, fuller stocks until the next day.

**The market's purse never came back.** `ValleySurfaces.market.merchant_coin` (2000 at the start) pays for every sale in
Belorgard, the buyer's and the stalls', and nothing refilled it: after 2000 copper of sales, about three weeks of one
trade, the town could buy nothing more for good. Now it moves each day at most 160 toward its mean of 2000 (data
`market.purse_mean_cp`, `purse_step_cp`; `ValleyLand.purse_after_day`). That also bounds what all trades together can
draw from Belorgard once the first 2000 is spent. The buyer pays for as many as her purse stretches to, where she used to
refuse the whole lot. Outlying settlements' own purses (`open_market`) still never refill.

Gates: WK01 pays, WK02 at most 110 a day (four of the forge's wages), WK03 does not dry up, WK04 no need at its worst, WK05 more than one thing to
say, WK06 no script errors, WK07 an empty purse is said, costs nothing and fills again. Planted (`N_WEEK_PLANT=nostock`, nothing grows back): WK01, WK03 and WK05 go red. Red before: WK02 for four trades of five.

Open: all trades worked together add up until the town's first 2000 copper is spent, then share its 160 a day.

## 2. What lies in the water can be used (`test_n_wading_e2e`)

STATUS_Y: standing in water, "Drink from the river" (its place is the wader's own feet) beat every other prompt. Now the
drink is a last resort in the valley's pick (`bias_deg` = -PRIORITY_DEG, as a shut stall), and `ValleyKeyGate`
(cloud Z's file, one condition) no longer yields a system's own key to a last resort. A sword dropped in the pond says
"Take up" and a boat beside a swimmer says "Board". Planted: the old rule takes both prompts.
Only journeys with Needs: full had the drink at all.

## 3. QA audit 2, what was left

- Barrel at (-18.4,-14.1): a deterministic gate now steps a resident nearer in the very frame of the press. The old rule
  (`planted_gate_at_press`) eats the press; the present one opens the barrel (`test_n_audit2_e2e` BARREL_E).
- Kitchen: W's own repair (`cloud-w-fix-forge` b1ee0f82) passes the hours, so lane N's second clock step was taken out.
  Lane N keeps the time on the button, read from the same `StationCraft.WORK_MINUTES` (KITCHEN).

## 4. Found while gating, and cured

- **A fight in self-defence was a crime.** Two toll-takers set upon a traveller, he won, and "Captain Torwald Reed of the
  watch is asking after you": the arrest card then opened over the fight at the outlaws' camp. `PeopleSim._is_crime_event`
  excused only blows against Persons marked as outlaws, and the road's outlaws are no Persons. It now reads the deed's own
  self-defence flag; `ValleyLaw.charge_known` uses the same rule; `ValleyDeedsPresenter` keeps the arrest card back while
  the player is in combat. Gate: `test_n_fights_e2e` LAWFUL (planted: the same deeds without the flag are crimes).
- The travellers' toast said "beast_on_kill" (an id); it has words now (`road_life.json` `danger_words`).
- The careful fighter of `test_n_fights_e2e` let his guard down as the wind-up ended, so every guarded blow landed in
  full. He holds it until the blow has gone by. The fighters' numbers are unchanged.
- `test_n_family_e2e` was red on the base as well (its nights never answered the inn's card, its set was not waited for);
  `test_n_weave_e2e` had been red since the forge went to one shift a day. Both green.

Red on the base too, lane X's: `test_life_law` LW10, LW16, LW17 (base `42ccc890`: 17/22; this branch: 19/22).
`test_ws7_economy` CARAV (one of 57): Z has the cure on `cloud-z-gatefix`.

## For the PC to photograph

1. Belorgard's millpond, 10:00, Needs: full: drop the sword while swimming off the jetty; the prompt over the water.
2. The goat pen (120, 22) with one hen after a night: "Collect" shut with its reason, the basket line when four are laid.
