# Result 1223_105543_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ c22ba2b4c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_region_plan: only the three RGN-D3 digests differ, and two runs give the same new values (not blessed here); the cold world has enough lands again (RGN-F1 green):**
```
seed1_default eb867b21e98f097876f93d23d143be0e38aefb3b4a5343aef6e56b7110b09bc4
seed7_default 3685559d0d0869b7226731e5dbe324ed91c6c7e2c13c16463a781c997fa2b021
seed424242_tiny_cold cdcf0a11cb19c0fb021a8a4ec70f15ebd6b5b8b94934d2877a944fcdbb9e1108
```

**The lands, 40 seeds: tiny and small all green, medium one red row (frozen: 3 lands in some seeds, 4 wanted; the mean 4.0 is met).** Every whole piece is 0.13 km2 or more now. Large had its frozen and cold rows done when it was stopped: frozen red in the same way (least 3, mean 4.5), cold green. Large's rest and huge were not run: replaced by 1223_110451 (6e9cf217). The bars were changed in this commit (least 4 cold and 5 hot beside a mean of 5 and 7).

3 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_seeds_40_medium | **red** | 289 | - | 4 |
| test_region_lands_seeds_40_small | PASS | 286 | - | 4 |
| test_region_lands_seeds_40_tiny | PASS | 223 | - | 4 |
| test_region_plan | **red** | 86 | 1.9 | 3 |
| test_region_plan.run2 | **red** | 102 | 1.9 | 3 |
| test_region_sites | PASS | 247 | 2.8 | 3 |

test_region_lands_seeds_40_medium:
```
FAIL medium frozen: 3 lands and more, 4.0 on the mean (4 and 4 wanted)
SUMMARY 1 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got eb867b21e98f097876f93d23d143be0e38aefb3b4a5343aef6e56b7110b09bc4
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got 3685559d0d0869b7226731e5dbe324ed91c6c7e2c13c16463a781c997fa2b021
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got cdcf0a11cb19c0fb021a8a4ec70f15ebd6b5b8b94934d2877a944fcdbb9e1108
```

