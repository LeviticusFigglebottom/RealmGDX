# A day in each season on the country's roads (25 December)

The lead's order for batch 10: the weather and the seasons as he meets them OUT in the country. Three seeds, New Journey, one day in each season, ridden by keys
from Belorgard's edge to the second village by road (0.9 to 1.2 km), F5 and F9 on the way. Driver: `game/tests/we/we_country_days.gd` (`-- seed=1`). Headless, NOT GPU-verified.
Two sessions rode the order side by side: `seasons.md` has seeds 5 and 15 and seed 1 again, with a minute in the village in the weather and after it.
Weather: each season's first forenoon that brings it by itself. In seed 2 none came in 24 days of summer and of autumn: set by hand there.

## What he meets
| | rain (spring) | storm (summer) | fog (autumn) | snow (winter) |
|---|---|---|---|---|
| seed 1, Belabrook | 510 m of it, then dry, then fog; river in flood | 590 m, then rain | 590 m, then a storm | blizzard 590 m, then dry |
| seed 2, Yrorwick | 700 m; snow still lying at home; river up | the whole way | the whole way; river in flood | 730 m on deep snow |
| seed 3, Toromund | 750 m | 800 m | 370 m, then dry, then rain | the whole way; snow grows from 0.12 to 0.66 |
| travellers on the road | families, pilgrims, farmers, pedlars, monks wait at the verge; carter, shepherd, hunter, rider, patrol go on | all but watch, courier and the Chronicle's caravans wait | go on | as in rain |
| wayfarers and drovers of the second kind (roadside roster) | go on, slower | **walked on through it: mended, they stand** | go on | go on |
| beasts in the wild | graze | **grazed in it: mended, they go under the trees** | graze | graze |
| beasts of the lands (red deer, boar, goats) | graze | **by the code some vanish the moment it turns (not measured before the cure): they lie down and stay now** | graze | graze |
| the village | nobody at the well, washing in, beasts under their roofs | the same, shutters to, next to nobody out (0 of 26, 5 of 88) | as always | as in rain |
| fires | **a camp by the road and a place's open fire burnt on: mended** | the same | burn | burn (snow does not put them out) |
| the river | rises, brown, up to flood; told | rises slowly | as the days before left it | falls |
| he | soaked, never harmed | soaked, lightning warned and missed | sees 0.42 as far | dry, cold 17 to 21 of 100 |

**After F9:** the same weather, land, river and people. The ground may be one hour further on (snow 0.12 -> 0.24): in play the Chronicle and the weather's ground go
on once an hour of the clock, a save brings them up to the minute. No fault a player sees, but it is why the numbers differ.

## Mended
| # | What he met | Cause | Cure |
|---|---|---|---|
| 1 | In the fields of home no roof was ever told in the rain (47 looks at a hermit's cottage 21 m off), and no small fire allowed | the whole home valley, 512 m square, counted as town | home's town is 85 m round its square (`ValleyShelter.HOME_TOWN_M`) |
| 2 | Deer, rabbits, boar and birds graze through a storm | nothing told them | `WildlifeHerds.sheltering`: under the nearest tree within 45 m, on foot, songbirds fly; none is moved where he sees it; back after |
| 3 | Drovers with their herds, pedlars, pilgrims walk on in a storm | only their pace knew the ground | `RoadsideTravellerView.waits`: at the verge, beasts beside them; a patrol goes on; after it they go on from there |
| 4 | Beasts of the lands vanish, or are there, when the weather turns | the share that shows was asked anew each look | asked when a group comes within reach; who is there stays and lies down |
| 5 | A camp's fire and a place's open fire burn in the rain; the camp's card says "a fire is lit", "boots off" | nothing asked | one rule with his own fire (`WeShelter.fire_burns`): out in rain, storm and blizzard, its light with it, lit again after; a lighthouse stays lit; what has a roof over it burns on, by rays; words for wet, snow and storm |
| 6 | One front foretold two and three times | its hour was reckoned to the hour, and wavered | by the turn of the weather that brings it |
| 7 | "White fog lies over ... ahead" four times on one kilometre, where four lands meet | told for each land | once a turn for each kind of weather |

## Not mended, and whose it is
- **Seed 3 has no roof on that road:** the only one is a tor, 146 m off. Seeds 1 and 2 have four to six. A lean-to where a kilometre has none would be worldgen's or Y's (it moves the plan; kept journeys).
- **Lying snow is not drawn by the weather yet.** Ground, roads, roofs and trees draw from one source (`lk_snow_much`), so they agree with each other, but on this base they show the land's own snow and not the weather's.
  The numbers are handed over (`lk_pal(slot, 155)`: "handed to the look" in the driver is the same number the feet have). `claude/look-weather` 35fa2a317 draws them; it is not in batch 9.
  Tried here: it merges with two small conflicts (`valley_open_sky.gd`, the test list).
- **No ford:** no country road crosses water but on a bridge (`road_ahead.md`).
- The Chronicle's own caravans go on through a storm: their hours are its own.
- Without a picture no trees are grown, so in the rides the beasts found none; `test_we_country_sky` plants trees by every second herd (HARNESS).

## Ten rides through a year (the order of 25 December, 04:06 UTC)
Seed 1, each on the first morning of foul weather in its part of the year, one road each (280 to 690 m), `game/tests/we/we_ten_rides.gd`. Rain 8, storm 1, snow 1. A roof was told on 4, he went in on all 4, off the horse
and on foot, sat it out by "wait until it has gone by" (130 to 550 minutes) and it had gone by each time; somebody was there before him on 2. Five words of the road ahead or the river on 3 rides. Never harmed.
On 4 rides no roof stood within 160 m; on 2 there were only peat cuttings, which have none one can walk under.

## Winter roads (perf's note, 25 December)
(Counted anew in `seasons.md` over 300 days; the rows kept are RL20, RL20b, RL20c of `test_road_life_model`.)
Two kinds of travellers, farmers and shepherds, carried a multiplier "winter"; the fact is called `season_winter`, so it never worked. Named rightly. Three seeds, 30 days each, noon:
1,030 / 976 / 1,033 parties in summer, 790 / 729 / 785 in winter: a quarter fewer, never empty. Farmers and shepherds together 229 in summer, 111 in winter (197 before).
No other multiplier of the roads or of the encounters is misnamed.

## Tests
`game/tests/we/test_we_country_sky.gd` (New Journey, storm, F5 and F9, fires, the fields of home). Planted: `WE_COUNTRY_PLANT=deaf`.

## What the PC must look at (nothing was drawn here)
Seed 1, old_empire, on the road from home to Belabrook; `weather storm` as the season has it.
| Where | Hour | What |
|---|---|---|
| seed 1, by the road at (-240, 355) and north of it | 10:00, storm coming | deer walking in under trees and standing there; songbirds flying to theirs; is a herd in one another? |
| any country road with a drover (seed 3, home to Toromund) | 10:00, storm | he and his beasts 2.6 m off the way at the verge, standing; do they stand in a bank or a hedge? |
| a camp by the road (seed 1, the quarry road, 170 m along) | 23:00, rain, then dry | fire and smoke out, lit again |
| bandit camp, nomad camp, salt pans; the lighthouse | 22:00, rain | open fire out with its light, the lighthouse's burns on |
| Belabrook's square | 11:00, storm | shutters, washing, roofs in the pens (`hamlet_sky.md`) |
| seed 2, home to Yrorwick | 10:00, first winter weeks, snow | the hermit's cottage and the woodcutters' camp: snow on roof, road and trees alike, once `look-weather` is in |
