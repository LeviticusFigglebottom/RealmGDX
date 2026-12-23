# Result 1223_111111_worldgen (part, 5 to come, 11:48 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 9d396fd33; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 6 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_seeds_40_huge | **guard** | 1500 | - | 3 |
| test_region_lands_seeds_40_large | **red** | 305 | - | 4 |
| test_region_lands_seeds_40_medium | **red** | 336 | - | 4 |
| test_region_lands_seeds_40_small | **red** | 294 | - | 4 |
| test_region_lands_seeds_40_tiny | **red** | 217 | - | 4 |
| test_region_plan | **red** | 102 | 1.9 | 3 |

test_region_lands_seeds_40_huge:
```
FAIL huge cold: worlds differ (12 sets in 40)
```

test_region_lands_seeds_40_large:
```
FAIL the smallest land's whole piece is 0.09 km2 (birch_hills in large temperate seed 34)
FAIL temperate: a fen in 5 of 27 worlds with a wet side
FAIL a strange land is a place in its country: 0.50 of it at most (necropolis_plain in large temperate seed 5)
FAIL no land takes half a country of five lands and more: 0.57 (taiga in large cold seed 15)
SUMMARY 4 FAILED (200 worlds)
```

test_region_lands_seeds_40_medium:
```
FAIL temperate: a fen in 5 of 24 worlds with a wet side
FAIL temperate: lakeland in 0 of 24 worlds with a wet side
FAIL a strange land is a place in its country: 0.52 of it at most (obsidian_fields in medium warm seed 5)
SUMMARY 3 FAILED (200 worlds)
```

test_region_lands_seeds_40_small:
```
FAIL temperate: a fen in 4 of 22 worlds with a wet side
FAIL temperate: lakeland in 0 of 22 worlds with a wet side
FAIL a strange land is a place in its country: 0.60 of it at most (crystal_barrens in small frozen seed 17)
FAIL no land takes half a country of five lands and more: 0.54 (tundra in small frozen seed 26)
SUMMARY 4 FAILED (200 worlds)
```

test_region_lands_seeds_40_tiny:
```
FAIL every land that needs no coast comes somewhere; never: ["lakeland"]
FAIL cold: lakeland in 0 of 12 worlds with a wet side
FAIL temperate: a fen in 4 of 21 worlds with a wet side
FAIL temperate: lakeland in 0 of 21 worlds with a wet side
FAIL a strange land is a place in its country: 0.68 of it at most (crystal_barrens in tiny frozen seed 8)
SUMMARY 5 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got fadcdd973f750a582bb1ad560936152ab0ffe24f135fa78d050b633fe7829f19
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got d5f7ba8acea06a03a8e00509073d48a175b1766d9b3aae7a4588fbcb4a7984c8
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got 63d186f1753ab1d006cb10ae8214ed45c8427e69395ae999d50d17097e28c1e1
```

test_region_lands_seeds_40_huge, all L, T, W, Q and S lines:
```
L huge    frozen    lands 4 to 7, mean 5.5; 5 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (966 ms a world)
L         { "alpine": 29, "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3 }
L huge    cold      lands 8 to 11, mean 9.7; 12 different sets in 40; smallest whole piece 0.13 km2; in every one: ["alpine", "glacier", "pine_upland", "taiga", "temperate_meadow", "tundra"] (1478 ms a world)
L         { "alpine": 40, "birch_hills": 39, "crystal_barrens": 26, "fen": 13, "glacier": 40, "highland_moor": 39, "lakeland": 17, "pine_upland": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "necropolis_plain": 9, "skyshard_reach": 3 }
L huge    temperate lands 11 to 12, mean 11.1; 36 different sets in 40; smallest whole piece 0.13 km2; in every one: ["pine_upland", "temperate_meadow"] (959 ms a world)
L         { "alpine": 37, "deepwood": 26, "fen": 5, "fungal_forest": 29, "highland_moor": 39, "karst": 38, "lakeland": 3, "necropolis_plain": 15, "pine_upland": 40, "taiga": 31, "temperate_meadow": 40, "birch_hills": 27, "steppe": 29, "badlands": 11, "mixed_forest": 21, "ashlands": 11, "blossom_vale": 17, "crystal_barrens": 8, "chalk_downs": 11, "redrock_canyon": 1, "skyshard_reach": 3, "witchwood": 1 }
L huge    warm      lands 11 to 12, mean 11.1; 39 different sets in 40; smallest whole piece 0.13 km2; in every one: ["karst", "temperate_meadow"] (875 ms a world)
L         { "ashlands": 15, "deepwood": 5, "fungal_forest": 21, "highland_moor": 27, "jungle": 9, "karst": 40, "laurel_forest": 33, "olive_terraces": 32, "pine_upland": 36, "steppe": 33, "temperate_meadow": 40, "blossom_vale": 9, "obsidian_fields": 8, "savanna": 35, "badlands": 24, "cactus_scrub": 14, "desert_dunes": 8, "crystal_barrens": 12, "chalk_downs": 6, "redrock_canyon": 26, "alpine": 3, "oasis": 2, "birch_hills": 4, "skyshard_reach": 3 }
```

