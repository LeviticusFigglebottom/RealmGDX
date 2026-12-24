# DG centuries: a player's place over 100 to 300 years

Branch `claude/cloud-dg-centuries`, on `claude/cloud-dg-next6`. Linux headless; only `chronicle/`. The rules are in
SIM_CONTRACT 20.19, the code in `chronicle/src/places.cpp`.

## What holds
A place founded with houses and a hearth is lived in for centuries without anybody's hand, whether the founder stays, leaves, hands
on or is killed. It is no machine for people or food. It loses people for reasons that are true, may stand empty for a time in bad
country, and fills again by itself. Nothing dangled in 30 lives of 200 to 300 years, nor in 144 histories of 200.

## Flaws found and mended
| Flaw | Mended |
|---|---|
| A place's safety had two owners (its own day and the healing of the towns' roads) | `keep_watch` alone; `caravan_hazards` leaves a place out |
| A den's raid could count twice, or a den be dug for a hamlet | one raid, one victim (`place_takes_raid`); dens belong to towns |
| Empty houses were besieged, conquered, and held a court | hosts pass them by; they are held with the next town; they revive by themselves |
| A crowd of the hungry could settle on a hamlet | only `place_day` brings people, one household at a time |
| **The revolving door.** A place that was the safest spot for miles emptied after every raid, into towns that have robbers all year, and filled again a month later: up to 7 households a year in and out of 6 houses | a fright is no flight: people leave for fear only when it lasts (two raids within the year, or the country is that bad) and the next town is safer than the place is without the fright; nobody new trusts a place robbed twice within the year; a raid the founder beat off does not count |

The last one over the same 30 lives (7,200 years):

| | came | left for fear | for hunger | no roof | raids | killed in raids | stood empty |
|---|---|---|---|---|---|---|---|
| before | 6,303 | 5,299 | 452 | 354 | 9,646 | 2,216 | 7 % |
| after | 4,123 | 3,081 | 465 | 325 | 9,330 | 1,996 | 10 % |

It is emptier because a place in truly bad country is now given up, not refilled each month.

## The survey (after)
Six houses, 2,000 of grain, no fence; `heir` has a fence and hands on every 30 years; `killed` has three houses and 600 of grain, and the
founder dies after 20 years; `gone`: he leaves after 10. Figures by century are divided by `/`. "Near": the people of the towns its roads
lead to, against the same seed without a place (mean of the decades).

