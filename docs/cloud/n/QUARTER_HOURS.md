# Who is where by the hour, in each kind of quarter (N, 25 December 2026)

Order: lead, 25 December ("few people, each with a reason, none standing about"; "plan the day for the whole parish"). Branch `claude/cloud-n-hours`, **work in progress**, on batch 10 10290b4296 + worldgen 80d0595237 + FC's day and quarters + creatures' beasts by quarter + DG's things + CT's newest `quarters.json`. No batch may take it: worldgen's quarters are not ready.
The table is data, `data/world/quarter_day.json`; the function is `game/world/settlement/quarter_day.gd` (`QuarterDay`, pure). It lies over `VillageDay`: well, fields, beasts, noon at home, inn, feast and sorrow are as in every small place ([VILLAGE_LIFE.md](VILLAGE_LIFE.md), [FC's page](../fc/HAMLET_DAY.md)); here is only what a quarter lives by.

## The sixteen kinds of a hamlet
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
| **posting yard** | the bar's keeper, two shifts | 5 to 14, 13 to 22 | beside the way in | any, rest, feast | `road_bar` bar, sit |
| | the ostler | 6 to 9, 16 to 19 | the horses | wet, rest | |
| | two | 8 to 11, 14 to 16 | loading, at the warehouse's door | wet | |
| **burners** (CT's new) | who watches the clamp, three shifts | 5 to 14, 13 to 22, 21 to 6 | the clamp; whoever has the night sleeps by day | any, rest, feast | |
| | two with axes, or none | 7 to 12, 13 to 16 | the logs | wet | |
| **orchard** | three | autumn, 7 to 12, 13 to 17 | picking | in | |
| | one | spring and winter | pruning | in | |
| | an old one | summer, 9 to 11, 15 to 17 | the bees | in | |
| | the brewer | by the season | within, at the press | any | `fruit_press` press, mill |
| **salt pans** | two with rakes, or none | not in winter; 6 or 7 to 11, 14 to 17 or 18 | the pans | in | |
| | one | 8 to 12, 13 to 16 | sacks to the door | in | |
| | the boilers | 6 to 12, 13 to 18 | within | any | |
| **pilgrims' close** | who sells candles | 8 to 12, 13 to 18 | the shrine | wet, rest, feast | `candle_stand` light, give |
| | an old one | 7 to 9 | sweeps before the holy door | in, rest | |
| | one | 11 to 14 | bread at the hospice | wet, rest | |
| **the post** | the sentry, three shifts | 5 to 14, 13 to 22, 21 to 6 | the way in | any, rest, feast | `stockade_gate` gate, watch |
| | two, or none | 8 to 11, 14 to 16 | drill in the yard | wet | |
| **pens** | the drover | 6 to 9, 16 to 18 | the cattle | wet, rest | `great_pens` drive, bid |
| | one, and one with a fork | 9 to 12, 13 to 15; 7 to 10 | fodder; dung | wet | |
| | an old one | 14 to 16 | the tally | in | |
| **hide yard** | two | 8 to 12, 13 to 16 | scraping at the frames | in | |
| | the tanner; the hunter | 7 to 12, 13 to 17; 14 to 17 | his door; the frames | wet; in | |

A village's own quarters are thin yet, for worldgen lays none: market green (a porter), clan (who keeps the fire), homes (the washing); the heart has the well, the bench, the inn and the stalls already.

**The day's end, everywhere:** in the hour in which the fields are left (17, 18, 18, 15 by season) nine of ten of all who are free stand together about the common thing, and then go home or to the inn. Not in rain or snow.
**Somebody is always at home** in a farm and at a fold, day and night, feast or market: one keeps the hearth.
**Who is taken first:** whom the land can spare the soonest. Then, where there are too few, those whose trade is a barn, a granary or the like, where nobody comes to buy; last, who keeps a house, but one of them. The first on the land, who sees to the beasts, the lantern, the stalls and the notables are never taken. A row whose place the quarter has not (no jetty, no mill) falls to its next place or away.

## The whole village: a hamlet with `of`
Its people belong to the village. They set out as much sooner as the way asks (some 108 m in an hour of the clock), by the road of the plan, the lanes within both places counted, and nobody goes farther than 420 m. Whoever has a post (ferry, bar, sentry, clamp, flock) does not go.

| When | Who | What |
|---|---|---|
| evening, 19 to 21, some to 23 | one in three of the grown; miller, smith, sawyer, miner, fisher three nights of four | the village's inn, if the hamlet has none of its own (a bed to let in somebody's home is none) |
| market day, before noon | half of those without a trade | two hours at the stalls |
| day of rest, 10 to 12 | seven of ten, where the hamlet has no holy house | together before the village's |
| 14 to 16 | the children, up to 170 m off | the village's green |
| feast, 13 to 21 | all but the posts and who keeps the hearth | the village's green |

They sit there on the same benches as the village's own (`TownEvening`), and the card says what each of them did that day at mill, saw or jetty.

## For others
- `SettlementCrowd.whereabouts` and `everybody` say `row` (which part) and, for one who is in the village, `what`, `in` and the house.
- **CREATURES:** the man who walks with the flock is mine; the dog and the flock are yours. He takes `way`, `at` and `drink` from your `day`.
- **DG:** as soon as something lays a thing, its places (`CultureForms.places`) take the place of the ring round it; the last column says which.

## Proofs
`test_n_quarter_hours`, rows QH1 to QH9; `lay=landing:8` names a kind and a seed, `lay=whole:1` a journey as he meets it, with worldgen's villages and their hamlets on their own roads. Planted and found: "alone", "one_saw", "left", "apart", "wet". Results with their sha: STATUS_N.

**Journeys, seeds 1, 3 and 5:** of the hamlets 100 to 400 m off somebody sits in the village's inn on 3 to 7 nights of 7, by the road; Fenothas' salt pans (seed 1) lie 514 m off by road, twice the straight way, and nobody goes.

**What it showed: a hamlet has 4 to 14 people, and that is thin for these tables.** The first rows of a kind are filled (the ferryman, the pair at the saw, the clamp by day and night), the later ones where there are ten or more. So the order of the rows is what counts: CT, worldgen, say if another man matters more.

## Not done
- Nobody has seen it, on a card or in software. No frame time measured.
- The saw, the sack and the bar do not move; DG's things are laid as common things now, but the men stand in a ring round them and not at `CultureForms.places` yet.