test_region_lands_seeds_40_large, all L, T, W, Q and S lines:
```
L large   frozen    lands 4 to 7, mean 5.5; 5 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (1183 ms a world)
L         { "alpine": 31, "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3 }
L large   cold      lands 8 to 10, mean 9.2; 16 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "pine_upland", "taiga", "temperate_meadow"] (1503 ms a world)
L         { "alpine": 38, "crystal_barrens": 26, "fen": 11, "glacier": 40, "highland_moor": 34, "lakeland": 11, "pine_upland": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 39, "birch_hills": 37, "necropolis_plain": 8, "skyshard_reach": 3 }
L large   temperate lands 9 to 11, mean 9.6; 39 different sets in 40; smallest whole piece 0.09 km2; in every one: ["pine_upland", "temperate_meadow"] (1018 ms a world)
L         { "alpine": 25, "deepwood": 20, "fungal_forest": 22, "highland_moor": 38, "karst": 34, "lakeland": 2, "mixed_forest": 21, "pine_upland": 40, "temperate_meadow": 40, "witchwood": 6, "birch_hills": 31, "fen": 5, "necropolis_plain": 8, "badlands": 5, "steppe": 26, "crystal_barrens": 10, "blossom_vale": 14, "taiga": 15, "ashlands": 11, "chalk_downs": 9, "skyshard_reach": 3 }
L large   warm      lands 9 to 11, mean 9.7; 39 different sets in 40; smallest whole piece 0.10 km2; in every one: ["karst", "temperate_meadow"] (851 ms a world)
L         { "ashlands": 19, "blossom_vale": 14, "deepwood": 5, "fungal_forest": 18, "karst": 40, "laurel_forest": 27, "olive_terraces": 38, "pine_upland": 23, "steppe": 33, "temperate_meadow": 40, "badlands": 21, "cactus_scrub": 11, "desert_dunes": 4, "savanna": 34, "highland_moor": 9, "obsidian_fields": 6, "crystal_barrens": 7, "necropolis_plain": 3, "oasis": 4, "redrock_canyon": 19, "chalk_downs": 5, "mixed_forest": 3, "birch_hills": 2, "skyshard_reach": 3, "jungle": 1 }
L large   hot       lands 8 to 12, mean 9.7; 34 different sets in 40; smallest whole piece 0.10 km2; in every one: ["karst", "savanna", "temperate_meadow"] (1180 ms a world)
L         { "ashlands": 12, "fungal_forest": 6, "jungle": 30, "karst": 40, "laurel_forest": 21, "olive_terraces": 35, "redrock_canyon": 35, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 15, "badlands": 22, "cactus_scrub": 35, "desert_dunes": 30, "crystal_barrens": 8, "oasis": 14, "skyshard_reach": 3 }
T alpine             frozen 31  cold 38  temperate 25  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 11  warm 19  hot 12
T badlands           frozen 0  cold 0  temperate 5  warm 21  hot 22
T birch_hills        frozen 0  cold 37  temperate 31  warm 2  hot 0
T blossom_vale       frozen 0  cold 0  temperate 14  warm 14  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 11  hot 35
T chalk_downs        frozen 0  cold 0  temperate 9  warm 5  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 10  warm 7  hot 8
T deepwood           frozen 0  cold 0  temperate 20  warm 5  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 4  hot 30
T fen                frozen 0  cold 11  temperate 5  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 22  warm 18  hot 6
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 34  temperate 38  warm 9  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 1  hot 30
T karst              frozen 0  cold 0  temperate 34  warm 40  hot 40
T lakeland           frozen 0  cold 11  temperate 2  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 27  hot 21
T mixed_forest       frozen 0  cold 0  temperate 21  warm 3  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 8  warm 3  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 6  hot 15
T olive_terraces     frozen 0  cold 0  temperate 0  warm 38  hot 35
T pine_upland        frozen 0  cold 40  temperate 40  warm 23  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 19  hot 35
T savanna            frozen 0  cold 0  temperate 0  warm 34  hot 40
T steppe             frozen 0  cold 0  temperate 26  warm 33  hot 0
T taiga              frozen 40  cold 40  temperate 15  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 39  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 6  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [14, 0, 0], "cold": [18, 10, 7], "temperate": [27, 5, 2], "warm": [18, 0, 0], "hot": [11, 0, 0] }
```