| World | Seed, scene | People | Stood empty | Came | Left (roof, hunger, fear) | Raids (robbers, den, war) | Killed | Help | Safety | Near |
|---|---|---|---|---|---|---|---|---|---|---|
| daggerfall_classic | 1 stay | 19/16/13 | 0%/5%/8% | 193 | 180 (14, 3, 163) | 366 (292, 15, 59) | 72 | 36 | 0.62 | 1.02 |
| daggerfall_classic | 2 stay | 20/14/10 | 5%/4%/10% | 265 | 263 (24, 24, 215) | 398 (255, 0, 143) | 93 | 87 | 0.62 | 0.98 |
| daggerfall_classic | 3 gone | 8/9 | 13%/50% | 257 | 242 (0, 42, 200) | 293 (251, 15, 27) | 68 | 300 | 0.39 | 1.61 |
| daggerfall_classic | 4 heir | 20/15 | 5%/8% | 233 | 229 (11, 7, 211) | 363 (75, 0, 288) | 71 | 15 | 0.67 | 0.77 |
| daggerfall_classic | 5 killed | 8/6 | 12%/14% | 178 | 169 (4, 13, 152) | 258 (164, 0, 94) | 57 | 0 | 0.60 | 1.14 |
| dark_age | 1 stay | 10/14/10 | 0%/1%/0% | 120 | 87 (6, 31, 50) | 467 (433, 34, 0) | 91 | 303 | 0.56 | 0.94 |
| dark_age | 2 stay | 6/3/0 | 68%/81%/75% | 412 | 412 (2, 53, 357) | 247 (162, 79, 6) | 53 | 0 | 0.27 | 1.82 |
| dark_age | 3 gone | 15/11 | 13%/8% | 140 | 132 (5, 7, 120) | 512 (497, 6, 9) | 99 | 0 | 0.41 | 0.94 |
| dark_age | 4 heir | 20/17 | 1%/3% | 62 | 56 (14, 12, 30) | 192 (169, 7, 16) | 52 | 83 | 0.68 | 1.08 |
| dark_age | 5 killed | 5/4 | 9%/12% | 110 | 109 (6, 9, 94) | 323 (249, 35, 39) | 55 | 0 | 0.53 | 0.95 |
| free_cities | 1 stay | 18/19/17 | 4%/0%/0% | 106 | 99 (20, 11, 68) | 299 (248, 2, 49) | 66 | 207 | 0.67 | 0.82 |
| free_cities | 2 stay | 20/14/19 | 0%/0%/0% | 51 | 38 (17, 5, 16) | 205 (197, 0, 8) | 45 | 56 | 0.68 | 0.91 |
| free_cities | 3 gone | 17/14 | 2%/12% | 175 | 164 (7, 8, 149) | 458 (390, 0, 68) | 89 | 0 | 0.48 | 0.85 |
| free_cities | 4 heir | 28/18 | 0%/0% | 31 | 42 (27, 0, 15) | 110 (80, 0, 30) | 22 | 0 | 0.78 | 0.99 |
| free_cities | 5 killed | 8/4 | 7%/2% | 52 | 38 (2, 2, 34) | 176 (151, 0, 25) | 29 | 0 | 0.66 | 1.19 |
| frontier_colonies | 1 stay | 20/11/12 | 0%/2%/1% | 108 | 75 (15, 6, 54) | 466 (414, 52, 0) | 136 | 0 | 0.59 | 0.86 |
| frontier_colonies | 2 stay | 7/11/10 | 17%/22%/29% | 342 | 335 (8, 35, 292) | 489 (383, 105, 1) | 110 | 0 | 0.44 | 0.92 |
| frontier_colonies | 3 gone | 9/10 | 8%/3% | 86 | 72 (2, 0, 70) | 589 (581, 0, 8) | 118 | 225 | 0.45 | 0.75 |
| frontier_colonies | 4 heir | 16/16 | 1%/1% | 48 | 33 (11, 3, 19) | 153 (134, 0, 19) | 52 | 74 | 0.74 | 0.95 |
| frontier_colonies | 5 killed | 7/7 | 7%/14% | 103 | 94 (1, 1, 92) | 354 (266, 83, 5) | 61 | 0 | 0.49 | 0.90 |
| old_empire | 1 stay | 24/18/13 | 0%/4%/15% | 194 | 197 (23, 15, 159) | 310 (202, 11, 97) | 78 | 0 | 0.64 | 0.90 |
| old_empire | 2 stay | 20/18/9 | 3%/17%/12% | 264 | 260 (13, 46, 201) | 323 (191, 9, 123) | 67 | 63 | 0.64 | 1.07 |
| old_empire | 3 gone | 21/12 | 3%/8% | 95 | 91 (13, 1, 77) | 385 (368, 0, 17) | 84 | 0 | 0.52 | 0.99 |
| old_empire | 4 heir | 21/21 | 0%/1% | 39 | 39 (14, 0, 25) | 114 (66, 0, 48) | 25 | 61 | 0.77 | 1.12 |
| old_empire | 5 killed | 10/8 | 0%/4% | 37 | 33 (6, 2, 25) | 143 (133, 0, 10) | 40 | 0 | 0.67 | 1.07 |
| shattered_provinces | 1 stay | 14/23/14 | 2%/0%/1% | 90 | 76 (9, 36, 31) | 302 (285, 0, 17) | 64 | 207 | 0.66 | 1.00 |
| shattered_provinces | 2 stay | 18/13/14 | 1%/5%/3% | 171 | 144 (15, 53, 76) | 345 (284, 43, 18) | 85 | 94 | 0.59 | 0.96 |
| shattered_provinces | 3 gone | 7/8 | 50%/36% | 78 | 75 (5, 6, 64) | 389 (388, 0, 1) | 59 | 182 | 0.34 | 0.77 |
| shattered_provinces | 4 heir | 26/21 | 2%/2% | 45 | 53 (25, 28, 0) | 96 (96, 0, 0) | 20 | 17 | 0.77 | 1.07 |
| shattered_provinces | 5 killed | 10/7 | 2%/1% | 38 | 34 (6, 6, 22) | 205 (197, 2, 6) | 35 | 0 | 0.65 | 1.02 |

- **What makes a place thrive is the country.** Where its mean safety is 0.6 or more it is lived in 83 to 100 days of 100 in every century.
  At 0.45 and less it is thin, and in `dark_age` 2, `daggerfall_classic` 3 and `shattered_provinces` 3 empty a third to four fifths of the time.
- **A fence is worth it.** The same seeds for 300 years without and with one stood empty: `dark_age` 2 75 % and 21 %, `frontier_colonies` 2 23 %
  and 4 %, `daggerfall_classic` 2 6 % and 3 %; mean safety 0.27 and 0.43, 0.44 and 0.64, 0.62 and 0.71.
