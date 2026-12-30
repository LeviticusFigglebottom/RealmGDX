# Result 1230_191700_worldgen_gt14 (complete, 19:38 UTC, by GT14)
- branch: claude/prod-worldgen-five-try8 @ 94d2d137f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **7 pass, 0 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**GT14: every_script_loads is green (every file of the lane loads), and zz_survey.gd is through whole: the three hot small ones and the twenty.** test_towns_whole and zz_plan_dump are GT11's.

"ruled realm share", the largest first (18 places of 40):
```
SURVEY old_empire:3 Ulormund city pop 2141 why shrine edge 2781 radius 102 bridge 2938 - ruled realm share 1.0
SURVEY free_cities:1 Wilowyn city pop 1558 why harbour edge 96 radius 71 bridge 192 - ruled realm share 1.0
SURVEY free_cities:2 Halilmere city pop 2154 why shrine edge 889 radius 102 bridge 947 - ruled realm share 1.0
SURVEY free_cities:3 Fenedor city pop 2214 why mill edge 226 radius 103 bridge 294 - ruled realm share 1.0
SURVEY free_cities:4 Pellaven city pop 4989 why ford edge 106 radius 91 bridge 195 true ruled realm share 1.0
SURVEY frontier_colonies:3 Moraedor town pop 698 why crossroads edge 1542 radius 81 bridge 1614 - ruled realm share 1.0
SURVEY dark_age:1 Wilowyn city pop 1309 why harbour edge 85 radius 70 bridge 193 - ruled realm share 1.0
SURVEY dark_age:3 Zanodor city pop 1492 why harbour edge 110 radius 71 bridge 199 - ruled realm share 1.0
SURVEY shattered_provinces:1 Bramilholt town pop 1204 why mill edge 135 radius 85 bridge 564 - ruled realm share 1.0
SURVEY shattered_provinces:4 Ashebrook city pop 1971 why harbour edge 104 radius 73 bridge 220 - ruled realm share 1.0
SURVEY dark_age:2 Elorthas town pop 1190 why shrine edge 243 radius 85 bridge 1382 - ruled realm share 0.857
SURVEY frontier_colonies:4 Ashebrook town pop 594 why harbour edge 75 radius 57 bridge 232 - ruled realm share 0.8
SURVEY shattered_provinces:3 Norarwick city pop 4189 why mill edge 223 radius 111 bridge 1193 - ruled realm share 0.8
SURVEY frontier_colonies:1 Fenothas town pop 1507 why ford edge 100 radius 62 bridge 167 true ruled realm share 0.4
SURVEY dark_age:4 Eliador city pop 1416 why ford edge 89 radius 71 bridge 191 true ruled realm share 0.125
SURVEY old_empire:2 Eviric town pop 830 why mill edge 124 radius 82 bridge 909 - ruled realm share 0.031
SURVEY old_empire:4 Ashebrook city pop 2240 why harbour edge 90 radius 74 bridge 214 - ruled realm share 0.031
SURVEY old_empire:1 Fenothas city pop 1808 why ford edge 102 radius 72 bridge 201 true ruled realm share 0.029
```

