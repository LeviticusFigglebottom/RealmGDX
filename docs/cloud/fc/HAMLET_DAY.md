# The day of a hamlet and a village (FC, 25 December 2026)

Order: lead, 25 December. Branch `claude/cloud-fc-hamlets10`. The rules are N's `village_day.gd`, widened; new is `game/world/settlement/neighbour_walk.gd`. Numbers: `data/world/village_day.json`. Words of those on the road: `data/themes/fantasy/towns/walkers.json`. Everything goes by the record of the place; no name and no fixed spot, but for where a visitor stands in Belorgard's market.
Looked at: old_empire, seeds 1 to 3, near country: seven places (three hamlets, four villages; the two towns of seed 3 have N's city day). Headless. **Nobody has seen it on a card.**

## What was empty, the worst first
| | Before | Now |
|---|---|---|
| **Plain rain** | every field empty, nobody out but who has a trade | half of the land's hands go on; storm sends all in |
| **12 to 14 o'clock** | every field empty | one in three, and always one, eats by the field, sitting |
| **Day of rest** | worked like any other | no field, no trade but holy houses and the watch; seven of ten together before noon, before the holy house or on the green; the green in the afternoon |
| **The beasts** | nobody was ever with them | whoever lives nearest, 6 or 7 in the morning and 17 or 18 in the evening, in any weather; a child with the small ones 9 to 11 |
| **The road to the next place** | nobody of the villages walked it | one to three of each place a day, for a reason that is true (below) |
| **Market day in a village** | the calendar had it, the people did not | six of ten without a trade at the stalls for two hours before noon |

**A house without its people: none. A person without a place: none.** (The one empty dwelling of a place is the one for sale.)

## A village by the hour (Fenunmere, 27 people, grain, summer; out of doors)
| Hour | Plain day | Plain rain | Day of rest |
|---|---|---|---|
| 6 | 3 with the beasts, 4 at the well and on the green, 7 on their way | 3 with the beasts, 6 on their way | 3 with the beasts, 4 at the well |
| 8 to 11 | 5 in the fields, 2 at their trade, old people on the green, 2 children with the hens | 4 in the fields, 2 at their trade | some at the well, then 16 together |
| 12 | 3 eat by the field, the rest at home | 3 by the field | at home |
| 14 to 16 | 5 in the fields, the children on the green | 4 in the fields | some 9 on the green |
| 17 | 3 with the beasts, 4 still in the fields | 3 with the beasts | 3 with the beasts |
| 18 on | N's evening: the inn, the fire | the inn | the inn |

## Who walks to the next place, and why
He goes on foot by the roads, one body from his own door to where he stands there. He is missed at home, can be met on the way and spoken to, and stands there while he is there. A day is 30 minutes, so 500 m is five hours of it: up to some 600 m he is there and back in a day, up to 1,500 m he sleeps in the inn there and comes home the next day. Nobody sets out on a feast, a day of rest, in mourning, in war, siege or plague.

| Reason | True because |
|---|---|
| smith, holy house, healer, granary, pedlar, sawmill | the next place has such a house with somebody at work in it, and his own has none |
| goods | the next place brings forth what his own does not |
| Belorgard's market | it has one |
| news | nothing of all that: only where two places are quite alike |

*"I'm on my way to Belorgard. Belorgard has a market, and Belabrook has timber. I'm the one who said it out loud, so I'm the one who walks."*

## A fault found on the way, in every town of the country
**Whoever came into view while he walked was set down in the wrong place,** as far back on his way as he had already come: 113 times in three places at three hours, up to 22 m; my walkers by 300 m. The way to where he was counted twice (`SettlementCrowd._follow`). Cured; row HH8, planted "twice".

**Two more.** A day laid out twice before somebody was looked at could ask for a place he no longer had (a script error; HH10). And with a full green all 28 bodies the crowd draws are taken: whom a matter has called now keeps a place among them, as the stall-keepers do, or the man the goal line leads to stands undrawn at 50 m (HH11).

## What people do at a square: for WORLDGEN's `market_place.gd` and for the quarters
What stands there is used by these, at these hours. A piece nobody here uses has no reason to stand there.

| Piece | Who | When | Room it needs |
|---|---|---|---|
| well | one of each household; two or three at a time | 6 to 9, and 18 | free all round, 1.5 to 5 m; the way to it open |
| stall | its keeper behind it 8 to 17; buyers before it on market day, 9 to 13 | | 2 m behind, 3 m before |
| bench | the old, 10 to 12 (six of ten) | also the green on a day of rest | looks at the well or the stalls, never at a wall. They sit on it, two to a bench. Its seat is 0.62 m high where SCALE.md says 0.44: they are lifted to it, and their feet hang |
| open green | children 14 to 17; a feast 13 to 22 with nine of ten of the place; a day of rest | | one clear piece of about 12 x 12 m for 60 people |
| before the holy house | a half ring of 9 a row: mourning, the day of rest, 10 to 12 | | 8 m deep before its door |
| open fire | those without a trade, 18 to 22 | | a ring of 2 to 4 m |
| pen, trough | whoever sees to the beasts, 6 to 8 and 17 to 19 | | one side of the pen free, 1 m |
| cart, woodpile, barrels, lamp | **nobody** | | at a house of work or against a wall, not on the square |

**For the quarters (TOWNS_PLAN):** the day already hangs on households, trades and the common thing, so it can go by quarter as soon as the record says which. I need of each quarter `{id, purpose, common: piece or building id, buildings: [ids]}`. Then each fetches water at his own quarter's well, sees to its beasts, works in its yard and sits of an evening at its common thing, and only the market draws from all.

## Tests
- `test_hamlet_hours` (twelve rows; a seed takes about a minute): places, houses, fields, rest, beasts, work in every hour, the ways between on three days, coming into view. Planted: "still" makes four of them red, "twice", "standing" and "crowded" one each; HH10 was red before its cure.
- `test_hamlet_day_e2e`: from New Journey; the walker met on the road and spoken to with E, F5 and F9 on the road, found where he went, the beasts and the meal, no way through Belorgard's stalls.

## Seen
`game/world/settlement/tools/day_look.gd` draws the bench with two on it, one at his meal and one who feeds the beasts (llvmpipe / NOT GPU-verified). The first picture had them inside the bench and in the ground; both cured. The live village has not been looked at.

## Costs (headless, 4 cores)
Who walks where: 3 to 5 ms a place, once a world, on a worker. Whether a player is near one of them: 0.04 ms near, 0.09 ms wide, three times a second. A place's day laid out: 5 to 26 ms, on a worker. **A village wakes while a player is within 200 m of one of its walkers**, so on the road two places can be awake where one was: PERF, please judge that on the PC.

## Not done
- In Belorgard nobody speaks of the visitor, and he has no talk with its people.
- Nobody rides or drives a cart to the next place; the Chronicle's caravans do.
