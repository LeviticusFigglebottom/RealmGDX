# Result 1230_183535_worldgen_gt4 (final)
- branch: claude/prod-worldgen-five-try6; run on 3791fd3b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**GT4 has zz_survey.gd (the four journeys), test_towns_on_river and test_seat_in_reach.** The data is there this time: no SCRIPT ERROR in any of the three, and the reasons differ.

- **test_seat_in_reach: green,** six journeys and number 4 (777 s). Whole at the bottom.
- **test_towns_on_river: two rows red, both by one town** (the planted "founded as before" was still running when this was written; all forty lines are here):
  - **TR2, 2 of 3 fords have their bridge:** the third is Elorthas of frontier_colonies 2, water 82 m, nearest bridge 2696 m, the same as in the survey.
  - **TR5, the commonest reason is that of 35 %, asked is 34 at most:** harbour 14 of 40; one harbour fewer (13, 32.5 %) and it is green. No two of a journey are alike. Of the cities it is 12 of 20. Counts: harbour 14, spring 7, mill 7, pass 6, shrine 3, ford 3.
  - TR1, TR3, TR4 and TR6 green; 60 % of all and 85 % of the cities are on water.

**zz_survey of four: 0 SCRIPT ERROR, whole below.**

- **The wet road is gone:** dark_age:3 has no road in the water any more (108 roads, 7 bridges).
- **Elorthas (frontier_colonies:2) is founded on a ford that has no bridge:** "why ford", river 82 m off, the nearest bridge 2696 m ("false"). The other ford, Elorthas in shattered_provinces:2, has its bridge at 165 m.
- Reasons given: pass and ford, pass and ford, harbour and mill; number 4 (dark_age:3:4) gives none, as it should.
- The realm is ruled from a hamlet in frontier_colonies:2 (Eviric) and shattered_provinces:2 (Belufell), as before.

```
SURVEY frontier_colonies:2 Halilmere town pop 469 why pass edge 1401 radius 78 bridge 1451 - ruled -
SURVEY frontier_colonies:2 Elorthas city pop 526 why ford edge 82 radius 57 bridge 2696 false ruled -
SURVEY frontier_colonies:2 RULED hamlet_6 Eviric tier 1 at (380.0, -1660.0) by realm
SURVEY frontier_colonies:2 stats { "far_stands_in": { "city": 216172782113783818 }, "lands_fit": 12, "scraps": 38, "lands_grown": 4, "lands_at_odds": 0, "wild_sites": 11, "hamlets": 26, "roads": 128, "bridges": 3, "sites": 35, "biomes": 11 }
SURVEY   V hamlets: 11 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:2 done 12 facts
SURVEY shattered_provinces:2 Torilwick town pop 525 why pass edge 1079 radius 79 bridge 1226 - ruled -
SURVEY shattered_provinces:2 Elorthas city pop 1287 why ford edge 96 radius 62 bridge 165 true ruled -
SURVEY shattered_provinces:2 RULED hamlet_6 Belufell tier 1 at (1940.0, 240.0) by realm
SURVEY shattered_provinces:2 stats { "far_stands_in": { "city": 216172782113783818 }, "lands_fit": 11, "scraps": 27, "lands_at_odds": 28, "outlying_unplaced": 5, "wild_sites": 16, "hamlets": 34, "roads": 161, "bridges": 5, "sites": 40, "biomes": 10 }
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:2 done 15 facts
SURVEY dark_age:3 Zanodor city pop 1492 why harbour edge 97 radius 71 bridge 152 - ruled realm
SURVEY dark_age:3 Yrestead town pop 441 why mill edge 128 radius 78 bridge 219 - ruled -
SURVEY dark_age:3 stats { "lands_fit": 7, "overlays": 2, "scraps": 31, "lands_grown": 1, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 108, "bridges": 7, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY dark_age:3 done 6 facts
SURVEY dark_age:3:4 Zanodor city pop 1492 why - edge 877 radius 99 bridge 1034 - ruled -
SURVEY dark_age:3:4 Yrestead town pop 441 why - edge 2582 radius 78 bridge 3293 - ruled -
SURVEY dark_age:3:4 stats { "lands_fit": 7, "overlays": 2, "scraps": 31, "lands_grown": 1, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 106, "bridges": 5, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY dark_age:3:4 done 6 facts
```