test_region_plan.run2:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got eb867b21e98f097876f93d23d143be0e38aefb3b4a5343aef6e56b7110b09bc4
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got 3685559d0d0869b7226731e5dbe324ed91c6c7e2c13c16463a781c997fa2b021
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got cdcf0a11cb19c0fb021a8a4ec70f15ebd6b5b8b94934d2877a944fcdbb9e1108
```

test_region_lands_seeds_40_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 5, mean 4.0; 4 different sets in 40; smallest whole piece 0.15 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (681 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "temperate_meadow": 40, "tundra": 40, "alpine": 13 }
L medium  cold      lands 5 to 8, mean 6.2; 8 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (846 ms a world)
L         { "alpine": 39, "crystal_barrens": 26, "fen": 3, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "lakeland": 10, "necropolis_plain": 8 }
L medium  temperate lands 7 to 9, mean 8.5; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (1076 ms a world)
L         { "alpine": 23, "deepwood": 16, "fungal_forest": 12, "highland_moor": 34, "karst": 29, "mixed_forest": 28, "pine_upland": 38, "temperate_meadow": 40, "witchwood": 10, "birch_hills": 27, "steppe": 23, "blossom_vale": 9, "chalk_downs": 6, "crystal_barrens": 6, "necropolis_plain": 9, "taiga": 18, "ashlands": 9, "badlands": 4 }
L medium  warm      lands 8 to 9, mean 8.5; 37 different sets in 40; smallest whole piece 0.13 km2; in every one: ["karst", "temperate_meadow"] (1174 ms a world)
L         { "blossom_vale": 15, "crystal_barrens": 9, "deepwood": 5, "fungal_forest": 21, "jungle": 4, "karst": 40, "laurel_forest": 28, "olive_terraces": 38, "temperate_meadow": 40, "ashlands": 17, "badlands": 17, "chalk_downs": 9, "redrock_canyon": 17, "savanna": 32, "steppe": 31, "necropolis_plain": 3, "obsidian_fields": 6, "cactus_scrub": 7, "mixed_forest": 2 }
L medium  hot       lands 5 to 9, mean 8.0; 33 different sets in 40; smallest whole piece 0.13 km2; in every one: ["savanna", "temperate_meadow"] (1113 ms a world)
L         { "ashlands": 10, "jungle": 19, "karst": 34, "laurel_forest": 17, "olive_terraces": 34, "savanna": 40, "temperate_meadow": 40, "crystal_barrens": 9, "badlands": 21, "cactus_scrub": 32, "desert_dunes": 21, "redrock_canyon": 27, "obsidian_fields": 16 }
T alpine             frozen 13  cold 39  temperate 23  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 17  hot 10
T badlands           frozen 0  cold 0  temperate 4  warm 17  hot 21
T birch_hills        frozen 0  cold 0  temperate 27  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 9  warm 15  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 7  hot 32
T chalk_downs        frozen 0  cold 0  temperate 6  warm 9  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 6  warm 9  hot 9
T deepwood           frozen 0  cold 0  temperate 16  warm 5  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 21
T fen                frozen 0  cold 3  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 12  warm 21  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 34  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 4  hot 19
T karst              frozen 0  cold 0  temperate 29  warm 40  hot 34
T lakeland           frozen 0  cold 10  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 28  hot 17
T mixed_forest       frozen 0  cold 0  temperate 28  warm 2  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 9  warm 3  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 6  hot 16
T olive_terraces     frozen 0  cold 0  temperate 0  warm 38  hot 34
T pine_upland        frozen 0  cold 0  temperate 38  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 17  hot 27
T savanna            frozen 0  cold 0  temperate 0  warm 32  hot 40
T steppe             frozen 0  cold 0  temperate 23  warm 31  hot 0
T taiga              frozen 0  cold 40  temperate 18  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 10  warm 0  hot 0
```

test_region_lands_seeds_40_small, all L, T, W, Q and S lines:
```
L small   frozen    lands 3 to 5, mean 3.9; 4 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (705 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "temperate_meadow": 40, "tundra": 40, "alpine": 9 }
L small   cold      lands 5 to 8, mean 6.0; 9 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (991 ms a world)
L         { "alpine": 37, "crystal_barrens": 26, "fen": 2, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "lakeland": 7, "necropolis_plain": 6 }
L small   temperate lands 7 to 8, mean 7.5; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (1294 ms a world)
L         { "blossom_vale": 7, "deepwood": 9, "fungal_forest": 13, "highland_moor": 33, "karst": 26, "pine_upland": 37, "temperate_meadow": 40, "witchwood": 9, "alpine": 15, "birch_hills": 26, "mixed_forest": 23, "steppe": 16, "crystal_barrens": 7, "necropolis_plain": 12, "chalk_downs": 6, "taiga": 10, "ashlands": 7, "badlands": 6 }
L small   warm      lands 7 to 8, mean 7.5; 34 different sets in 40; smallest whole piece 0.13 km2; in every one: ["karst", "temperate_meadow"] (1097 ms a world)
L         { "blossom_vale": 14, "crystal_barrens": 11, "deepwood": 5, "fungal_forest": 14, "karst": 40, "laurel_forest": 21, "olive_terraces": 38, "temperate_meadow": 40, "ashlands": 14, "jungle": 1, "badlands": 17, "redrock_canyon": 11, "savanna": 27, "steppe": 28, "necropolis_plain": 5, "obsidian_fields": 5, "chalk_downs": 6, "cactus_scrub": 4, "desert_dunes": 1 }
L small   hot       lands 5 to 8, mean 7.2; 34 different sets in 40; smallest whole piece 0.13 km2; in every one: ["savanna", "temperate_meadow"] (1067 ms a world)
L         { "crystal_barrens": 8, "jungle": 16, "karst": 31, "laurel_forest": 12, "olive_terraces": 20, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 18, "badlands": 16, "cactus_scrub": 31, "desert_dunes": 21, "redrock_canyon": 24, "ashlands": 9 }
T alpine             frozen 9  cold 37  temperate 15  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 7  warm 14  hot 9
T badlands           frozen 0  cold 0  temperate 6  warm 17  hot 16
T birch_hills        frozen 0  cold 0  temperate 26  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 7  warm 14  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 4  hot 31
T chalk_downs        frozen 0  cold 0  temperate 6  warm 6  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 7  warm 11  hot 8
T deepwood           frozen 0  cold 0  temperate 9  warm 5  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 1  hot 21
T fen                frozen 0  cold 2  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 13  warm 14  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 33  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 1  hot 16
T karst              frozen 0  cold 0  temperate 26  warm 40  hot 31
T lakeland           frozen 0  cold 7  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 21  hot 12
T mixed_forest       frozen 0  cold 0  temperate 23  warm 0  hot 0
T necropolis_plain   frozen 0  cold 6  temperate 12  warm 5  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 5  hot 18
T olive_terraces     frozen 0  cold 0  temperate 0  warm 38  hot 20
T pine_upland        frozen 0  cold 0  temperate 37  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 11  hot 24
T savanna            frozen 0  cold 0  temperate 0  warm 27  hot 40
T steppe             frozen 0  cold 0  temperate 16  warm 28  hot 0
T taiga              frozen 0  cold 40  temperate 10  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 9  warm 0  hot 0
```

