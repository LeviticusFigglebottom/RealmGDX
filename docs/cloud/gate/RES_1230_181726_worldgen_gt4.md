# Result 1230_181726_worldgen_gt4 (final)
- branch: claude/prod-worldgen-five-try5; run on b8826b7b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 16

**STOP on b8826b7b64: the data file of the last change is not in the commit.** `RegionPlanner._whys` (region_planner.gd 2002 and on) reads `far.on_river.why` and `far.on_river.told`; data/themes/fantasy/lands/quarter_ground.json on this sha still has the block of before: `off_share, pad_share, gap_m, above_m, bridge_m, head_m, on_m`. So `_whys` breaks off with a SCRIPT ERROR at every plan of number 5, no reason is ever tried, and every town and city ends as "market", away from the river. That holds for whatever lays a country here (plan dump, survey, seat, towns), so no figure on this sha is number 5's own.

GT4 has stopped test_towns_on_river and zz_survey and not begun test_seat_in_reach. With the json pushed, name the new sha and GT4 runs all three at once; the tree is ready to be copied.

The error, whole, and the 14 towns it had printed:
```
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
          at: _whys (res://world/region/region_planner.gd:2002)
old_empire 1: city Fenothas, why here: market; water 1427 m, bridge 1477 m, 3 ways, land round it [3, 4, 0, 0, 0, -2, -2, -1]
old_empire 1: town Rosiador, why here: market; water 2309 m, bridge 2480 m, 2 ways, land round it [1, -1, 0, 1, 0, 0, -2, -4]
free_cities 1: city Wilowyn, why here: market; water 351 m, bridge 1086 m, 3 ways, land round it [15, 1, -2, -3, 0, 0, 5, 8]
free_cities 1: town Fenunmere, why here: market; water 2745 m, bridge 2959 m, 3 ways, land round it [9, 3, -1, 1, 3, 17, 14, 4]
frontier_colonies 1: town Fenothas, why here: market; water 239 m, bridge 688 m, 3 ways, land round it [-1, -2, 7, 20, 24, 26, 16, 0]
frontier_colonies 1: city Ashilwyn, why here: market; water 3196 m, bridge 3347 m, 3 ways, land round it [11, 10, 0, -4, -1, 0, 5, 7]
dark_age 1: town Ashilwyn, why here: market; water 1797 m, bridge 1807 m, 2 ways, land round it [-3, 6, 5, 3, 6, 10, 15, 6]
dark_age 1: city Wilowyn, why here: market; water 2859 m, bridge 3111 m, 3 ways, land round it [11, 1, 0, 0, 0, 2, 0, 6]
shattered_provinces 1: city Zanuven, why here: market; water 1010 m, bridge 1699 m, 3 ways, land round it [-2, 0, 2, 4, 3, -1, -3, -3]
shattered_provinces 1: town Bramilholt, why here: market; water 2125 m, bridge 2507 m, 2 ways, land round it [4, -2, 4, 1, 10, 8, 9, 11]
old_empire 2: town Eviric, why here: market; water 870 m, bridge 1787 m, 3 ways, land round it [-1, 0, 4, 0, -5, -7, -4, 8]
old_empire 2: city Pelluric, why here: market; water 3426 m, bridge 3435 m, 4 ways, land round it [9, 4, 8, 6, 6, 9, 15, 10]
free_cities 2: city Halilmere, why here: market; water 912 m, bridge 975 m, 3 ways, land round it [0, 0, 2, 1, -1, 0, 7, 0]
free_cities 2: town Caelenmere, why here: market; water 827 m, bridge 1572 m, 3 ways, land round it [-3, -1, -1, -7, -6, -2, 5, 5]
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_towns_on_river | - | RED (exit -15) | 453 | 3.2 | 16 | - | b8826b7b |

test_towns_on_river, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'told' on a base object of type 'Dictionary'.
```