test_towns_on_river, so far:
```
     old_empire 1: city Fenothas, why here: harbour; water 102 m, bridge 121 m, 3 ways, land round it [0, 0, 0, 9, 22, 4, 0, 0]
     old_empire 1: town Rosiador, why here: shrine; water 2351 m, bridge 2529 m, 3 ways, land round it [7, -1, 0, 3, 1, 1, 0, -2]
     free_cities 1: city Wilowyn, why here: harbour; water 96 m, bridge 184 m, 2 ways, land round it [10, -1, -2, -2, 0, 5, 3, 5]
     free_cities 1: town Fenunmere, why here: shrine; water 2823 m, bridge 3041 m, 3 ways, land round it [15, 15, 3, 2, 5, 22, 10, 12]
     frontier_colonies 1: town Fenothas, why here: mill; water 139 m, bridge 665 m, 3 ways, land round it [0, 0, 6, 18, 20, 19, 8, 2]
     frontier_colonies 1: city Ashilwyn, why here: spring; water 2699 m, bridge 2719 m, 3 ways, land round it [-4, -3, -4, -5, -4, -3, -3, -2]
     dark_age 1: town Ashilwyn, why here: mill; water 140 m, bridge 442 m, 3 ways, land round it [15, 3, 0, 0, 0, 0, 7, 20]
     dark_age 1: city Wilowyn, why here: spring; water 2327 m, bridge 3037 m, 3 ways, land round it [-1, -2, -4, -4, -2, 0, 0, 0]
     shattered_provinces 1: city Zanuven, why here: harbour; water 88 m, bridge 269 m, 2 ways, land round it [18, 15, 0, -1, 1, 15, 3, 2]
     shattered_provinces 1: town Bramilholt, why here: shrine; water 1991 m, bridge 2400 m, 3 ways, land round it [4, 12, 15, 9, 2, 6, 6, 16]
     old_empire 2: town Eviric, why here: pass; water 1519 m, bridge 1841 m, 2 ways, land round it [17, 7, 0, 12, 16, 7, -2, 13]
     old_empire 2: city Pelluric, why here: harbour; water 93 m, bridge 249 m, 3 ways, land round it [15, 19, 11, -1, 3, 8, 4, 3]
     free_cities 2: city Halilmere, why here: harbour; water 89 m, bridge 153 m, 2 ways, land round it [0, -1, -1, 1, 23, 20, 4, 0]
     free_cities 2: town Caelenmere, why here: mill; water 120 m, bridge 131 m, 2 ways, land round it [19, 8, -2, 3, -1, 0, 6, 14]
     frontier_colonies 2: town Halilmere, why here: pass; water 1401 m, bridge 1451 m, 2 ways, land round it [2, 2, 5, 6, -4, 0, 8, 19]
     frontier_colonies 2: city Elorthas, why here: ford; water 82 m, bridge 2696 m, 3 ways, land round it [6, 3, 0, 0, 3, 11, 8, 0]
     dark_age 2: town Elorthas, why here: harbour; water 94 m, bridge 1261 m, 2 ways, land round it [4, -2, -2, 3, 1, 8, 3, 1]
     dark_age 2: city Halilmere, why here: ford; water 84 m, bridge 157 m, 2 ways, land round it [2, 0, -2, 2, 10, 16, 13, 2]
     shattered_provinces 2: town Torilwick, why here: pass; water 1079 m, bridge 1226 m, 3 ways, land round it [0, 7, 8, 1, 2, 0, 11, 7]
     shattered_provinces 2: city Elorthas, why here: ford; water 96 m, bridge 165 m, 2 ways, land round it [6, -1, 0, 2, 13, 11, 3, 6]
     old_empire 3: town Ulobrook, why here: pass; water 1286 m, bridge 1655 m, 2 ways, land round it [6, 11, 2, -1, 0, 8, 8, 0]
     old_empire 3: city Ulormund, why here: mill; water 202 m, bridge 207 m, 2 ways, land round it [-1, 0, 13, 23, 19, 17, 0, 0]
     free_cities 3: town Varunmar, why here: pass; water 1210 m, bridge 1250 m, 2 ways, land round it [5, 12, 4, -1, 0, 8, 5, -1]
     free_cities 3: city Fenedor, why here: mill; water 186 m, bridge 250 m, 2 ways, land round it [13, 13, 0, -1, -1, 0, 6, 11]
     frontier_colonies 3: town Moraedor, why here: pass; water 1195 m, bridge 1332 m, 3 ways, land round it [0, 3, 9, 4, 2, 4, 11, 6]
     frontier_colonies 3: city Aliwick, why here: harbour; water 84 m, bridge 163 m, 2 ways, land round it [6, 0, -1, 6, 9, 3, 3, 5]
     dark_age 3: city Zanodor, why here: harbour; water 97 m, bridge 152 m, 2 ways, land round it [-3, -1, 12, 14, 15, 5, 0, 5]
     dark_age 3: town Yrestead, why here: mill; water 128 m, bridge 219 m, 3 ways, land round it [15, 1, -1, -1, -1, 0, 10, 15]
     shattered_provinces 3: city Norarwick, why here: harbour; water 112 m, bridge 117 m, 3 ways, land round it [0, 0, 2, 8, 8, 1, 2, 3]
     shattered_provinces 3: town Zanodor, why here: mill; water 129 m, bridge 140 m, 3 ways, land round it [0, 0, 0, 1, 16, 6, 1, 2]
     old_empire 4: town Caelawyn, why here: spring; water 1224 m, bridge 1501 m, 3 ways, land round it [-4, -4, -3, -4, -4, -1, 0, -2]
     old_empire 4: city Ashebrook, why here: harbour; water 90 m, bridge 146 m, 2 ways, land round it [4, -1, -1, 4, 11, 7, 3, 2]
     free_cities 4: town Drailbrook, why here: spring; water 1081 m, bridge 1255 m, 2 ways, land round it [-4, -5, -4, -4, -4, -1, 1, -1]
     free_cities 4: city Pellaven, why here: harbour; water 106 m, bridge 263 m, 2 ways, land round it [4, 0, -1, 3, 3, 2, 3, 2]
     frontier_colonies 4: town Ashebrook, why here: harbour; water 75 m, bridge 82 m, 2 ways, land round it [18, 8, -2, 4, 12, 11, 3, 2]
     frontier_colonies 4: city Belenwick, why here: spring; water 2284 m, bridge 2578 m, 3 ways, land round it [-1, -1, -1, -1, -2, 0, -2, -1]
     dark_age 4: town Wilaethas, why here: spring; water 953 m, bridge 1007 m, 2 ways, land round it [-5, -6, -6, -4, -1, 0, -1, -3]
     dark_age 4: city Eliador, why here: harbour; water 89 m, bridge 121 m, 2 ways, land round it [26, 7, -1, -1, 1, 0, 0, 14]
     shattered_provinces 4: town Bramarmund, why here: spring; water 301 m, bridge 584 m, 3 ways, land round it [-4, -5, 1, 16, 22, 17, -4, -4]
     shattered_provinces 4: city Ashebrook, why here: harbour; water 90 m, bridge 146 m, 2 ways, land round it [4, -1, -1, 4, 11, 7, 3, 2]
PASS TR1 on water: 60 % of all 40, 85 % of the cities
FAIL TR2 2 of 3 fords have their bridge at the town
PASS TR3 each says why it lies there, and it is so
FAIL TR5 no two of a journey alike; the commonest reason is that of 35 %
PASS TR6 no road in the river but over its bridge
PASS TR4 number 4 has no such word
```

