# The dear meat of the first morning (30 December 2026)

PR's month met meat and fish at four times their worth in the home town of the Old Empire's first seed, and a player who owned a plot,
its plans and the first timber on his first evening.

**Cause.** `worldgen.cpp` measures a town's pasture and fishing water (`land[GOOD_FARE]`) once, by its first herders. Hands beyond it bring in a
quarter. Under the living economy fields and woods had been given room for later generations; pasture had not. Every town at the ceiling had
its pasture full (seed 1, year 100: 16 of 40 towns, six people in ten; the home town 456 herders and fishers on ground for 425, at a yield of
0.54, its store empty). Neither the shop nor the refugees nor the season has a part in it.

**Cure.** Pasture for at least 4 in 10 of the town's founding hands. Swept over six seeds and five worlds: 3 in 10 leaves meat at the ceiling in 6
to 16 towns of a hundred, 4 in 10 in 4 to 8 like other goods, 5 in 10 in 0 to 3.

| Six worlds, four seeds, years 50, 75, 100 | before | after |
| --- | ---: | ---: |
| towns with meat at the ceiling | 677 of 2,880 | 212 |
| the greatest town of a world | 19 of 72 | 6 |
| the first journey's home town | 3.98 of the base | 1.48 |

`world_vitality`, four seeds and 300 years: every world within every band, before and after.

**The trades of the land had been tuned to the famine price.** With honest meat a week of hunting only broke even and a farm's first week lost.
Race and wood give back more a day (3 fish for 2, 2 deer for 1), two eggs or pails fill a measure instead of four, beasts are cheaper.

| Copper a day over a week (`test_n_week_e2e`) | famine price | honest price, old yields | now |
| --- | ---: | ---: | ---: |
| fish (first day) | 69 (184) | 31 (79) | 40 (102) |
| hunt (first day) | 64 (153) | 31 (66) | 49 (66) |
| farm | 33 | 13 | 28 |
| quarry, forge | | | 37, 26 |

**The plot's second cause.** It costs 120 and a newcomer arrives with 150: he can buy it before he has done anything. For the lead.

**Where it goes in.** It changes every history of the living model: new `chronicle` libraries, and the first seeds searched again
(`test_first_seeds` FS01: Free Cities 2 and Dark Age 2 no longer hold what their cards say). Best together with PR's plots.
