# Result 1223_113049_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-home @ cc6e53607; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

By the lane's word (1223_113753) only the three test_region_lands runs, test_region_sites and data_tools are run here; the rest goes to the newer 77091d61.

**Closed: 83245ec2 (1223_123238 and 1223_123244) contains this commit and repeats these suites; test_region_sites runs there too.** Medium, 40 seeds, on cc6e5360, five red rows: frozen 3 lands in some seeds (4 wanted) and hot 4 (5 wanted); smallest whole piece 0.07 km2 (badlands, hot, seed 12); a strange land with 0.25 of its country (crystal_barrens, temperate, seed 5; 0.22 allowed); one land over half a country, 0.56 (tundra, frozen, seed 22).

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_seeds_40_sizes_medium | **red** | 158 | 1.9 | 3 |

test_region_lands_seeds_40_sizes_medium:
```
FAIL medium frozen: 3 lands and more, 4.0 on the mean (4 and 4 wanted)
FAIL medium hot: 4 lands and more, 7.8 on the mean (5 and 7 wanted)
FAIL the smallest land's whole piece is 0.07 km2 (badlands in medium hot seed 12)
FAIL a strange land is a place in its country: 0.25 of it at most (crystal_barrens in medium temperate seed 5)
FAIL no land takes half a country of five lands and more: 0.56 (tundra in medium frozen seed 22)
SUMMARY 5 FAILED (200 worlds)
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (376 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }
L medium  cold      lands 6 to 9, mean 8.1; 17 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (516 ms a world)
L         { "alpine": 39, "birch_hills": 38, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 30, "pine_upland": 39, "taiga": 40, "tundra": 40, "lakeland": 9, "necropolis_plain": 8, "skyshard_reach": 3 }
L medium  temperate lands 7 to 10, mean 8.6; 39 different sets in 40; smallest whole piece 0.12 km2; in every one: ["temperate_meadow"] (723 ms a world)
L         { "alpine": 14, "deepwood": 13, "fen": 7, "fungal_forest": 12, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 36, "birch_hills": 30, "steppe": 23, "blossom_vale": 14, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 8, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }
L medium  warm      lands 7 to 11, mean 8.7; 37 different sets in 40; smallest whole piece 0.10 km2; in every one: ["karst", "olive_terraces"] (632 ms a world)
L         { "ashlands": 19, "blossom_vale": 18, "deepwood": 7, "fungal_forest": 23, "jungle": 6, "karst": 40, "laurel_forest": 36, "mixed_forest": 4, "olive_terraces": 40, "badlands": 18, "cactus_scrub": 10, "chalk_downs": 16, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }
L medium  hot       lands 4 to 10, mean 7.8; 37 different sets in 40; smallest whole piece 0.07 km2; in every one: ["savanna"] (606 ms a world)
L         { "ashlands": 13, "cactus_scrub": 35, "jungle": 20, "karst": 36, "laurel_forest": 20, "olive_terraces": 35, "savanna": 40, "obsidian_fields": 15, "badlands": 22, "desert_dunes": 23, "redrock_canyon": 31, "oasis": 13, "crystal_barrens": 7, "skyshard_reach": 3 }
T alpine             frozen 13  cold 39  temperate 14  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 19  hot 13
T badlands           frozen 0  cold 0  temperate 4  warm 18  hot 22
T birch_hills        frozen 0  cold 38  temperate 30  warm 1  hot 0
T blossom_vale       frozen 0  cold 0  temperate 14  warm 18  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 10  hot 35
T chalk_downs        frozen 0  cold 0  temperate 11  warm 16  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 4  warm 6  hot 7
T deepwood           frozen 0  cold 0  temperate 13  warm 7  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 23
T fen                frozen 0  cold 10  temperate 7  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 12  warm 23  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 30  temperate 35  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 6  hot 20
T karst              frozen 0  cold 0  temperate 28  warm 40  hot 36
T lakeland           frozen 0  cold 9  temperate 8  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 36  hot 20
T mixed_forest       frozen 0  cold 0  temperate 24  warm 4  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 12  warm 6  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 4  hot 15
T olive_terraces     frozen 0  cold 0  temperate 0  warm 40  hot 35
T pine_upland        frozen 0  cold 39  temperate 36  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 18  hot 31
T savanna            frozen 0  cold 0  temperate 0  warm 34  hot 40
T steppe             frozen 0  cold 0  temperate 23  warm 33  hot 0
T taiga              frozen 40  cold 40  temperate 8  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 40  warm 0  hot 0
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 9  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [12, 0, 0], "cold": [16, 8, 6], "temperate": [24, 7, 6], "warm": [16, 0, 0], "hot": [7, 0, 0] }
```