test_seat_in_reach, whole:
```
PASS SR1 5 countries on paper have their seat where it should be
PASS SR1 (fault) rows that say nothing of rulers have no capital in them  [governor 2]
     old_empire 1: Fenothas, city of the clanfolk, 1500 m off, ruled by a realm; seat (56.0, 62.0); misses { "taken": 3521, "street": 313, "door": 10, "wet": 93, "outline": 150, "row": 86, "wall_wet": 1 }
     old_empire 2: Eviric, town of the clanfolk, 1793 m off, ruled by a realm; seat (34.0, 30.0); misses { "compound_temple_close": 1, "taken": 3261, "street": 342, "door": 3, "outline": 209, "row": 88, "wall_road": 1 }
     frontier_colonies 1: Fenothas, town of the clanfolk, 1568 m off, ruled by a realm; seat (30.0, 34.0); misses { "compound_temple_close": 1, "taken": 2125, "street": 238, "outline": 145, "door": 3, "row": 14 }
     frontier_colonies 2: Eviric, village of the clanfolk, 1703 m off, ruled by a realm; seat (34.0, 36.0); misses { "taken": 10031, "street": 355, "acre": 62 }
     dark_age 1: Wilowyn, city of the hearthfolk, 2977 m off, ruled by a realm; seat (44.0, 50.0); misses { "street": 301, "taken": 3049, "door": 9, "outline": 38, "relief": 49, "row": 134 }
     dark_age 2: Elorthas, town of the hearthfolk, 1686 m off, ruled by a realm; seat (34.0, 32.0); misses { "taken": 2764, "street": 260, "outline": 182, "door": 5, "wet": 55, "row": 42 }
PASS SR2 6 journeys have a place in reach from which a realm is ruled, and its seat stands
PASS SR3 number 4 says of none of its 14 places who rules it
SUMMARY test_seat_in_reach: PASS
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_survey of four | frontier_colonies:2 shattered_provinces:2 dark_age:3 dark_age:3:4 | PASS | 260 | 3.2 | 0 | - | 3791fd3b |
| test_seat_in_reach | - | PASS | 777 | 3.3 | 0 | - | 3791fd3b |
| test_towns_on_river | - | RED (exit 1) | 1200 | 3.9 | 0 | - | 3791fd3b |

test_towns_on_river, the failing lines:
```
FAIL TR2 2 of 3 fords have their bridge at the town
FAIL TR5 no two of a journey alike; the commonest reason is that of 35 %
```
