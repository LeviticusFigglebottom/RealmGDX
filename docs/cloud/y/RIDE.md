# How the places lie along the road (cloud Y, 30 December, point 4 of the order)

**What was measured.** `game/tests/wild/tools/place_ride.gd` (branch `claude/cloud-y-places-r29`) lays a real country from its plan and rides from Belorgard to each other town along the roads. A place counts when it lies within 140 m of the road. From the plan only: whether trees or a hill hide it was not asked. The scenic places, the dungeons' mouths and the design's own set pieces are **not** counted, so the road is less empty than the numbers say. Country number 2, the one new journeys get on this base; seeds 1 and 5.

| seed | rule | places | passed on 3 rides | one place to | longest gap | two of a family in a row |
|---|---|---|---|---|---|---|
| 1 | as it is | 19 | 5 on 3.3 km | 662 m | 850 m | 0 of 2 |
| 1 | `unlike` 1200 | 20 | 5 | 662 m | 850 m | 0 of 2 |
| 1 | `unlike` 1200, gaps 250, 400, 600 m | 22 | 7 | 473 m | 466 m | 0 of 4 |
| 5 | as it is | 19 | 3 on 2.9 km | 981 m | 1109 m | 0 of 1 |
| 5 | `unlike` 1200 | 19 | 3 | 981 m | 1109 m | 0 of 1 |

**What it says.**
- **Too seldom, not too alike.** Two of a kind in a row does not happen here: the planner keeps a kind 4 km from its like. Two of a family did not happen on these rides either, but there are only three pairs to look at, so this proves little.
- **A quarter of the way there is nothing to turn off for.** Three places on 2.9 km is thin. Shorter gaps give about a third more on seed 1, at the price of three more places in the country.

**What I propose to WORLDGEN, for the next country number** (it moves places, so no country that exists may have it):
1. `road_gaps_m`: `[[250, 1], [400, 1], [600, 1]]` in place of 300 to 1300 m.
2. `unlike`: 1200. The rule is built (`WildCountry._kin_near`), off unless the country's rules name it. It asks the families in `data/surfacing/place_kin.json`: 15 of them, by what a place is to a rider and not by what it is made of.

**The approach** shows a place already: a trodden way from the road, crows or smoke over 14 kinds, and its height. New with the moments: a place that ended with a light (a shrine he lit, a beacon) is seen by night from 700 to 900 m.