test_region_lands_seeds_40_tiny, all L, T, W, Q and S lines:
```
L tiny    frozen    lands 3 to 4, mean 3.6; 2 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (523 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "temperate_meadow": 40, "tundra": 40 }
L tiny    cold      lands 4 to 7, mean 5.5; 11 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (599 ms a world)
L         { "crystal_barrens": 26, "fen": 2, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "alpine": 21, "lakeland": 6, "necropolis_plain": 3 }
L tiny    temperate lands 6 to 7, mean 6.5; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (699 ms a world)
L         { "deepwood": 11, "fungal_forest": 7, "highland_moor": 28, "karst": 21, "pine_upland": 30, "temperate_meadow": 40, "witchwood": 10, "birch_hills": 28, "mixed_forest": 24, "steppe": 17, "taiga": 5, "blossom_vale": 9, "crystal_barrens": 7, "necropolis_plain": 8, "ashlands": 6, "alpine": 3, "badlands": 4, "chalk_downs": 4 }
L tiny    warm      lands 6 to 7, mean 6.5; 35 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (602 ms a world)
L         { "blossom_vale": 9, "crystal_barrens": 9, "fungal_forest": 13, "karst": 39, "laurel_forest": 16, "olive_terraces": 35, "temperate_meadow": 40, "deepwood": 3, "jungle": 1, "necropolis_plain": 9, "badlands": 14, "savanna": 24, "steppe": 23, "obsidian_fields": 3, "redrock_canyon": 6, "ashlands": 10, "cactus_scrub": 7, "chalk_downs": 1 }
L tiny    hot       lands 4 to 7, mean 6.2; 34 different sets in 40; smallest whole piece 0.13 km2; in every one: ["savanna", "temperate_meadow"] (754 ms a world)
L         { "ashlands": 8, "jungle": 16, "karst": 28, "laurel_forest": 9, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 16, "cactus_scrub": 28, "desert_dunes": 18, "redrock_canyon": 22, "badlands": 9, "crystal_barrens": 7, "olive_terraces": 9 }
T alpine             frozen 0  cold 21  temperate 3  warm 0  hot 0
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
T highland_moor      frozen 0  cold 0  temperate 28  warm 0  hot 0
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