test_region_lands_seeds_40_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 4 to 7, mean 5.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (920 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }
L medium  cold      lands 7 to 9, mean 8.3; 19 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (1169 ms a world)
L         { "birch_hills": 35, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 18, "pine_upland": 39, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "lakeland": 5, "alpine": 30, "necropolis_plain": 8, "skyshard_reach": 3 }
L medium  temperate lands 7 to 10, mean 8.6; 39 different sets in 40; smallest whole piece 0.12 km2; in every one: ["temperate_meadow"] (1347 ms a world)
L         { "alpine": 18, "deepwood": 13, "fen": 5, "fungal_forest": 13, "highland_moor": 35, "karst": 29, "mixed_forest": 23, "temperate_meadow": 40, "witchwood": 10, "pine_upland": 36, "birch_hills": 31, "steppe": 24, "blossom_vale": 15, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 11, "ashlands": 9, "taiga": 10, "badlands": 4, "skyshard_reach": 3 }
L medium  warm      lands 8 to 11, mean 8.7; 37 different sets in 40; smallest whole piece 0.13 km2; in every one: ["karst", "temperate_meadow"] (1477 ms a world)
L         { "blossom_vale": 15, "crystal_barrens": 9, "deepwood": 5, "fungal_forest": 21, "jungle": 4, "karst": 40, "laurel_forest": 28, "olive_terraces": 38, "temperate_meadow": 40, "ashlands": 17, "badlands": 17, "chalk_downs": 9, "redrock_canyon": 17, "savanna": 32, "steppe": 31, "necropolis_plain": 3, "obsidian_fields": 6, "oasis": 3, "cactus_scrub": 7, "mixed_forest": 2, "skyshard_reach": 3 }
L medium  hot       lands 5 to 10, mean 8.3; 35 different sets in 40; smallest whole piece 0.12 km2; in every one: ["savanna", "temperate_meadow"] (1559 ms a world)
L         { "ashlands": 10, "jungle": 19, "karst": 34, "laurel_forest": 17, "olive_terraces": 34, "savanna": 40, "temperate_meadow": 40, "crystal_barrens": 9, "badlands": 21, "cactus_scrub": 32, "desert_dunes": 21, "redrock_canyon": 27, "obsidian_fields": 16, "oasis": 11, "skyshard_reach": 3 }
T alpine             frozen 13  cold 30  temperate 18  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 17  hot 10
T badlands           frozen 0  cold 0  temperate 4  warm 17  hot 21
T birch_hills        frozen 0  cold 35  temperate 31  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 15  warm 15  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 7  hot 32
T chalk_downs        frozen 0  cold 0  temperate 11  warm 9  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 4  warm 9  hot 9
T deepwood           frozen 0  cold 0  temperate 13  warm 5  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 21
T fen                frozen 0  cold 10  temperate 5  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 13  warm 21  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 18  temperate 35  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 4  hot 19
T karst              frozen 0  cold 0  temperate 29  warm 40  hot 34
T lakeland           frozen 0  cold 5  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 28  hot 17
T mixed_forest       frozen 0  cold 0  temperate 23  warm 2  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 11  warm 3  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 6  hot 16
T olive_terraces     frozen 0  cold 0  temperate 0  warm 38  hot 34
T pine_upland        frozen 0  cold 39  temperate 36  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 17  hot 27
T savanna            frozen 0  cold 0  temperate 0  warm 32  hot 40
T steppe             frozen 0  cold 0  temperate 24  warm 31  hot 0
T taiga              frozen 40  cold 40  temperate 10  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 10  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [12, 0, 0], "cold": [16, 8, 4], "temperate": [24, 5, 0], "warm": [16, 0, 0], "hot": [7, 0, 0] }
```

test_region_lands_seeds_40_small, all L, T, W, Q and S lines:
```
L small   frozen    lands 4 to 7, mean 5.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (929 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "alpine": 9, "skyshard_reach": 3 }
L small   cold      lands 6 to 9, mean 7.5; 24 different sets in 40; smallest whole piece 0.13 km2; in every one: ["taiga", "temperate_meadow"] (929 ms a world)
L         { "birch_hills": 28, "crystal_barrens": 26, "fen": 7, "glacier": 39, "pine_upland": 37, "taiga": 40, "temperate_meadow": 40, "tundra": 39, "highland_moor": 10, "alpine": 24, "necropolis_plain": 6, "skyshard_reach": 3, "lakeland": 1 }
L small   temperate lands 7 to 9, mean 7.6; 40 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (1069 ms a world)
L         { "deepwood": 11, "fungal_forest": 10, "highland_moor": 33, "karst": 26, "mixed_forest": 21, "pine_upland": 34, "temperate_meadow": 40, "witchwood": 9, "fen": 4, "alpine": 12, "birch_hills": 29, "steppe": 19, "crystal_barrens": 8, "blossom_vale": 8, "necropolis_plain": 12, "chalk_downs": 8, "ashlands": 6, "taiga": 6, "badlands": 6, "skyshard_reach": 3 }
L small   warm      lands 7 to 10, mean 7.7; 35 different sets in 40; smallest whole piece 0.12 km2; in every one: ["karst", "temperate_meadow"] (900 ms a world)
L         { "blossom_vale": 14, "crystal_barrens": 11, "deepwood": 5, "fungal_forest": 14, "karst": 40, "laurel_forest": 21, "olive_terraces": 38, "temperate_meadow": 40, "ashlands": 14, "jungle": 1, "badlands": 17, "redrock_canyon": 11, "savanna": 27, "steppe": 28, "necropolis_plain": 5, "oasis": 4, "obsidian_fields": 5, "chalk_downs": 6, "cactus_scrub": 4, "desert_dunes": 1, "skyshard_reach": 3 }
L small   hot       lands 5 to 10, mean 7.5; 36 different sets in 40; smallest whole piece 0.13 km2; in every one: ["savanna", "temperate_meadow"] (1075 ms a world)
L         { "crystal_barrens": 8, "jungle": 16, "karst": 31, "laurel_forest": 12, "olive_terraces": 20, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 18, "badlands": 16, "cactus_scrub": 31, "desert_dunes": 21, "redrock_canyon": 24, "ashlands": 9, "oasis": 9, "skyshard_reach": 3 }
T alpine             frozen 9  cold 24  temperate 12  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 6  warm 14  hot 9
T badlands           frozen 0  cold 0  temperate 6  warm 17  hot 16
T birch_hills        frozen 0  cold 28  temperate 29  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 8  warm 14  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 4  hot 31
T chalk_downs        frozen 0  cold 0  temperate 8  warm 6  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 8  warm 11  hot 8
T deepwood           frozen 0  cold 0  temperate 11  warm 5  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 1  hot 21
T fen                frozen 0  cold 7  temperate 4  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 10  warm 14  hot 0
T glacier            frozen 40  cold 39  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 10  temperate 33  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 1  hot 16
T karst              frozen 0  cold 0  temperate 26  warm 40  hot 31
T lakeland           frozen 0  cold 1  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 21  hot 12
T mixed_forest       frozen 0  cold 0  temperate 21  warm 0  hot 0
T necropolis_plain   frozen 0  cold 6  temperate 12  warm 5  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 5  hot 18
T olive_terraces     frozen 0  cold 0  temperate 0  warm 38  hot 20
T pine_upland        frozen 0  cold 37  temperate 34  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 11  hot 24
T savanna            frozen 0  cold 0  temperate 0  warm 27  hot 40
T steppe             frozen 0  cold 0  temperate 19  warm 28  hot 0
T taiga              frozen 40  cold 40  temperate 6  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 39  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 9  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [10, 0, 0], "cold": [14, 6, 1], "temperate": [22, 4, 0], "warm": [14, 0, 0], "hot": [7, 0, 0] }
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