Every line with SURVEY, raw:
```
SURVEY x:20:5:small:hot stats { "lands_fit": 9, "scraps": 7, "lands_at_odds": 0, "wild_sites": 15, "hamlets": 6, "roads": 91, "bridges": 4, "sites": 39, "biomes": 9 }
SURVEY x:20:2:small:hot stats { "lands_fit": 4, "lands_worn": 9, "hamlets": 4, "roads": 34, "bridges": 2, "sites": 10, "biomes": 4 }
SURVEY x:20:3:small:hot stats { "lands_fit": 4, "lands_worn": 9, "hamlets": 4, "roads": 34, "bridges": 2, "sites": 10, "biomes": 4 }
SURVEY old_empire:1 Fenothas city pop 1808 why ford edge 102 radius 72 bridge 201 true ruled realm share 0.029
SURVEY old_empire:1 Rosiador town pop 559 why mine edge 1208 radius 80 bridge 1464 - ruled - share -
SURVEY old_empire:1 stats { "lands_fit": 14, "biomes_patched": 1, "scraps": 28, "lands_grown": 1, "lands_at_odds": 47, "wild_sites": 12, "hamlets": 16, "roads": 107, "bridges": 6, "sites": 36, "biomes": 12 }
SURVEY   V hamlets: 6 outlying hamlets, wants 3 or 4
SURVEY old_empire:1 done 7 facts
SURVEY old_empire:2 Eviric town pop 830 why mill edge 124 radius 82 bridge 909 - ruled realm share 0.031
SURVEY old_empire:2 Pelluric city pop 1980 why ford edge 93 radius 73 bridge 249 true ruled - share -
SURVEY old_empire:2 stats { "lands_fit": 12, "scraps": 28, "lands_at_odds": 58, "outlying_unplaced": 3, "wild_sites": 16, "hamlets": 39, "roads": 174, "bridges": 5, "sites": 40, "biomes": 11 }
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY old_empire:2 done 15 facts
SURVEY old_empire:3 Ulobrook town pop 700 why mill edge 131 radius 81 bridge 338 - ruled - share -
SURVEY old_empire:3 Ulormund city pop 2141 why shrine edge 2781 radius 102 bridge 2938 - ruled realm share 1.0
SURVEY old_empire:3 stats { "lands_fit": 16, "scraps": 14, "lands_at_odds": 22, "outlying_unplaced": 3, "wild_sites": 14, "hamlets": 35, "roads": 148, "bridges": 8, "sites": 38, "biomes": 12 }
SURVEY   V hamlets: 13 outlying hamlets, wants 3 or 4
SURVEY old_empire:3 done 14 facts
SURVEY old_empire:4 Caelawyn town pop 492 why mine edge 1571 radius 78 bridge 1588 - ruled - share -
SURVEY old_empire:4 Ashebrook city pop 2240 why harbour edge 90 radius 74 bridge 214 - ruled realm share 0.031
SURVEY old_empire:4 stats { "lands_fit": 15, "scraps": 25, "lands_at_odds": 0, "lands_grown": 1, "wild_sites": 16, "hamlets": 18, "roads": 113, "bridges": 5, "sites": 40, "biomes": 12 }
SURVEY   V hamlets: 7 outlying hamlets, wants 3 or 4
SURVEY old_empire:4 done 8 facts
SURVEY free_cities:1 Wilowyn city pop 1558 why harbour edge 96 radius 71 bridge 192 - ruled realm share 1.0
SURVEY free_cities:1 Fenunmere town pop 476 why shrine edge 2823 radius 78 bridge 3041 - ruled - share -
SURVEY free_cities:1 stats { "lands_fit": 9, "scraps": 24, "lands_grown": 2, "lands_at_odds": 0, "wild_sites": 16, "hamlets": 14, "roads": 101, "bridges": 5, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY free_cities:1 done 6 facts
SURVEY free_cities:2 Halilmere city pop 2154 why shrine edge 889 radius 102 bridge 947 - ruled realm share 1.0
SURVEY free_cities:2 Caelenmere town pop 408 why mine edge 534 radius 78 bridge 1287 - ruled - share -
SURVEY free_cities:2 stats { "lands_fit": 10, "scraps": 10, "lands_grown": 1, "lands_at_odds": 593, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 21, "roads": 116, "bridges": 4, "sites": 40, "biomes": 9 }
SURVEY   V hamlets: 7 outlying hamlets, wants 3 or 4
SURVEY free_cities:2 done 8 facts
SURVEY free_cities:3 Varunmar town pop 823 why mine edge 273 radius 82 bridge 1006 - ruled - share -
SURVEY free_cities:3 Fenedor city pop 2214 why mill edge 226 radius 103 bridge 294 - ruled realm share 1.0
SURVEY free_cities:3 stats { "lands_fit": 13, "scraps": 8, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 112, "bridges": 6, "sites": 40, "biomes": 12 }
SURVEY   V hamlets: 6 outlying hamlets, wants 3 or 4
SURVEY free_cities:3 done 7 facts
SURVEY free_cities:4 Drailbrook town pop 600 why mine edge 1364 radius 79 bridge 1429 - ruled - share -
SURVEY free_cities:4 Pellaven city pop 4989 why ford edge 106 radius 91 bridge 195 true ruled realm share 1.0
SURVEY free_cities:4 stats { "lands_fit": 11, "scraps": 40, "lands_grown": 3, "lands_at_odds": 28, "wild_sites": 16, "hamlets": 15, "roads": 105, "bridges": 6, "sites": 40, "biomes": 12 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY free_cities:4 done 6 facts
SURVEY frontier_colonies:1 Fenothas town pop 1507 why ford edge 100 radius 62 bridge 167 true ruled realm share 0.4
SURVEY frontier_colonies:1 Ashilwyn city pop 891 why harbour edge 99 radius 60 bridge 110 - ruled - share -
SURVEY frontier_colonies:1 stats { "far_stands_in": { "city": 216172782113783810 }, "lands_fit": 12, "scraps": 47, "lands_grown": 3, "lands_at_odds": 0, "outlying_unplaced": 3, "wild_sites": 16, "hamlets": 29, "roads": 145, "bridges": 7, "sites": 40, "biomes": 11 }
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:1 done 15 facts
SURVEY frontier_colonies:2 Halilmere town pop 469 why pass edge 1401 radius 78 bridge 1455 - ruled - share -
SURVEY frontier_colonies:2 Elorthas city pop 526 why harbour edge 82 radius 57 bridge 2696 false ruled - share -
SURVEY frontier_colonies:2 RULED hamlet_6 Eviric tier 1 at (380.0, -1660.0) by realm
SURVEY frontier_colonies:2 stats { "far_stands_in": { "city": 216172782113783818 }, "lands_fit": 12, "scraps": 38, "lands_grown": 4, "lands_at_odds": 0, "wild_sites": 11, "hamlets": 26, "roads": 128, "bridges": 3, "sites": 35, "biomes": 11 }
SURVEY   V hamlets: 11 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:2 done 12 facts
SURVEY frontier_colonies:3 Moraedor town pop 698 why crossroads edge 1542 radius 81 bridge 1614 - ruled realm share 1.0
SURVEY frontier_colonies:3 Aliwick city pop 559 why harbour edge 84 radius 57 bridge 186 - ruled - share -
SURVEY frontier_colonies:3 stats { "far_stands_in": { "city": 216172782113783831 }, "lands_fit": 16, "scraps": 37, "lands_grown": 2, "lands_at_odds": 14, "outlying_unplaced": 2, "wild_sites": 16, "hamlets": 35, "roads": 155, "bridges": 4, "sites": 40, "biomes": 12 }
SURVEY   V hamlets: 13 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:3 done 14 facts
SURVEY frontier_colonies:4 Ashebrook town pop 594 why harbour edge 75 radius 57 bridge 232 - ruled realm share 0.8
SURVEY frontier_colonies:4 Belenwick city pop 1992 why ford edge 88 radius 64 bridge 226 true ruled - share -
SURVEY frontier_colonies:4 stats { "far_stands_in": { "city": 216172782113783809 }, "lands_fit": 14, "scraps": 36, "lands_grown": 5, "lands_at_odds": 0, "wild_sites": 16, "hamlets": 26, "roads": 131, "bridges": 6, "sites": 40, "biomes": 12 }
SURVEY   V hamlets: 11 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:4 done 12 facts
SURVEY dark_age:1 Ashilwyn town pop 802 why mill edge 140 radius 82 bridge 442 - ruled - share -
SURVEY dark_age:1 Wilowyn city pop 1309 why harbour edge 85 radius 70 bridge 193 - ruled realm share 1.0
SURVEY dark_age:1 stats { "lands_fit": 8, "overlays": 1, "scraps": 30, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 19, "roads": 119, "bridges": 4, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 9 outlying hamlets, wants 3 or 4
SURVEY dark_age:1 done 10 facts
SURVEY dark_age:2 Elorthas town pop 1190 why shrine edge 243 radius 85 bridge 1382 - ruled realm share 0.857
SURVEY dark_age:2 Halilmere city pop 956 why ford edge 84 radius 60 bridge 189 true ruled - share -
SURVEY dark_age:2 stats { "far_stands_in": { "city": 216172782113783822 }, "lands_fit": 8, "overlays": 1, "scraps": 19, "lands_grown": 1, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 19, "roads": 124, "bridges": 4, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 8 outlying hamlets, wants 3 or 4
SURVEY dark_age:2 done 9 facts
SURVEY dark_age:3 Zanodor city pop 1492 why harbour edge 110 radius 71 bridge 199 - ruled realm share 1.0
SURVEY dark_age:3 Yrestead town pop 441 why mill edge 128 radius 78 bridge 219 - ruled - share -
SURVEY dark_age:3 stats { "lands_fit": 7, "overlays": 2, "scraps": 31, "lands_grown": 1, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 105, "bridges": 7, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY dark_age:3 done 6 facts
SURVEY dark_age:4 Wilaethas town pop 489 why mill edge 133 radius 78 bridge 352 - ruled - share -
SURVEY dark_age:4 Eliador city pop 1416 why ford edge 89 radius 71 bridge 191 true ruled realm share 0.125
SURVEY dark_age:4 stats { "lands_fit": 8, "overlays": 1, "scraps": 46, "lands_grown": 1, "lands_at_odds": 0, "wild_sites": 16, "hamlets": 15, "roads": 111, "bridges": 5, "sites": 40, "biomes": 11 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY dark_age:4 done 6 facts
SURVEY shattered_provinces:1 Zanuven city pop 1392 why spring edge 1161 radius 98 bridge 1440 - ruled - share -
SURVEY shattered_provinces:1 Bramilholt town pop 1204 why mill edge 135 radius 85 bridge 564 - ruled realm share 1.0
SURVEY shattered_provinces:1 stats { "lands_fit": 13, "scraps": 30, "lands_grown": 1, "lands_at_odds": 25, "outlying_unplaced": 1, "wild_sites": 14, "hamlets": 23, "roads": 126, "bridges": 6, "sites": 38, "biomes": 12 }
SURVEY   V hamlets: 9 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:1 done 10 facts
SURVEY shattered_provinces:2 Torilwick town pop 525 why pass edge 1079 radius 79 bridge 1226 - ruled - share -
SURVEY shattered_provinces:2 Elorthas city pop 1287 why ford edge 96 radius 62 bridge 173 true ruled - share -
SURVEY shattered_provinces:2 RULED hamlet_6 Belufell tier 1 at (1940.0, 240.0) by realm
SURVEY shattered_provinces:2 stats { "far_stands_in": { "city": 216172782113783818 }, "lands_fit": 11, "scraps": 27, "lands_at_odds": 28, "outlying_unplaced": 5, "wild_sites": 16, "hamlets": 34, "roads": 162, "bridges": 6, "sites": 40, "biomes": 10 }
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:2 done 15 facts
SURVEY shattered_provinces:3 Norarwick city pop 4189 why mill edge 223 radius 111 bridge 1193 - ruled realm share 0.8
SURVEY shattered_provinces:3 Zanodor town pop 1192 why harbour edge 97 radius 61 bridge 1934 - ruled - share -
SURVEY shattered_provinces:3 stats { "lands_fit": 15, "scraps": 29, "lands_grown": 3, "lands_at_odds": 61, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 115, "bridges": 3, "sites": 40, "biomes": 12 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:3 done 6 facts
SURVEY shattered_provinces:4 Bramarmund town pop 510 why crossroads edge 182 radius 78 bridge 280 - ruled - share -
SURVEY shattered_provinces:4 Ashebrook city pop 1971 why harbour edge 104 radius 73 bridge 220 - ruled realm share 1.0
SURVEY shattered_provinces:4 stats { "lands_fit": 14, "scraps": 41, "lands_grown": 3, "lands_at_odds": 75, "wild_sites": 15, "hamlets": 18, "roads": 130, "bridges": 4, "sites": 39, "biomes": 12 }
SURVEY   V hamlets: 8 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:4 done 9 facts
```

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_every_script_loads | 94d2d137 | pass | 0 | 174 | 3098 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (x:20 small hot) | 94d2d137 | pass | 0 | 56 | 3219 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (old_empire 1 to 4) | 94d2d137 | pass | 0 | 174 | 3312 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (frontier_colonies 1 to 4) | 94d2d137 | pass | 0 | 160 | 3276 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (free_cities 1 to 4) | 94d2d137 | pass | 0 | 208 | 3283 | 0 | 0 | 1 |
| world/settlement/tools/zz_survey.gd (dark_age 1 to 4) | 94d2d137 | pass | 0 | 220 | 3308 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (shattered_provinces 1 to 4) | 94d2d137 | pass | 0 | 178 | 3319 | 0 | 0 | 2 |
