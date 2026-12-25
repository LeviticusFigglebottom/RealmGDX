# Lane N: broken nights (ledger A14)

Branch `claude/cloud-n-waking` (off `claude/cloud-n-living`). Linux headless; NOT GPU-verified.

Before: nothing ever broke a night's sleep.

## What a player meets

He sleeps in a blanket on his own plot (`ValleyHomestead`, "camp"), or waits a night out under the sky with N
("until first light"). About one such night in ten, when somebody is in hearing, he is woken: a card says who stands there,
how far off, how many, and gives him

- **Lie still and hide**, with its chance on the button. Better with distance, fog or rain, the roguery skill and when he
  was awake; worse at first and last light, with a hound that growls or a horse that stamps. It may fail: then he is
  found, and must speak, fight or say nothing. Leaving the card (Esc) is hiding.
- **Speak to them**. Travellers sit down at the embers and tell what the road tells (rumours, war, famine). Some have
  not eaten: **Share your food** (3 coppers, remembered). The outlaws answer as toll-takers do (his name may carry him; it
  may cost the toll and a cuff), or he can **Give them what they ask**. A patrol that is looking for him is past talking to.
- **Go for your blade**. The band or the patrol stand on the field as fighters. Travellers drop their purse and run: it
  is robbery, and the law hears of it. Nobody draws on a host.

Then the night is his again: **sleep on until first light**, or **stay up**. Sleep mends by the hours slept: a man woken for
an hour of thirteen wakes a thirteenth short of whole. A night waited out mends nothing, as before.

**Who comes is always really there**: the road's own model at that very minute (`RoadLife.parties_near` now answers for a
later minute; the Chronicle's caravans and hosts are among its parties), or the band of the outlaw chief who holds the
lookout, if he has two men or more, the player is not one of them, and the camp is within 220 m of it. After the hours have
passed the world is read again; if they are gone, the night goes on. Nobody near: nothing happens.

**Never** the journey's first night; never two in a row; never in the town's streets (45 m from the cross); not in a fight or
with a battle open (`ValleyRest.fight_refusal`).

**Never in an inn or in his own bed.** Judged, not forgotten: a room costs money and a house costs weeks, and what both sell is
a night nobody breaks. A knock on that door would take the reason to pay away and put a card between him and his morning for
no choice worth making. The blanket is free, and this is its price.

**Consequences.** The band: a won fight costs the chief his men and earns a grudge, paying feeds them (`ValleyVillains`, by the
encounter's own hook). The patrol: off the road, each one killed is a killing of the watch. Travellers robbed flee, thin that
road and know his face; a Chronicle caravan is a raid in the Chronicle (`perform_deed raid_caravan`). A hidden band goes on.
A fallen player gets the defeat's own story, and the night is over.

## A fault found on the way, repaired

Setting the sky's hour left its *day* where it was. After every sleep, wait or defeat the roads had the same people in the same
places again (`RoadParties` is a function of that day), and a market day never came to a man who slept
(`ValleyClock.is_market_day`). `ValleyOrientation.pass_minutes` (and `begin_minutes`/`end_minutes`) now move the day over each
midnight; the day is saved (`valley_waking` shared `road_day`) and set again on a load, where it used to begin at 0. **Other
lanes notice**: road people change from day to day, and the market day comes round every seventh.

## Bounds (`data/ai/night_waking.json`)

`chance` 0.11 of the nights with somebody in hearing (with the gap: 0.099), `min_gap_nights` 2, `quiet_first_nights` 1, only
passages of 3 hours or more, 45 minutes of sleep before and of night after, 20:30 to 05:30, in hearing 45 m (70 m with a hound
by him: he is woken while they are farther off, which helps hiding), the band 220 m. One waking a night. Drawn by world seed,
slot and night; nothing is drawn per try. Measured on seed 11 with no band about: somebody is in hearing of the plot on
about 11 of 30 nights (the watch, mostly), beside the arterial roads on 17 or 18 of 30.

## Proof

- `test_n_waking_unit`: the rate on ten worlds of 400 nights (mean 0.099), 500 first nights, 4000 nights without two in a
  row, 2000 without a stranger, the road's own model, the hours, the hiding chance, the mending, the save (13 broken
  records refused), the words. Plants `first`, `row`, `stranger`, `mend`.
- `test_n_waking_e2e` from New Journey by keys and cards: whole first night, a paid night at the Flagon, hidden, found, Esc, talk, food,
  toll, a fight with the band won, travellers robbed, on until 07:00, up; F5 and F9 with the card open (band and
  road) and in the fight; the sky, the Chronicle and the road's day compared at every step. The chance is 1 there; the
  rate is the unit test's. Plants by `N_WAKING_PLANT`: first, row, stranger, sky, mend, day, stands.
- By code in the e2e: the day's wounds, health during the fight.

Results (2026-12-23, 0 SCRIPT ERROR in all): `test_n_waking_unit` 23/23, `test_n_waking_e2e` 48/48 (about 6 min; 31 nights).
Plants red in the e2e: first WK01; stranger WK10 (who stands there is not on the road); sky WK02, WK03 and more; mend WK02,
WK05; row WK06; day WK03, WK14; stands WK14. Neighbours: `test_n_time_e2e` 13/13, `test_n_battle_rest_e2e` 8/8,
`test_n_home_e2e` 60/60, `test_n_needs_e2e` 16/16, `test_n_weave_e2e` 51/51, `test_road_life_journey` 23/23,
`test_wayside_journey` 25/25, `test_toll_takers_strike` 5/5. `test_n_cards_e2e` 42/43: CD03 wants the rod's old words
("Cast a line"), changed by the angling part (c668fdf8d); not this part's.

## Shared files touched (function-scoped)

- `game/scenes/valley/valley_orientation.gd`: `_sky_day_at`, `pass_minutes`, `begin_minutes`, `end_minutes`, `_set_sky`.
- `game/world/roadlife/road_life.gd`: `parties_near`/`ctx_for` take a minute; `answer`, `off_the_road`, `read_now`, `held_sid`.
- `game/world/wild/wild_encounters.gd`: `stand_at`, `pass_by`.
- `game/scenes/valley/valley_session.gd`, `valley_economy_binding.gd`: one hook line each place.
- `game/tests/life/life_journey.gd` `through_night` (tests that camp or wait for dawn answer whoever wakes them): used in the
  home, week, month, weave and cards tests and `story_play_lib.wait_key`.

## To photograph (PC)

1. New Journey, seed 11, buy the plot at the table south of the town (about (9, 50)), sleep the first night, then again
   on later nights from 20:00. To see one soon set `chance` to 1.0 in `data/ai/night_waking.json`. The card over the dark
   camp; the four men 14 m off toward the lookout (south-west); the same after "Go for your blade".
2. By the west road, about 150 m out, N, "until first light": a family or a carter's lantern by the road and the card.

Look for: whether the people named on the card can be seen from the camp in the dark (they stand where the road has them, up to
45 m off, not at the fire); whether the card hides them.

## Not done

- The party does not walk up to the camp: road parties stay on the road's verge while the card speaks for them.
- No sound of its own (a growl, a twig) and no drawn waking; the words carry it.
- A wanted man found by the patrol who says nothing is let be; no arrest is made from the card.
- The hosts of the Chronicle wake him only where the road's model shows them (near the town, on a road that bears their way).
- Other players' slots: the rules are per slot; only the local slot sleeps on this machine.
