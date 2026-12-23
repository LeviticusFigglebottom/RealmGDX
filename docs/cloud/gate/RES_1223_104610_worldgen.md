# Result 1223_104610_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 323921807; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Against 8fc3b4b5 (103640): red rows medium 4 (was 7), huge 2 (was 5), tiny 1. Every land that needs no coast now comes somewhere, in each of the three sizes.** Means in medium: frozen 3.6 lands, cold 5.9, temperate 8.5, warm 8.5, hot 8.0; in huge 3.7, 6.5, 11.1, 11.1, 10.4.
**Left:** frozen worlds hold 3 lands in some seeds (4 wanted), with only 2 to 3 sets in 40; medium cold 4 (5 wanted); medium hot 5 (7 wanted) and tiny hot 4 (5 wanted); the smallest whole piece is 0.05 km2 in medium (pine_upland, temperate, seed 10) and in huge (glacier, cold, seed 30).
The test's bars were changed in the same commit: for frozen and cold worlds two different sets are now enough (5 of 40 before), which turns the frozen "worlds differ" rows green by itself (2 sets in tiny and medium, 3 in huge); the cold ones (7 to 13 sets) would pass by the old bar too; in tiny and small the smallest piece may be 0.06 km2 (0.1 before). By the old bars tiny would be red there (0.07) too.

0 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_seeds_40_huge | **red** | 240 | - | 4 |
| test_region_lands_seeds_40_medium | **red** | 240 | - | 4 |
| test_region_lands_seeds_40_tiny | **red** | 188 | - | 4 |

test_region_lands_seeds_40_huge:
```
FAIL huge frozen: 3 lands and more (4 wanted)
FAIL the smallest land's whole piece is 0.05 km2 (glacier in huge cold seed 30)
SUMMARY 2 FAILED (200 worlds)
```

test_region_lands_seeds_40_medium:
```
FAIL medium frozen: 3 lands and more (4 wanted)
FAIL medium cold: 4 lands and more (5 wanted)
FAIL medium hot: 5 lands and more (7 wanted)
FAIL the smallest land's whole piece is 0.05 km2 (pine_upland in medium temperate seed 10)
SUMMARY 4 FAILED (200 worlds)
```

test_region_lands_seeds_40_tiny:
```
FAIL tiny hot: 4 lands and more (5 wanted)
SUMMARY 1 FAILED (200 worlds)
```

test_region_lands_seeds_40_huge, all L, T, W, Q and S lines:
```
L huge    frozen    lands 3 to 5, mean 3.7; 3 different sets in 40; smallest whole piece 0.08 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (523 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3 }
L huge    cold      lands 5 to 10, mean 6.5; 13 different sets in 40; smallest whole piece 0.05 km2; in every one: ["alpine", "glacier", "taiga", "temperate_meadow", "tundra"] (685 ms a world)
L         { "alpine": 40, "crystal_barrens": 26, "glacier": 40, "lakeland": 13, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "fen": 3, "necropolis_plain": 9, "pine_upland": 7, "skyshard_reach": 3 }
L huge    temperate lands 11 to 12, mean 11.1; 36 different sets in 40; smallest whole piece 0.09 km2; in every one: ["alpine", "pine_upland", "temperate_meadow"] (1206 ms a world)
L         { "alpine": 40, "blossom_vale": 19, "deepwood": 24, "fungal_forest": 28, "highland_moor": 39, "karst": 36, "mixed_forest": 26, "necropolis_plain": 12, "pine_upland": 40, "taiga": 37, "temperate_meadow": 40, "steppe": 29, "badlands": 9, "ashlands": 10, "birch_hills": 23, "crystal_barrens": 10, "chalk_downs": 13, "obsidian_fields": 1, "redrock_canyon": 2, "skyshard_reach": 3, "witchwood": 2 }
L huge    warm      lands 11 to 12, mean 11.1; 38 different sets in 40; smallest whole piece 0.10 km2; in every one: ["karst", "temperate_meadow"] (1060 ms a world)
L         { "ashlands": 15, "deepwood": 5, "fungal_forest": 23, "highland_moor": 24, "jungle": 9, "karst": 40, "laurel_forest": 32, "olive_terraces": 32, "pine_upland": 36, "steppe": 33, "temperate_meadow": 40, "blossom_vale": 9, "obsidian_fields": 8, "savanna": 35, "badlands": 25, "cactus_scrub": 14, "desert_dunes": 8, "crystal_barrens": 12, "redrock_canyon": 27, "chalk_downs": 6, "birch_hills": 3, "skyshard_reach": 3, "mixed_forest": 2, "alpine": 2 }
L huge    hot       lands 8 to 12, mean 10.4; 23 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "redrock_canyon", "savanna", "temperate_meadow"] (1097 ms a world)
L         { "ashlands": 11, "fungal_forest": 5, "jungle": 34, "karst": 40, "laurel_forest": 35, "olive_terraces": 38, "redrock_canyon": 40, "savanna": 40, "temperate_meadow": 40, "badlands": 31, "cactus_scrub": 39, "crystal_barrens": 14, "desert_dunes": 34, "obsidian_fields": 10, "skyshard_reach": 3, "steppe": 2 }
T alpine             frozen 0  cold 40  temperate 40  warm 2  hot 0
T ashlands           frozen 0  cold 0  temperate 10  warm 15  hot 11
T badlands           frozen 0  cold 0  temperate 9  warm 25  hot 31
T birch_hills        frozen 0  cold 0  temperate 23  warm 3  hot 0
T blossom_vale       frozen 0  cold 0  temperate 19  warm 9  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 14  hot 39
T chalk_downs        frozen 0  cold 0  temperate 13  warm 6  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 10  warm 12  hot 14
T deepwood           frozen 0  cold 0  temperate 24  warm 5  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 8  hot 34
T fen                frozen 0  cold 3  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 28  warm 23  hot 5
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 39  warm 24  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 9  hot 34
T karst              frozen 0  cold 0  temperate 36  warm 40  hot 40
T lakeland           frozen 0  cold 13  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 32  hot 35
T mixed_forest       frozen 0  cold 0  temperate 26  warm 2  hot 0
T necropolis_plain   frozen 0  cold 9  temperate 12  warm 0  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 1  warm 8  hot 10
T olive_terraces     frozen 0  cold 0  temperate 0  warm 32  hot 38
T pine_upland        frozen 0  cold 7  temperate 40  warm 36  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 2  warm 27  hot 40
T savanna            frozen 0  cold 0  temperate 0  warm 35  hot 40
T steppe             frozen 0  cold 0  temperate 29  warm 33  hot 2
T taiga              frozen 0  cold 40  temperate 37  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 2  warm 0  hot 0
```

