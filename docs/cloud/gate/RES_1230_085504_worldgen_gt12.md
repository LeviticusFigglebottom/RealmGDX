# Result 1230_085504_worldgen_gt12 (complete, by GT12, 15:53 UTC)
- branch: claude/prod-country-b11 @ a304b32025; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **20 pass, 6 not, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 9

**This request was replaced at 09:02 UTC by 1230_090204_worldgen (7d0542febb: one commit more, two typed comparisons, in data_root.gd and settlement_planner.gd).** I saw that only at 09:42. All rows here ran on a304b32025; the lane says that points 3 and 5 stay good. Nothing more is begun here.

**Point 2, the old journeys: nothing differs.** 20,397 sums on A, all of them there on B with the same value, seeds 1 and 6, numbers 0, 1 and 2. B has 56 more, only the new keys `own_houses` and `shape` of its hamlets, as the lane expects.
**Point 1, test_every_script_loads: red, one file, a test:** `world/nature/tests/test_falls_rim.gd:50` calls `_lips()` with 7 arguments where 8 are wanted. No script of the game is named. Until that is mended test_falls_rim (point 3) cannot load. Not repeated: a parse error stays.
The native library was built from a304b32025 (another one than A's), and loads.

**GT12 takes point 2, the whole comparison of the old journeys** (country_sums on A and B, seeds 1 and 6, one seed a job), **and test_country_kept, test_kept_ground_newer, test_pass_pages_kept, test_every_script_loads.** All else is free.

**The old journeys, A = a73f4df054 against B = a304b32025** (pages=1, B with ground=3, REALM_REGION=1; country_sums.gd copied from B into A, which has none):

| seed, number | sums on A | sums on B | differing | only on A | only on B |
|---|---|---|---|---|---|
| s1 r0 | 2461 | 2467 | 0 | 0 | 6 |
| s1 r1 | 5229 | 5241 | 0 | 0 | 12 |
| s1 r2 | 2670 | 2676 | 0 | 0 | 6 |
| s6 r0 | 1659 | 1665 | 0 | 0 | 6 |
| s6 r1 | 6470 | 6490 | 0 | 0 | 20 |
| s6 r2 | 1908 | 1914 | 0 | 0 | 6 |

- s1 r0, only on B, the first ten: s1 r0 place hamlet_1.own_houses, s1 r0 place hamlet_1.shape, s1 r0 place hamlet_2.own_houses, s1 r0 place hamlet_2.shape, s1 r0 place hamlet_3.own_houses, s1 r0 place hamlet_3.shape
- s1 r1, only on B, the first ten: s1 r1 place hamlet_1.own_houses, s1 r1 place hamlet_1.shape, s1 r1 place hamlet_2.own_houses, s1 r1 place hamlet_2.shape, s1 r1 place hamlet_3.own_houses, s1 r1 place hamlet_3.shape, s1 r1 place hamlet_4.own_houses, s1 r1 place hamlet_4.shape, s1 r1 place hamlet_5.own_houses, s1 r1 place hamlet_5.shape
- s1 r2, only on B, the first ten: s1 r2 place hamlet_1.own_houses, s1 r2 place hamlet_1.shape, s1 r2 place hamlet_2.own_houses, s1 r2 place hamlet_2.shape, s1 r2 place hamlet_3.own_houses, s1 r2 place hamlet_3.shape
- s6 r0, only on B, the first ten: s6 r0 place hamlet_1.own_houses, s6 r0 place hamlet_1.shape, s6 r0 place hamlet_2.own_houses, s6 r0 place hamlet_2.shape, s6 r0 place hamlet_3.own_houses, s6 r0 place hamlet_3.shape
- s6 r1, only on B, the first ten: s6 r1 place hamlet_1.own_houses, s6 r1 place hamlet_1.shape, s6 r1 place hamlet_10.own_houses, s6 r1 place hamlet_10.shape, s6 r1 place hamlet_2.own_houses, s6 r1 place hamlet_2.shape, s6 r1 place hamlet_3.own_houses, s6 r1 place hamlet_3.shape, s6 r1 place hamlet_4.own_houses, s6 r1 place hamlet_4.shape
- s6 r2, only on B, the first ten: s6 r2 place hamlet_1.own_houses, s6 r2 place hamlet_1.shape, s6 r2 place hamlet_2.own_houses, s6 r2 place hamlet_2.shape, s6 r2 place hamlet_3.own_houses, s6 r2 place hamlet_3.shape

```
A: LAID s1 r0: 3728 ms, 55 files read
A: DONE s1 r0: 3 places, 114 sites, 12 pages, 2461 sums
A: LAID s1 r1: 9255 ms, 45 files read
A: DONE s1 r1: 6 places, 240 sites, 70 pages, 5229 sums
A: LAID s1 r2: 6642 ms, 10 files read
A: DONE s1 r2: 3 places, 125 sites, 15 pages, 2670 sums
B: LAID s1 r0: 3697 ms, 57 files read
B: DONE s1 r0: 3 places, 114 sites, 12 pages, 2467 sums
B: LAID s1 r1: 7960 ms, 48 files read
B: DONE s1 r1: 6 places, 240 sites, 70 pages, 5241 sums
B: LAID s1 r2: 4459 ms, 10 files read
B: DONE s1 r2: 3 places, 125 sites, 15 pages, 2676 sums
A: LAID s6 r0: 1489 ms, 57 files read
A: DONE s6 r0: 3 places, 74 sites, 11 pages, 1659 sums
A: LAID s6 r1: 11555 ms, 49 files read
A: DONE s6 r1: 10 places, 292 sites, 86 pages, 6470 sums
A: LAID s6 r2: 2415 ms, 13 files read
A: DONE s6 r2: 3 places, 87 sites, 15 pages, 1908 sums
B: LAID s6 r0: 1370 ms, 60 files read
B: DONE s6 r0: 3 places, 74 sites, 11 pages, 1665 sums
B: LAID s6 r1: 8159 ms, 57 files read
B: DONE s6 r1: 10 places, 292 sites, 86 pages, 6490 sums
B: LAID s6 r2: 1827 ms, 13 files read
B: DONE s6 r2: 3 places, 87 sites, 15 pages, 1914 sums
```

**Cause of the red file:** cloud-z's `_lips` has an eighth argument `home` (a73f4df054, ground_carpet.gd:846), SLOPES' test_falls_rim (ba0d5da3aa) calls it with seven. Cure: `null, false)` at line 50. The row zz_falls_rim_repaired is that test with this one word added, in a copy.
**Also taken by GT12, 09:12 UTC:** test_rock_body, test_rock_in_country, test_rock_bars, test_built_waters, test_wild_monsters, test_horse_ride, test_homes_inside, test_culture_halls.

**Also taken by GT12, 09:28 UTC, nobody having named them:** test_place_ground, test_post_rail, test_region_callers, test_river_fall, test_village_ground, and test_horse_ground: there is no test_horse_terrain on this commit, and that is the nearest name.

**test_rock_bars RW9: green on ba0d5da3aa** (RES_1230_034024_slopes-head_gt11), red on the join. The good halves hold (no rock on the road, no cart met, the man walks 56 of 56 m). What fails is the plant: looked for beside the road, rock is found at 0 places. So either the join's country has the road nearest a steep side somewhere else, where no rock stands beside it, or that rock is no longer laid; test_rock_in_country, green here, speaks against the second.
**zz_falls_rim_repaired is green:** with the one word at line 50 test_falls_rim passes on the join.

**test_region_callers (285 of 340 points in the reach's water told wrong): SLOPES'.** Green on A a73f4df0, red on ba0d5da3aa (both GT11b, RES_1230_090204_worldgen_gt11b). Not repeated.
test_rock_bars RW9 red again alone, the same numbers. The rooms' fitting: test_homes_inside green; test_culture_halls green.

**test_village_ground:** the good rows pass; one PLANT is not seen ("a way laid as if nothing were tilled": []), twice.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| country_sums_A_seed1 | a73f4df0 | pass | 277 | 3.2 | 0 | 1 |
| country_sums_A_seed6 | a73f4df0 | pass | 323 | 3.2 | 0 | 2 |
| country_sums_B_seed1 | a304b320 | pass | 277 | 3.3 | 0 | 1 |
| country_sums_B_seed6 | a304b320 | pass | 321 | 3.3 | 0 | 1 |
| test_built_waters | a304b320 | pass | 44 | 3.1 | 0 | 1 |
| test_country_kept | a304b320 | pass | 686 | 4.8 | 0 | 2 |
| test_culture_halls | a304b320 | pass | 158 | 3.1 | 0 | 2 |
| test_every_script_loads | a304b320 | **FAIL** rc=1 | 173 | 3.0 | 1 | 2 |
| test_homes_inside | a304b320 | pass | 127 | 3.1 | 0 | 2 |
| test_horse_ground | a304b320 | pass | 185 | 4.8 | 0 | 0 |
| test_horse_ride | a304b320 | pass | 57 | 3.1 | 0 | 2 |
| test_kept_ground_newer | a304b320 | pass | 309 | 4.8 | 0 | 1 |
| test_pass_pages_kept | a304b320 | pass | 269 | 3.2 | 0 | 1 |
| test_place_ground | a304b320 | pass | 237 | 3.2 | 0 | 1 |
| test_post_rail | a304b320 | pass | 119 | 3.9 | 0 | 1 |
| test_region_callers | a304b320 | **FAIL** rc=1 | 127 | 4.2 | 0 | 2 |
| test_region_callers.on_A_a73f4df0 | a73f4df0 | pass | 99 | 3.9 | 0 | 2 |
| test_river_fall | a304b320 | pass | 149 | 3.9 | 0 | 1 |
| test_rock_bars.again | a304b320 | **FAIL** rc=1 | 236 | 5.2 | 0 | 0 |
| test_rock_bars | a304b320 | **FAIL** rc=1 | 279 | 4.9 | 0 | 1 |
| test_rock_body | a304b320 | pass | 44 | 3.0 | 0 | 1 |
| test_rock_in_country | a304b320 | pass | 237 | 5.0 | 0 | 1 |
| test_village_ground.again | a304b320 | **FAIL** rc=1 | 110 | 3.3 | 0 | 0 |
| test_village_ground | a304b320 | **FAIL** rc=1 | 141 | 3.3 | 0 | 2 |
| test_wild_monsters | a304b320 | pass | 93 | 3.1 | 0 | 2 |
| zz_falls_rim_repaired | a304b320 | pass | 118 | 4.3 | 0 | 1 |

**test_every_script_loads** @ a304b320 (rc=1, 173 s)
```
          at: GDScript::reload (res://world/nature/tests/test_falls_rim.gd:50)
          GDScript backtrace (most recent call first):
              [0] _initialize (res://tests/test_every_script_loads.gd:34)
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 3732 scripts load  [res://world/nature/tests/test_falls_rim.gd]
```

**test_region_callers** @ a304b320 (rc=1, 127 s)
```
FAIL at 3641 points of Belorgard's north-west quarter: 340 lie in the reach's water and answer its surface (285 wrong; 124 of them too deep to walk now), the other 3301 answer as with the region off (0 changed)
```

**test_rock_bars.again** @ a304b320 (rc=1, 236 s)
```
FAIL RW9 60 m of road under rock: 0 places of it in rock, a cart's box meets rock 0 times; planted, aside: 0 places, 0 times
test_rock_bars: 1 FAILED
```

**test_rock_bars** @ a304b320 (rc=1, 279 s)
```
FAIL RW9 60 m of road under rock: 0 places of it in rock, a cart's box meets rock 0 times; planted, aside: 0 places, 0 times
test_rock_bars: 1 FAILED
```

**test_village_ground.again** @ a304b320 (rc=1, 110 s)
```
FAIL planted: a way laid as if nothing were tilled is seen: []
VILLAGE_GROUND: 1 FAILED
```

**test_village_ground** @ a304b320 (rc=1, 141 s)
```
FAIL planted: a way laid as if nothing were tilled is seen: []
VILLAGE_GROUND: 1 FAILED
```
