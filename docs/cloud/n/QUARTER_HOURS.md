# Who is where by the hour, in each kind of quarter (N, 25 December 2026)

Order: lead, 25 December ("few people, each with a reason, none standing about"; "plan the day for the whole parish"). Branch `claude/cloud-n-hours`, **work in progress**, on batch 10 10290b4296 + FC's day and quarters + creatures' beasts by quarter + DG's things. No batch may take it: worldgen's quarters are not ready.
The table is data, `data/world/quarter_day.json`; the function is `game/world/settlement/quarter_day.gd` (`QuarterDay`, pure). It lies over `VillageDay`: well, fields, beasts, noon at home, inn, feast and sorrow are as in every small place ([VILLAGE_LIFE.md](VILLAGE_LIFE.md), [FC's page](../fc/HAMLET_DAY.md)); here is only what a quarter lives by.

## The eight kinds
*Weather:* **in** goes in for plain rain or snow, **wet** goes on in it, **any** goes on in a storm too. *Rest:* done on a day of rest as well.

| Quarter | Who | Hours | Where | Weather, rest | Later, at DG's thing |
|---|---|---|---|---|---|
| **farmyard** | the hands | by the season, 6 or 7 to 17 or 18 (N's fields) | the field over the road, each on his strip | half go on when wet | |
| | the shepherd | 6 to 18 | with the flock: at the grass, from 17 by the water, home with it | wet, rest, feast | |
| | two with flails | winter, 8 to 12, 13 to 15 | within the barn | any | |
| | one with a fork | spring 7 to 9, winter 8 to 10 | at the cows | wet | `midden` fork |
| | an old one | 14 to 16 | by the common thing, mending | in | |
| **mill yard** | the miller | 6 to 12, 13 to 18 | within the mill | any | |
| | two with sacks, or none | 8 to 12, 13 to 16 | the granary's door | in | `sack_hoist` load, wait |
| | an old one | 9 to 11 | the mill's door, with the tally | in | |
| **landing** | the ferryman | 6 to 19 | the jetty's head, on the boards | any, rest, feast | `ferry_stage` ferry |
| | three, and the fisher | 5 to 8 | the bank at the jetty's foot: boats drawn up, the catch | wet | `smokehouse` hang, rail |
| | three | 9 to 12, 13 to 16 | nets, at the common thing | in | |
| **saw yard** | two at the saw, or none | 7 to 12, 13 to 17 | the logs | wet | `saw_pit` above, below |
| | one with the oxen | 8 to 11, 14 to 16 | their pen by the mill | wet | |
| | two | 8 to 12, 13 to 16 | boards, at the mill's door | in | `board_shed` stack |
| | the sawyer | 7 to 12, 13 to 17 | within the sawmill | any | |
| **pit head** | the shift, four with the trade and three hands | 6 to 12, 13 to 17 | below: in at the mine head and out again | any | |
| | one | 6 to 9, 15 to 18 | the ponies | wet, rest | |
| | two | 8 to 12, 13 to 16 | breaking stone at the common thing | in | |
| **forges** | the smith | 7 to 12, 13 to 18 | before the smithy | any | `shoeing_frame` anvil |
| | one at the fire | 7 to 12, 13 to 17 | the forge's shed | any | |
| | one | 9 to 11, 15 to 16 | holds the horse | in | `shoeing_frame` hold |
| | one | 8 to 12, 13 to 16 | charcoal to the door | wet | |
| **fold** | the shepherd | 6 to 18 | as on the farm | wet, rest, feast | |
| | two with shears, or none | spring 9 to 12, summer 8 to 12, 13 to 16 | the fold | in | `shearing_floor` shear |
| | the weavers | 7 to 12, 13 to 17 | within, at the loom | any | |
| | one | 10 to 11, 15 to 17 | hangs out the cloth | in | `dye_vats` hang |
| **posting yard** | the bar's keeper, two shifts | 6 to 14, 14 to 22 | beside the way in | any, rest, feast | `road_bar` bar, sit |
| | the ostler | 6 to 9, 16 to 19 | the horses | wet, rest | |
| | two | 8 to 11, 14 to 16 | loading, at the warehouse's door | wet | |

**The day's end, everywhere:** in the hour in which the fields are left (17, 18, 18, 15 by season) nine of ten of all who are free stand together about the common thing, and then go home or to the inn. Not in rain or snow.
**Somebody is always at home** in a farm and at a fold, day and night, feast or market: one keeps the hearth.
**Who is taken first:** whom the land can spare the soonest. The first on the land, who fetches the water, who sees to the beasts, the lantern, the stalls and the notables are never taken. A row whose place the quarter has not (no jetty, no mill) falls to its next place or away.

## The parish: a hamlet with `of`
Its people belong to the village. They set out as much sooner as the way asks (some 108 m in an hour of the clock), and nobody goes farther than 420 m.

| When | Who | What |
|---|---|---|
| evening, 19 to 21, some to 23 | one in five of the grown; miller, smith, sawyer, miner, fisher three nights of four | the village's inn, if the hamlet has none of its own |
| market day, before noon | half of those without a trade | two hours at the stalls |
| day of rest, 10 to 12 | seven of ten, where the hamlet has no holy house | together before the village's |
| 14 to 16 | the children, up to 170 m off | the village's green |
| feast, 13 to 21 | all but the posts and who keeps the hearth | the village's green |

They sit there on the same benches as the village's own (`TownEvening`), and the card says what each of them did that day at mill, saw or jetty.

## For others
- `SettlementCrowd.whereabouts` and `everybody` say `row` (which part) and, for one who is in the village, `what`, `in` and the house.
- **CREATURES:** the man who walks with the flock is mine; the dog and the flock are yours. He takes `way`, `at` and `drink` from your `day`.
- **DG:** as soon as something lays a thing, its places (`CultureForms.places`) take the place of the ring round it; the last column says which.
