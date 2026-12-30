# Result 1230_190413_worldgen_gt3 (final, 19:42 UTC, by GT3)
- branch: claude/prod-worldgen-five-try7 @ 3e76960ec; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**3e76960ece loads: 3757 scripts, SCRIPT ERROR lines: 0.** (No new import was needed for it: no new class or resource came in; test_every_script_loads ran on the tree itself, in about three minutes.) The rest follows in the order asked.

**The four forms:** `docs/cloud/gate/files/forms_1230_190413.jpg` on `claude/cloud-gt3-plans` (dump_forms without a SCRIPT ERROR; a drawn sheet of the voxels by form_sheet.py, no picture of the game). The harbour crane is only its stone base in all three seeds: see the next lines.

**The nine other journeys do not run here:** the lane asks for them again in 1230_191700.

**zz_plan_dump: 2 plans, SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_190413.tar.gz`. Every line with DUMP, "  A ", misses and TIME, uncut (the audit's lines and the misses stand before the DUMP of their town):

```
  A prop hamlet_4: washing_line at (-498.1, 1298.0) stands loose, 4.1 m from settlement_hamlet_4_b124
  A prop hamlet_4: beehive_garden at (-504.4, 1296.8) stands loose, 8.5 m from settlement_hamlet_4_b124
  A prop hamlet_4: garden at (-463.5, 1311.4) stands loose, 3.7 m from settlement_hamlet_4_b125
  A prop hamlet_4: garden at (-458.6, 1312.1) stands loose, 8.5 m from settlement_hamlet_4_b125
  A prop hamlet_4: garden at (-499.8, 1426.0) stands loose, 8.5 m from settlement_hamlet_4_b95
  A prop hamlet_4: washing_line at (-492.8, 1442.9) stands loose, 4.0 m from settlement_hamlet_4_b98
  A prop hamlet_4: garden at (-498.8, 1445.8) stands loose, 8.5 m from settlement_hamlet_4_b98
  misses { "street": 318, "taken": 3235, "outline": 127, "door": 6, "wet": 98, "row": 127, "wall_wet": 1 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 127 houses, 11 quarters, ruled by realm, river 102 m, water 999 m, walls 98, wealth 3
  A prop hamlet_5: washing_line at (1249.0, -2524.0) stands loose, 8.9 m from settlement_hamlet_5_b40
  misses { "taken": 2532, "street": 209, "outline": 119, "door": 9, "row": 89 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 66 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 100712 ms
```

**test_quarter_things: 7 rows red, all of harbour_crane and net_loft. test_culture_forms: green.**
- **harbour_crane: the whole upper half is taken away as loose, about 49,570 voxels** (house, wheels, jib, load). By reading, not tried: `_harbour_crane` builds the foot out to x = 24 and z0..z1, and above it (y 34 on) only the rim of the house at x = 26, z0 - 2 and z1 + 2. Nothing joins 24 to 26, so nothing of the house touches its foot. A floor of beams at y = 34 across the whole house would do it.
- **net_loft: 1052 voxels trimmed**; the sheet shows no nets, so it is probably those.
- "nothing in reach", "dark" and "1 plans" are red for both besides.

```
  [FAIL] harbour_crane: the rules know the ground it covers (holds false, with the fault false) (1.5625, 4.25)
  [FAIL] harbour_crane: worked at, lit and kept on eight seeds (holds false, with the fault false) 101: 49570 trimmed, 101: nothing in reach at crane, 101: dark, 202: 49566 trimmed, 202: nothing in reach at crane, 202: dark, 303: 49554 trimmed, 303: nothing in reach at crane, 303: dark, 404: 49591 trimmed, 404: nothing in reach at crane, 404: dark, 505: 49588 trimmed, 505: nothing in reach at crane, 505: dark, 606: 49569 trimmed, 606: nothing in reach at crane, 606: dark, 707: 49560 trimmed, 707: nothing in reach at crane, 707: dark, 808: 49592 trimmed, 808: nothing in reach at crane, 808: dark
  [FAIL] harbour_crane: eight builds, not one (holds false, with the fault false) 1 plans
  [FAIL] net_loft: the rules know the ground it covers (holds false, with the fault false) (2.625, 3.125)
  [FAIL] net_loft: worked at, lit and kept on eight seeds (holds false, with the fault false) 101: 1052 trimmed, 101: nothing in reach at nets, 101: dark, 202: 1052 trimmed, 202: nothing in reach at nets, 202: dark, 303: 1052 trimmed, 303: nothing in reach at nets, 303: dark, 404: 1052 trimmed, 404: nothing in reach at nets, 404: dark, 505: 1052 trimmed, 505: nothing in reach at nets, 505: dark, 606: 1052 trimmed, 606: nothing in reach at nets, 606: dark, 707: 1052 trimmed, 707: nothing in reach at nets, 707: dark, 808: 1052 trimmed, 808: nothing in reach at nets, 808: dark
  [FAIL] net_loft: eight builds, not one (holds false, with the fault false) 1 plans
  [FAIL] all of them are there (holds false, with the fault false) 
```

**test_house_room: green. test_towns_on_river: green,** the whole output:

```
     old_empire 1: city Fenothas, why here: ford; water 102 m, bridge 201 m, 2 ways, land round it [0, 0, 0, 9, 22, 4, 0, 0]
     old_empire 1: town Rosiador, why here: mine; water 1208 m, bridge 1464 m, 2 ways, land round it [2, -1, -4, 2, 7, 20, 44, 20]
     free_cities 1: city Wilowyn, why here: harbour; water 96 m, bridge 192 m, 2 ways, land round it [10, -1, -2, -2, 0, 5, 3, 5]
     free_cities 1: town Fenunmere, why here: shrine; water 2823 m, bridge 3041 m, 2 ways, land round it [15, 15, 3, 2, 5, 22, 10, 12]
     frontier_colonies 1: town Fenothas, why here: ford; water 100 m, bridge 167 m, 2 ways, land round it [7, 0, -1, 2, 0, 2, 3, 4]
     frontier_colonies 1: city Ashilwyn, why here: harbour; water 99 m, bridge 110 m, 2 ways, land round it [11, 17, 1, 0, 0, 10, 2, 4]
     dark_age 1: town Ashilwyn, why here: mill; water 140 m, bridge 442 m, 2 ways, land round it [15, 3, 0, 0, 0, 0, 7, 20]
     dark_age 1: city Wilowyn, why here: harbour; water 85 m, bridge 193 m, 2 ways, land round it [9, 0, -3, 7, 1, 6, 1, 5]
     shattered_provinces 1: city Zanuven, why here: spring; water 1161 m, bridge 1440 m, 2 ways, land round it [0, 0, -1, -2, 0, 0, -2, -1]
     shattered_provinces 1: town Bramilholt, why here: mill; water 135 m, bridge 564 m, 2 ways, land round it [0, 0, -1, -1, 11, 15, 7, 1]
     old_empire 2: town Eviric, why here: mill; water 124 m, bridge 909 m, 2 ways, land round it [27, 21, 10, 0, 0, 0, 0, 18]
     old_empire 2: city Pelluric, why here: ford; water 93 m, bridge 249 m, 2 ways, land round it [15, 19, 11, -1, 3, 8, 4, 3]
     free_cities 2: city Halilmere, why here: shrine; water 889 m, bridge 947 m, 2 ways, land round it [-1, -1, 1, 2, -1, 0, 6, 0]
     free_cities 2: town Caelenmere, why here: mine; water 534 m, bridge 1287 m, 2 ways, land round it [30, 19, 2, -2, -6, -4, 4, 24]
     frontier_colonies 2: town Halilmere, why here: pass; water 1401 m, bridge 1455 m, 2 ways, land round it [2, 2, 5, 6, -4, 0, 8, 19]
     frontier_colonies 2: city Elorthas, why here: harbour; water 82 m, bridge 2696 m, 2 ways, land round it [6, 3, 0, 0, 3, 11, 8, 0]
     dark_age 2: town Elorthas, why here: shrine; water 243 m, bridge 1382 m, 2 ways, land round it [0, 0, 3, 12, 14, 14, 5, 3]
     dark_age 2: city Halilmere, why here: ford; water 84 m, bridge 189 m, 2 ways, land round it [2, 0, -2, 2, 10, 16, 13, 2]
     shattered_provinces 2: town Torilwick, why here: pass; water 1079 m, bridge 1226 m, 2 ways, land round it [0, 7, 8, 1, 2, 0, 11, 7]
     shattered_provinces 2: city Elorthas, why here: ford; water 96 m, bridge 173 m, 2 ways, land round it [6, -1, 0, 2, 13, 11, 3, 6]
     old_empire 3: town Ulobrook, why here: mill; water 131 m, bridge 338 m, 2 ways, land round it [4, -3, -1, 7, 14, 13, 12, 0]
     old_empire 3: city Ulormund, why here: shrine; water 2781 m, bridge 2938 m, 2 ways, land round it [8, 0, -1, 4, 8, 6, 3, 7]
     free_cities 3: town Varunmar, why here: mine; water 273 m, bridge 1006 m, 2 ways, land round it [18, 10, 5, 0, -4, -1, 10, 28]
     free_cities 3: city Fenedor, why here: mill; water 186 m, bridge 207 m, 2 ways, land round it [13, 13, 0, -1, -1, 0, 6, 11]
     frontier_colonies 3: town Moraedor, why here: crossroads; water 1542 m, bridge 1614 m, 3 ways, land round it [8, 2, 2, -1, 0, 8, 12, 19]
     frontier_colonies 3: city Aliwick, why here: harbour; water 84 m, bridge 186 m, 2 ways, land round it [6, 0, -1, 6, 9, 3, 3, 5]
     dark_age 3: city Zanodor, why here: harbour; water 97 m, bridge 203 m, 2 ways, land round it [-3, -1, 12, 14, 15, 5, 0, 5]
     dark_age 3: town Yrestead, why here: mill; water 128 m, bridge 219 m, 2 ways, land round it [15, 1, -1, -1, -1, 0, 10, 15]
     shattered_provinces 3: city Norarwick, why here: mill; water 212 m, bridge 494 m, 2 ways, land round it [0, 3, 8, 16, 14, 8, 4, 0]
     shattered_provinces 3: town Zanodor, why here: harbour; water 97 m, bridge 258 m, 2 ways, land round it [0, 0, 0, 6, 9, 7, 1, 0]
     old_empire 4: town Caelawyn, why here: mine; water 1571 m, bridge 1588 m, 2 ways, land round it [0, 0, -1, -3, 0, 15, 16, 6]
     old_empire 4: city Ashebrook, why here: harbour; water 90 m, bridge 214 m, 2 ways, land round it [4, -1, -1, 4, 11, 7, 3, 2]
     free_cities 4: town Drailbrook, why here: mine; water 1364 m, bridge 1429 m, 2 ways, land round it [1, -1, -4, -3, -1, 18, 23, 12]
     free_cities 4: city Pellaven, why here: ford; water 106 m, bridge 195 m, 2 ways, land round it [4, 0, -1, 3, 3, 2, 3, 2]
     frontier_colonies 4: town Ashebrook, why here: harbour; water 75 m, bridge 232 m, 2 ways, land round it [18, 8, -2, 4, 12, 11, 3, 2]
     frontier_colonies 4: city Belenwick, why here: ford; water 88 m, bridge 226 m, 2 ways, land round it [5, -1, -1, 6, 9, 5, 3, 2]
     dark_age 4: town Wilaethas, why here: mill; water 133 m, bridge 352 m, 2 ways, land round it [0, 0, 0, 12, 13, 13, 6, 0]
     dark_age 4: city Eliador, why here: ford; water 89 m, bridge 191 m, 2 ways, land round it [26, 7, -1, -1, 1, 0, 0, 14]
     shattered_provinces 4: town Bramarmund, why here: crossroads; water 182 m, bridge 280 m, 3 ways, land round it [0, 0, 0, 12, 24, 13, 0, 0]
     shattered_provinces 4: city Ashebrook, why here: harbour; water 90 m, bridge 214 m, 2 ways, land round it [4, -1, -1, 4, 11, 7, 3, 2]
PASS TR1 on water: 65 % of all 40, 85 % of the cities
PASS TR2 8 of 8 fords have their bridge at the town
PASS TR3 each says why it lies there, and it is so
PASS TR5 no two of a journey alike; the commonest reason is that of 25 %
PASS TR6 no road in the river but over its bridge
PASS TR4 number 4 has no such word
PASS TR5 (fault) founded as before is caught  [100 % for one reason]
TOWNS ON THE RIVER: ALL PASS
```

6 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| dump_forms | PASS | 61 | 3.0 | 2 |
| test_culture_forms | PASS | 130 | 3.0 | 2 |
| test_every_script_loads | PASS | 180 | 3.1 | 2 |
| test_house_room | PASS | 810 | 3.1 | 2 |
| test_quarter_things | **red** | 115 | 3.1 | 2 |
| test_towns_on_river | PASS | 934 | 3.9 | 2 |
| zz_plan_dump.part1 | PASS | 150 | 3.2 | 1 |

test_quarter_things:
```
  [FAIL] harbour_crane: the rules know the ground it covers (holds false, with the fault false) (1.5625, 4.25)
  [FAIL] harbour_crane: worked at, lit and kept on eight seeds (holds false, with the fault false) 101: 49570 trimmed, 101: nothing in reach at crane, 101: dark, 202: 49566 trimmed, 202: nothing in reach at crane, 202: dark, 303: 49554 trimmed, 303: nothing in reach at crane, 303: dark, 404: 49591 trimmed, 404: nothing in reach at crane, 404: dark, 505: 49588 trimmed, 505: nothing in reach at cran
  [FAIL] harbour_crane: eight builds, not one (holds false, with the fault false) 1 plans
  [FAIL] net_loft: the rules know the ground it covers (holds false, with the fault false) (2.625, 3.125)
  [FAIL] net_loft: worked at, lit and kept on eight seeds (holds false, with the fault false) 101: 1052 trimmed, 101: nothing in reach at nets, 101: dark, 202: 1052 trimmed, 202: nothing in reach at nets, 202: dark, 303: 1052 trimmed, 303: nothing in reach at nets, 303: dark, 404: 1052 trimmed, 404: nothing in reach at nets, 404: dark, 505: 1052 trimmed, 505: nothing in reach at nets, 505: dark, 6
  [FAIL] net_loft: eight builds, not one (holds false, with the fault false) 1 plans
  [FAIL] all of them are there (holds false, with the fault false) 
```