test_region_lands_seeds_40_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 4, mean 3.6; 2 different sets in 40; smallest whole piece 0.09 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (632 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "temperate_meadow": 40, "tundra": 40 }
L medium  cold      lands 4 to 8, mean 5.9; 12 different sets in 40; smallest whole piece 0.09 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (896 ms a world)
L         { "alpine": 29, "crystal_barrens": 26, "fen": 3, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "lakeland": 10, "necropolis_plain": 8 }
L medium  temperate lands 7 to 9, mean 8.5; 38 different sets in 40; smallest whole piece 0.05 km2; in every one: ["temperate_meadow"] (922 ms a world)
L         { "alpine": 15, "deepwood": 13, "fungal_forest": 14, "highland_moor": 35, "karst": 30, "mixed_forest": 29, "pine_upland": 39, "temperate_meadow": 40, "witchwood": 10, "birch_hills": 28, "steppe": 24, "taiga": 20, "blossom_vale": 8, "chalk_downs": 8, "crystal_barrens": 5, "necropolis_plain": 10, "ashlands": 9, "badlands": 4 }
L medium  warm      lands 8 to 9, mean 8.5; 37 different sets in 40; smallest whole piece 0.08 km2; in every one: ["karst", "temperate_meadow"] (890 ms a world)
L         { "blossom_vale": 15, "crystal_barrens": 9, "deepwood": 5, "fungal_forest": 21, "jungle": 4, "karst": 40, "laurel_forest": 28, "olive_terraces": 38, "temperate_meadow": 40, "ashlands": 17, "badlands": 17, "chalk_downs": 9, "redrock_canyon": 17, "savanna": 32, "steppe": 31, "necropolis_plain": 3, "obsidian_fields": 6, "cactus_scrub": 7, "mixed_forest": 2 }
L medium  hot       lands 5 to 9, mean 8.0; 33 different sets in 40; smallest whole piece 0.07 km2; in every one: ["savanna", "temperate_meadow"] (897 ms a world)
L         { "ashlands": 10, "jungle": 19, "karst": 34, "laurel_forest": 17, "olive_terraces": 34, "savanna": 40, "temperate_meadow": 40, "crystal_barrens": 9, "badlands": 21, "cactus_scrub": 32, "desert_dunes": 21, "redrock_canyon": 27, "obsidian_fields": 16 }
T alpine             frozen 0  cold 29  temperate 15  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 17  hot 10
T badlands           frozen 0  cold 0  temperate 4  warm 17  hot 21
T birch_hills        frozen 0  cold 0  temperate 28  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 8  warm 15  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 7  hot 32
T chalk_downs        frozen 0  cold 0  temperate 8  warm 9  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 5  warm 9  hot 9
T deepwood           frozen 0  cold 0  temperate 13  warm 5  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 21
T fen                frozen 0  cold 3  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 14  warm 21  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 35  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 4  hot 19
T karst              frozen 0  cold 0  temperate 30  warm 40  hot 34
T lakeland           frozen 0  cold 10  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 28  hot 17
T mixed_forest       frozen 0  cold 0  temperate 29  warm 2  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 10  warm 3  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 6  hot 16
T olive_terraces     frozen 0  cold 0  temperate 0  warm 38  hot 34
T pine_upland        frozen 0  cold 0  temperate 39  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 17  hot 27
T savanna            frozen 0  cold 0  temperate 0  warm 32  hot 40
T steppe             frozen 0  cold 0  temperate 24  warm 31  hot 0
T taiga              frozen 0  cold 40  temperate 20  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 10  warm 0  hot 0
```

test_region_lands_seeds_40_tiny, all L, T, W, Q and S lines:
```
L tiny    frozen    lands 3 to 4, mean 3.6; 2 different sets in 40; smallest whole piece 0.07 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (473 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "temperate_meadow": 40, "tundra": 40 }
L tiny    cold      lands 4 to 6, mean 5.0; 7 different sets in 40; smallest whole piece 0.08 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (650 ms a world)
L         { "crystal_barrens": 26, "fen": 2, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "lakeland": 6, "necropolis_plain": 3, "alpine": 1 }
L tiny    temperate lands 6 to 7, mean 6.5; 38 different sets in 40; smallest whole piece 0.07 km2; in every one: ["temperate_meadow"] (645 ms a world)
L         { "deepwood": 11, "fungal_forest": 7, "highland_moor": 31, "karst": 21, "pine_upland": 30, "temperate_meadow": 40, "witchwood": 10, "birch_hills": 28, "mixed_forest": 24, "steppe": 17, "taiga": 5, "blossom_vale": 9, "crystal_barrens": 7, "necropolis_plain": 8, "ashlands": 6, "badlands": 4, "chalk_downs": 4 }
L tiny    warm      lands 6 to 7, mean 6.5; 35 different sets in 40; smallest whole piece 0.07 km2; in every one: ["temperate_meadow"] (486 ms a world)
L         { "blossom_vale": 9, "crystal_barrens": 9, "fungal_forest": 13, "karst": 39, "laurel_forest": 16, "olive_terraces": 35, "temperate_meadow": 40, "deepwood": 3, "jungle": 1, "necropolis_plain": 9, "badlands": 14, "savanna": 24, "steppe": 23, "obsidian_fields": 3, "redrock_canyon": 6, "ashlands": 10, "cactus_scrub": 7, "chalk_downs": 1 }
L tiny    hot       lands 4 to 7, mean 6.2; 34 different sets in 40; smallest whole piece 0.08 km2; in every one: ["savanna", "temperate_meadow"] (586 ms a world)
L         { "ashlands": 8, "jungle": 16, "karst": 28, "laurel_forest": 9, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 16, "cactus_scrub": 28, "desert_dunes": 18, "redrock_canyon": 22, "badlands": 9, "crystal_barrens": 7, "olive_terraces": 9 }
T alpine             frozen 0  cold 1  temperate 0  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 6  warm 10  hot 8
T badlands           frozen 0  cold 0  temperate 4  warm 14  hot 9
T birch_hills        frozen 0  cold 0  temperate 28  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 9  warm 9  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 7  hot 28
T chalk_downs        frozen 0  cold 0  temperate 4  warm 1  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 7  warm 9  hot 7
T deepwood           frozen 0  cold 0  temperate 11  warm 3  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 18
T fen                frozen 0  cold 2  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 7  warm 13  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 31  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 1  hot 16
T karst              frozen 0  cold 0  temperate 21  warm 39  hot 28
T lakeland           frozen 0  cold 6  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 16  hot 9
T mixed_forest       frozen 0  cold 0  temperate 24  warm 0  hot 0
T necropolis_plain   frozen 0  cold 3  temperate 8  warm 9  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 3  hot 16
T olive_terraces     frozen 0  cold 0  temperate 0  warm 35  hot 9
T pine_upland        frozen 0  cold 0  temperate 30  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 6  hot 22
T savanna            frozen 0  cold 0  temperate 0  warm 24  hot 40
T steppe             frozen 0  cold 0  temperate 17  warm 23  hot 0
T taiga              frozen 0  cold 40  temperate 5  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 10  warm 0  hot 0
```
