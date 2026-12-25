# What the Chronicle does near him in his first ten days (cloud U, 25 December)

The lead's question: day by day, what can he ride to and see? Read with `game/tests/country/first_ten_days.gd -- seed=N` (New Journey, the near
country every new journey has, the clock run two hours at a time; it reads, it judges nothing). Base: batch 9 7952693af.

## The table
"Cart held" is a caravan of the Chronicle stopped by mud or beasts near that town. A caravan is named on the day it is first on this country's
roads; it may be there for days after. All feasts are the one harvest feast. **No war, no host and no place of war in any of the fifty days.**

| Day | Seed 1 | Seed 2 | Seed 3 | Seed 4 | Seed 5 |
| --- | --- | --- | --- | --- | --- |
| 1 | caravan to Belabrook | caravan from Yrorwick outward | **nothing** | four caravans, two carts held | four caravans |
| 2 | feast in all four towns | feast | feast, a caravan | feast, a caravan | feast, a caravan |
| 3 | **nothing** | **nothing** | **nothing** | cart held | **nothing** |
| 4 | caravan from Evebrook | **nothing** | **nothing** | cart held | **nothing** |
| 5 | caravan from Evebrook | **nothing** | cart held | **nothing** | cart held |
| 6 | **nothing** | caravan to Keluthas | **nothing** | **nothing** | **nothing** |
| 7 | two carts held | **nothing** | **nothing** | cart held | **nothing** |
| 8 | **nothing** | raiders threaten Yrorwick; caravan, cart held | **nothing** | **nothing** | **nothing** |
| 9 | **nothing** | **nothing** | **nothing** | two carts held | **nothing** |
| 10 | **nothing** | cart held | caravan to Draomere | **nothing** | **nothing** |
| Empty | 5 | 5 | 7 | 4 | 7 |

**28 of 50 days have nothing at all**, and of the other 22 only one day (seed 2, day 8) has more than a cart or the feast. The reason is size: the
country holds four of the world's forty towns. The whole world has 53 to 81 events in the same ten days.
This is the Chronicle alone. Market days, the villages' own hours, encounters, the villains and MQ's hamlet matters are other systems and not counted.

## What fills the empty days: the wider world comes by road
Something is always the matter in the other thirty-six towns, and those it concerns travel. `WorldErrands` (`game/world/roadlife/world_errands.gd`,
words and rules `data/surfacing/road_errands.json`): each day at six one party sets out from the edge of the country that lies toward its own town, over two
of this country's towns, for a matter the Chronicle opened there in the last ten days (in the last 45 where there are fewer than three).

| The Chronicle's matter | Who comes |
| --- | --- |
| somebody is missing | two or three who ask at every door |
| a shortage | buyers with flat sacks and mules |
| raiders | families with what one grabs in the dark |
| a feud | two who look for an honest stranger to make peace |
| a debt | collectors, for the kin |
| a cart that never came in | track readers |

- They walk at a walker's pace and camp by night, so each is on the roads for one to three days. Usual talk applies (news, the way, food for 3 coppers); their first words
  and their news are their own. If the matter is closed by now they say so.
- He learns of them: the first townsman he passes by day tells him once who is on which road.
- Nothing is saved: who walks where follows from the Chronicle, the seed and the day. That they told him is remembered.
- `test_world_errands` (ten seeds, made-up roads, the real Chronicle): somebody on the roads on 100 of 100 days, never more than three parties at once.
  `test_errand_met`: met by keys in the real country.

## Not done
- He can feed them and hear them. He cannot yet end their matter: sell the buyers his grain, or go with the peace-seekers. That wants an outcome in the Chronicle for a town
  that is not on his map.
- A choice hangs on the day alone, so on a day the list of matters changes the same town can send people twice running (1 of 100).