- **The neighbours stay as they were:** over all decades the towns near it hold 0.97 (median) of the people they hold without a place, the world
  1.00 (0.89 to 1.07 in nine decades of ten). A single town goes its own way once history differs, hence 0.72 to 1.82 in the last column.
- `daggerfall_classic` 2 and 4 lie on a border that changed hands among more than ten realms: a third to four fifths of their raids are hosts.

## The world beside it (VISION 4.2)
`--bands`: 6 presets, seeds 1 to 6, 200 years, four histories of each: no place; one sack of grain more in the home town; a place
that is kept; houses left bare. A player stands in the world in all four. Looked at in years 50, 100 and 200.

| Mean of 36 | people against year 10 (y100, y200) | realms | effective realms | top share | prices under 60 % | at the ceiling | wars by y200 |
|---|---|---|---|---|---|---|---|
| no place | 1.22, 1.13 | 7.1, 6.9 | 3.54, 4.09 | 0.46, 0.37 | 0.19, 0.21 | 0.05, 0.05 | 345 |
| a sack more | 1.22, 1.12 | 7.0, 7.0 | 3.48, 4.13 | 0.46, 0.38 | 0.20, 0.21 | 0.05, 0.04 | 341 |
| a place kept | 1.23, 1.12 | 6.7, 6.8 | 3.62, 3.94 | 0.46, 0.39 | 0.21, 0.20 | 0.05, 0.05 | 338 |
| bare houses | 1.23, 1.11 | 6.6, 7.2 | 3.59, 4.27 | 0.46, 0.36 | 0.19, 0.20 | 0.05, 0.05 | 370 |

- Single histories differ, as they should; the median place moves the world's people by 1 to 5 % at year 100 and 2 to 6 % at year 200, either way.
- Five presets hold every band looked at with a place kept as without. (With bare houses one `daggerfall_classic` seed of six misses
  effective realms.)
- **`old_empire` misses "effective realms at least 1.6 at year 100" without any place**: 3 of seeds 1 to 6, 8 of seeds 7 to 16. With a
  place kept it is 5 of 6 and 8 of 10. In seeds 1 to 6 it came out lower in all six, a part of that being arithmetic: the hamlet was
  counted as one more town of the empire. `--bands` now leaves places out of the count; seeds 7 to 16 so counted: 3 higher, 4 lower, 3 the
  same. The place is not the cause; the base (`next6`, a player standing in it) is, and that is not looked into here.

## The tests
`tests/places_centuries.sh` (under a minute, step 4n of `run_m1.sh`): lives of 100 years in three presets, one owner of safety, frights, empty
houses, heir, death, fallen realm, dead neighbours, 1 and 4 threads, saves and deltas played on; 22 planted faults, each caught by its check.

One measure was changed, not only added: `life.no_food_machine` divided the store by the people of that very day, so the last man of an
emptied hamlet "had" 14 years of food that twenty had laid in. It now divides by the most who ate there within the year, and the bound went
from six years down to four (measured: at most 35 months).

## The tool
`make places_centuries_test`, then in `chronicle/`:
- `./build/linux/places_centuries_test --survey PRESET SEED YEARS stay|gone|killed|heir HOMES FOOD FENCE`: one line a decade.
- `./build/linux/places_centuries_test --bands PRESET YEARS SEEDS...`: the figures of VISION 4.2, four histories a seed.
- `bash tests/places_centuries.sh --survey DIR`: all of it, larger. The survey above took 7 minutes and the bands 12, one job each.

## Not proved
- Only one place at a time, and one player. Two founders' places near each other over centuries were not run.
- Houses, hearth and fence are as they were set. In the game nobody mends or burns them while no player is near; a founder who
  builds on, or whose houses decay, was not played for centuries.
- `answer` (a raid beaten off) is tested for its rule, not over a long life.
- Bands: 6 seeds, not the 10 of VISION; "you matter" and "no blow-up" were not run as VISION runs them. 200 years, not 300; of the
  markets band only the shares over all prices, not those of single goods.
- The mean place holds 16 people in its first century and 12 in its third: old couples and lone survivors keep a house until they die (2.6 people a
  household against the towns' 3.2). Taken as true to life, not as a flaw; nobody has judged it in play.
- The founder in `stay` and `gone` was still alive after 200 and 300 years: a player's person did not die of age here. Not this part's law.
- Windows, the DLL and Godot were not run: `chronicle/` changed, so the DLLs must be rebuilt.
