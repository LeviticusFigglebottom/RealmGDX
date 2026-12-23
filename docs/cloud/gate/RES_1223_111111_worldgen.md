# Result 1223_111111_worldgen (part, 11 to come, 11:16 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 9d396fd33; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_seeds_40_tiny | **red** | 217 | - | 4 |

test_region_lands_seeds_40_tiny:
```
FAIL every land that needs no coast comes somewhere; never: ["lakeland"]
FAIL cold: lakeland in 0 of 12 worlds with a wet side
FAIL temperate: a fen in 4 of 21 worlds with a wet side
FAIL temperate: lakeland in 0 of 21 worlds with a wet side
FAIL a strange land is a place in its country: 0.68 of it at most (crystal_barrens in tiny frozen seed 8)
SUMMARY 5 FAILED (200 worlds)
```

test_region_lands_seeds_40_tiny, all L, T, W, Q and S lines:
```
L tiny    frozen    lands 4 to 6, mean 4.7; 3 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (690 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3 }
L tiny    cold      lands 5 to 8, mean 6.5; 18 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow"] (716 ms a world)
L         { "crystal_barrens": 26, "fen": 6, "glacier": 40, "pine_upland": 30, "taiga": 40, "temperate_meadow": 40, "tundra": 39, "birch_hills": 26, "alpine": 6, "highland_moor": 2, "necropolis_plain": 3, "skyshard_reach": 3 }
L tiny    temperate lands 6 to 8, mean 6.6; 40 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (738 ms a world)
L         { "deepwood": 10, "fungal_forest": 6, "highland_moor": 28, "karst": 19, "pine_upland": 31, "temperate_meadow": 40, "witchwood": 12, "fen": 4, "birch_hills": 29, "mixed_forest": 21, "steppe": 17, "taiga": 6, "blossom_vale": 8, "crystal_barrens": 6, "necropolis_plain": 7, "ashlands": 6, "alpine": 2, "badlands": 4, "chalk_downs": 6, "skyshard_reach": 3 }
L tiny    warm      lands 6 to 8, mean 6.8; 37 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (651 ms a world)
L         { "blossom_vale": 9, "crystal_barrens": 9, "fungal_forest": 13, "karst": 39, "laurel_forest": 16, "olive_terraces": 35, "temperate_meadow": 40, "deepwood": 3, "jungle": 1, "necropolis_plain": 9, "badlands": 14, "savanna": 24, "steppe": 23, "oasis": 6, "obsidian_fields": 3, "redrock_canyon": 6, "ashlands": 10, "cactus_scrub": 7, "skyshard_reach": 3, "chalk_downs": 1 }
L tiny    hot       lands 4 to 9, mean 6.7; 36 different sets in 40; smallest whole piece 0.11 km2; in every one: ["savanna", "temperate_meadow"] (726 ms a world)
L         { "ashlands": 8, "jungle": 16, "karst": 28, "laurel_forest": 9, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 16, "cactus_scrub": 28, "desert_dunes": 18, "redrock_canyon": 22, "badlands": 9, "crystal_barrens": 7, "olive_terraces": 9, "oasis": 13, "skyshard_reach": 3 }
T alpine             frozen 0  cold 6  temperate 2  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 6  warm 10  hot 8
T badlands           frozen 0  cold 0  temperate 4  warm 14  hot 9
T birch_hills        frozen 0  cold 26  temperate 29  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 8  warm 9  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 7  hot 28
T chalk_downs        frozen 0  cold 0  temperate 6  warm 1  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 6  warm 9  hot 7
T deepwood           frozen 0  cold 0  temperate 10  warm 3  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 18
T fen                frozen 0  cold 6  temperate 4  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 6  warm 13  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 2  temperate 28  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 1  hot 16
T karst              frozen 0  cold 0  temperate 19  warm 39  hot 28
T lakeland           frozen 0  cold 0  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 16  hot 9
T mixed_forest       frozen 0  cold 0  temperate 21  warm 0  hot 0
T necropolis_plain   frozen 0  cold 3  temperate 7  warm 9  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 3  hot 16
T olive_terraces     frozen 0  cold 0  temperate 0  warm 35  hot 9
T pine_upland        frozen 0  cold 30  temperate 31  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 6  hot 22
T savanna            frozen 0  cold 0  temperate 0  warm 24  hot 40
T steppe             frozen 0  cold 0  temperate 17  warm 23  hot 0
T taiga              frozen 40  cold 40  temperate 6  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 39  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 12  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [10, 0, 0], "cold": [12, 6, 0], "temperate": [21, 4, 0], "warm": [12, 0, 0], "hot": [6, 0, 0] }
```
