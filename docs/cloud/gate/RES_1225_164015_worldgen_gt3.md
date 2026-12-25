# Result 1225_164015_worldgen_gt3 (part, 1 to come, 17:44 UTC, by GT3)
- branch: claude/prod-worldgen-horse @ bad9e4fc6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_dg_hold_e2e.alone.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**So far: home_land, kept_ground, kept_ground_newer, home_roads_ridden, horse_river, horse_river_country, every_script_loads GREEN. Red: **country_kept (journeys already begun)**, horse_comes_back (2 rows), horse_ride (2 rows); we_water_unit (4 rows), whistle_town (1); valley_mounts only the tick cost.**

**test_country_kept is RED in all six old journeys, 14 rows: what they know does not stay where it was.** (Green on batch 10 a5f6e905 at GT8 today; whether 303b539ce7, the base of this merge, is still green nobody has run. GT3 runs it on batch 10's head 2c7b60bbf now, which tells the merge from the batch.)
- **Nothing moves sideways; the ground's height under things changes by 3 to 7 cm:** in seed 1 37 of 278 things (2 dens, 14 places, 21 sites), in seed 2 37 of 247, in seed 3 20 of 395. For instance farmstead (461, -144) 25.17 to 25.24, hanging_tree (-389, -362) 21.68 to 21.74, kurgan (314, -320) 32.46 to 32.51.
- **In seed 1 two dens are GONE:** country_boar_acorns (801, 445) and country_moor_hound_tor (-930, 296); country_sounder_thicket is then "wrong" among the old places that got a body.
- The same in the three well travelled journeys, and after saving with today's game and opening again. Found, looted, his place, hers and the dropped heap are all ok.
So an old journey's country is laid with another height rule than when it was written down (as I read it; not traced).

**test_horse_ride: 101 of 103,** both red rows are the new ones about fences: `LEDGE :: a fence on the ledge stays shut -- below true, highest 0.02, at x 5.1` and `a fence at its foot stays shut -- below true, highest 0.02, at x 5.2`. She was below, and with the fence standing (x 3.6 on the ledge, x 4.5 at its foot) she still comes up to the height of the upper ground (0.02) and stands before the fence at x 5.1 and 5.2; the rule in horse_body.gd:635 ("where something built stands at the ledge's foot or on it, it stays shut") does not see it. The other LEDGE rows pass.

**test_we_water_unit, 4 rows red,** the three P rows as at another runner on the slopes' branch too:
- `P river at 0.0: 20808 half metres of water in both; only the rule 0, only the picture 0, at another level 7`, at 0.5: 21644 and 7, at 1.0: 22101 and 5, edges over lower ground 28.
- `H (fault) with a cell before her that she never asked about she slipped through at 0`: the planted fault finds nothing any more.

**test_dg_hold_e2e: 19 of 20,** `HO4 :: two hundred strokes: each job taken and started in time ... longest 13841 us (floor 13771)`, bound 4 ms: a measure of time with two games beside it; it runs once more alone.

**test_whistle_town, one red:** `COMES :: every whistle with a way brings her -- 60 whistles, 1 without any way for a horse, 1 she did not come to, the longest of the others 29.2 s`. The one: he at (20.6, 2.9, 31.6), she from (62.9, 3.0, 74.0): 19.1 m off after 13.7 s, she stands at (27.6, 3.2, 49.3), refused by a `wall` 61 times. BOOT, ROUND and PLANTED pass.

**test_valley_mounts: 111 of 112,** `PERF :: ... ridden 112.7 us, idle 3.9 us, live average 204.7 us` with two other games beside it: no judgement.

**test_horse_comes_back is RED, 2 rows of 5.** HB1: of 239243 squares she can come to, six places (10 squares) hold her: (-28, -22) x3, (-2, -46) x2, (-97, -173) x2, (-40, 9), (-45, 131), (-50, 134). HB3: she goes down from the road to the water, but on the way up she stands still at (-81.2, 0.7, 11.8), between HALFWAY (-79.4, 12.6) and (-84.0, 10.6), refusal `slope`; the lower half, up from the water to HALFWAY, she does. So the horse's ledge holds at the waterside and the bank above it is what the new ground 4 leaves too steep for her (as I read it; not measured). The whole output:

           she stood at (-75.6, -1.2, 11.2) on the way from (-75.2, 11.0) to (-79.4, 12.6): slope
      [PASS] HB2 :: planted: on ground 3 the same ride from the water to the road is refused
      [PASS] HB4 :: planted: no square inside the parapet counts as reached (0)
           she stood at (-81.2, 0.7, 11.8) on the way from (-79.4, 12.6) to (-84.0, 10.6): slope
      [FAIL] HB3 :: down from the road to the water true, up again false
      [PASS] HB5 :: planted: down a ledge and never up again, she is held at [[], ["(-28, -22) x3", "(-2, -46) x2"], ["(-28, -22) x3"], [], ["(-45, 131) x1", "(-50, 134) x1"], ["(-28, -22) x3", "(-2, -46) x2"], ["(-28, -22) x3", "(-40, 9) x1"], ["(-40, 9) x1"]]
      [FAIL] HB1 :: 239243 squares she can come to, 55 the search left without a way home, 6 places hold her (423 s)
           held: 3 squares at (-28, -22), 4.60 m over the water: [(-28, -22), (-28, -23), (-28, -24)]
           held: 2 squares at (-2, -46), 4.08 m over the water: [(-2, -46), (-3, -46)]
           held: 2 squares at (-97, -173), 12.35 m over the water: [(-97, -173), (-97, -174)]
           held: 1 squares at (-40, 9), 4.01 m over the water: [(-40, 9)]
           held: 1 squares at (-45, 131), 8.48 m over the water: [(-45, 131)]
           held: 1 squares at (-50, 134), 8.35 m over the water: [(-50, 134)]
    HORSE_COMES_BACK: FAIL 2

7 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: test_country_kept, test_dg_hold_e2e, test_home_land, test_horse_river, test_horse_river_country, test_kept_ground, test_kept_ground_newer, test_valley_mounts, test_whistle_town

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_country_kept | **red** | 674 | 4.7 | 1 |
| test_dg_hold_e2e | **red** | 278 | 4.8 | 2 |
| test_every_script_loads | PASS | 166 | 3.1 | 2 |
| test_home_land | PASS | 763 | 4.9 | 1 |
| test_home_roads_ridden | PASS | 139 | 3.8 | 2 |
| test_horse_comes_back | **red** | 571 | 3.9 | 1 |
| test_horse_ride | **red** | 55 | 3.0 | 2 |
| test_horse_river | PASS | 196 | 4.3 | 2 |
| test_horse_river_country | PASS | 283 | 4.6 | 1 |
| test_kept_ground | PASS | 265 | 4.7 | 1 |
| test_kept_ground_newer | PASS | 282 | 4.8 | 1 |
| test_valley_mounts | **red** | 306 | 4.8 | 1 |
| test_we_water_unit | **red** | 175 | 3.8 | 2 |
| test_whistle_town | **red** | 875 | 4.6 | 1 |

test_country_kept:
```
FAIL seed 1, opened: all 278 things of the country he knows are where they were, 5 are new [{ "nest": 2, "place": 14, "site": 21 }, { "nest:country_boar_acorns": ["gone", [801.34, 53.81, 445.36]], "nest:country_moor_hound_tor": ["gone", [-930.41, 57.7, 296.0]], "place:wc:charcoal_burners_clearing:-736_89": [[-735.89, 24.82, 89.33, "charcoal_burners_clearing", 0.0, "road"], [-735.89, 24.85, 89.33, 
FAIL seed 1, opened: 10 old places and dens have got a body, 8 stay as they were; wrong: ["country_sounder_thicket"]
FAIL seed 1, saved by today's game and opened again: all 278 things of the country he knows are where they were, 5 are new [{ "nest": 2, "place": 14, "site": 21 }, { "nest:country_boar_acorns": ["gone", [801.34, 53.81, 445.36]], "nest:country_moor_hound_tor": ["gone", [-930.41, 57.7, 296.0]], "place:wc:charcoal_burners_clearing:-736_89": [[-735.89, 24.82, 89.33, "charcoal_burners_clearing", 0.0, "
FAIL seed 1, saved by today's game and opened again: 10 old places and dens have got a body, 8 stay as they were; wrong: ["country_sounder_thicket"]
FAIL seed 2, opened: all 247 things of the country he knows are where they were, 12 are new [{ "nest": 2, "place": 16, "site": 19 }, { "nest:country_pack_earths": [[32.25, 27.33, -428.2], [32.25, 27.37, -428.2]], "nest:country_silk_oak": [[-574.78, 34.8, -164.29], [-574.78, 34.87, -164.29]], "place:wc:giant_tree:-859_-113": [[-859.22, 51.37, -113.35, "giant_tree", 0.0, "page"], [-859.22, 51.44, -1
FAIL seed 2, saved by today's game and opened again: all 247 things of the country he knows are where they were, 12 are new [{ "nest": 2, "place": 16, "site": 19 }, { "nest:country_pack_earths": [[32.25, 27.33, -428.2], [32.25, 27.37, -428.2]], "nest:country_silk_oak": [[-574.78, 34.8, -164.29], [-574.78, 34.87, -164.29]], "place:wc:giant_tree:-859_-113": [[-859.22, 51.37, -113.35, "giant_tree", 0
FAIL seed 3, opened: all 395 things of the country he knows are where they were, 9 are new [{ "nest": 1, "place": 16, "site": 3 }, { "nest:country_pack_earths": [[374.12, 13.05, -23.49], [374.12, 13.11, -23.49]], "place:wc:hanging_tree:-551_-90": [[-550.57, 30.09, -90.11, "hanging_tree", 0.0, "road"], [-550.57, 30.15, -90.11, "hanging_tree", 0.0, "road"]], "place:wc:hermit_cottage:-865_-236": [[-8
FAIL seed 3, saved by today's game and opened again: all 395 things of the country he knows are where they were, 9 are new [{ "nest": 1, "place": 16, "site": 3 }, { "nest:country_pack_earths": [[374.12, 13.05, -23.49], [374.12, 13.11, -23.49]], "place:wc:hanging_tree:-551_-90": [[-550.57, 30.09, -90.11, "hanging_tree", 0.0, "road"], [-550.57, 30.15, -90.11, "hanging_tree", 0.0, "road"]], "place:wc
FAIL travelled, seed 1, opened: all 278 things of the country he knows are where they were, 5 are new [{ "nest": 2, "place": 14, "site": 21 }, { "nest:country_boar_acorns": ["gone", [801.34, 53.81, 445.36]], "nest:country_moor_hound_tor": ["gone", [-930.41, 57.7, 296.0]], "place:wc:charcoal_burners_clearing:-736_89": [[-735.89, 24.82, 89.33, "charcoal_burners_clearing", 0.0, "road"], [-735.89, 24.
FAIL travelled, seed 1, saved by today's game and opened again: all 278 things of the country he knows are where they were, 5 are new [{ "nest": 2, "place": 14, "site": 21 }, { "nest:country_boar_acorns": ["gone", [801.34, 53.81, 445.36]], "nest:country_moor_hound_tor": ["gone", [-930.41, 57.7, 296.0]], "place:wc:charcoal_burners_clearing:-736_89": [[-735.89, 24.82, 89.33, "charcoal_burners_cleari
FAIL travelled, seed 2, opened: all 247 things of the country he knows are where they were, 12 are new [{ "nest": 2, "place": 16, "site": 19 }, { "nest:country_pack_earths": [[32.25, 27.33, -428.2], [32.25, 27.37, -428.2]], "nest:country_silk_oak": [[-574.78, 34.8, -164.29], [-574.78, 34.87, -164.29]], "place:wc:giant_tree:-859_-113": [[-859.22, 51.37, -113.35, "giant_tree", 0.0, "page"], [-859.22
FAIL travelled, seed 2, saved by today's game and opened again: all 247 things of the country he knows are where they were, 12 are new [{ "nest": 2, "place": 16, "site": 19 }, { "nest:country_pack_earths": [[32.25, 27.33, -428.2], [32.25, 27.37, -428.2]], "nest:country_silk_oak": [[-574.78, 34.8, -164.29], [-574.78, 34.87, -164.29]], "place:wc:giant_tree:-859_-113": [[-859.22, 51.37, -113.35, "gia
FAIL travelled, seed 3, opened: all 395 things of the country he knows are where they were, 9 are new [{ "nest": 1, "place": 16, "site": 3 }, { "nest:country_pack_earths": [[374.12, 13.05, -23.49], [374.12, 13.11, -23.49]], "place:wc:hanging_tree:-551_-90": [[-550.57, 30.09, -90.11, "hanging_tree", 0.0, "road"], [-550.57, 30.15, -90.11, "hanging_tree", 0.0, "road"]], "place:wc:hermit_cottage:-865_
FAIL travelled, seed 3, saved by today's game and opened again: all 395 things of the country he knows are where they were, 9 are new [{ "nest": 1, "place": 16, "site": 3 }, { "nest:country_pack_earths": [[374.12, 13.05, -23.49], [374.12, 13.11, -23.49]], "place:wc:hanging_tree:-551_-90": [[-550.57, 30.09, -90.11, "hanging_tree", 0.0, "road"], [-550.57, 30.15, -90.11, "hanging_tree", 0.0, "road"]]
COUNTRY_KEPT: FAIL 14
```

test_dg_hold_e2e:
```
  [FAIL] HO4 :: two hundred strokes: each job taken and started in time -- 600 cells; median frame 1681 us, 95 of 100 under 2727 us, longest 13841 us; a stroke itself 1989 us at most; a sum of about half a millisecond took up to 534 us; worker job 320 ms; { "copy": 2642, "task": 176, "plot": 4084, "floor": 13771, "plants": 63 }
```

test_horse_comes_back:
```
  [FAIL] HB3 :: down from the road to the water true, up again false
  [FAIL] HB1 :: 239243 squares she can come to, 55 the search left without a way home, 6 places hold her (423 s)
HORSE_COMES_BACK: FAIL 2
```

test_horse_ride:
```
  [FAIL] LEDGE :: a fence on the ledge stays shut — below true, highest 0.02, at x 5.1
  [FAIL] LEDGE :: a fence at its foot stays shut — below true, highest 0.02, at x 5.2
```

test_valley_mounts:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 112.7 us, idle 3.9 us, live average 204.7 us
```

test_we_water_unit:
```
FAIL P river at 0.0: 20808 half metres of water in both; only the rule 0, only the picture 0, at another level 7; edges over lower ground 0
FAIL P river at 0.5: 21644 half metres of water in both; only the rule 0, only the picture 0, at another level 7; edges over lower ground 0
FAIL P river at 1.0: 22101 half metres of water in both; only the rule 0, only the picture 0, at another level 5; edges over lower ground 28
FAIL H (fault) with a cell before her that she never asked about she slipped through at 0
```

test_whistle_town:
```
  [FAIL] COMES :: every whistle with a way brings her -- 60 whistles, 1 without any way for a horse, 1 she did not come to, the longest of the others 29.2 s
```
