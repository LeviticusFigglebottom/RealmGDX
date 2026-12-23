# Result 1223_125532_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-land @ 1f092a557; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**A thing beside the tests: 1f092a55 turns all 312 lines of `game/dialogue/dialogue_context.gd` into CRLF and changes no word in them.** Everybody else's edit of that file will conflict with it; better taken back before the merge.

**test_land_of PASS, as it stands in the branch now; both plants fail on their own row as they must** (word: "jungle lies 36 degrees off"; atlas: "3268 of 3268 cells wrong"). The two reds in the table are those.

**test_region_lands: medium one red row (3 on 83245ec2): tundra with 0.56 of its country (frozen, seed 22; 0.5 allowed). Tiny, small, large, 12 seeds, two (3 before):** a fen in 4 of 26 temperate worlds with a wet side, and savanna with 0.66 of its country (tiny hot, seed 11). The strange lands and the smallest pieces are within their bars now.
**test_region_plan: only the three RGN-D3 digests differ** (not blessed here); two runs give the same new values:.
```
seed1_default 3820093e75db5fea881c8b1c50249a66a10e7bb7b403786ca41703047137f227
seed7_default ca492b096ed53f1fea30e86e7c0d104850f0dee132f76cdd64e44f4338621bf8
seed424242_tiny_cold b3b4209c9461e0f220d3b86bfa1e7c91b11f8234c61c588d390bc2da2e9a0441
```

**test_region_sweep, first run, with two or three jobs beside it: three red rows, and two of them hang on load:** the ground 250 m ahead was late at 85 of 321 and 24 of 452 looks (under the rider it was always there, 0 misses), and static memory ended at 2174 MB after 2120 before. It runs again alone, then alone on 5f10b7bc.

**test_region_sweep alone on 5f10b7bc: red too, so 1f092a55 did not bring it, and it is not load:** 0 misses under the rider, 82 of 322 looks without ground 250 m ahead from east to west (corner to corner green alone), memory 2119 MB before and 2175 after. The same suite is red on the lead's batch 3 alone, there with 17 to 47 looks without ground under the rider as well, and green on claude/one 022f0390; GT5 is looking for the merge: RES_1223_114906_perf-sweep-batch3.md. Of this branch it can be said that the ground under the rider is always there. Alone on 1f092a55: the same (0 misses under the rider; 250 m ahead 87 of 321 and 4 of 454; memory 2120 to 2174 MB).

The huge worlds left over from the older requests are run on the newer 4a4f80a1 (1223_132731).

**test_region_far 27 of 28, the same row at the same place as on the home branch 5f10b7bc (113753):** page (-1, 1), at (-420, 572), one far cell level with the field cell it should lie under. Two runs on two commits, so it is steady and older than this commit; green on 31a91c20.

2 pass, 10 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_land_of | PASS | 39 | 2.1 | 2 |
| test_land_of_plant_atlas | **red** | 34 | 2.1 | 3 |
| test_land_of_plant_word | **red** | 40 | 2.1 | 3 |
| test_region_far | **red** | 323 | 4.3 | 0 |
| test_region_lands_seeds_12_sizes_tiny_small_large | **red** | 106 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_medium | **red** | 114 | 1.9 | 3 |
| test_region_plan | **red** | 68 | 1.9 | 3 |
| test_region_plan.run2 | **red** | 61 | 1.9 | 2 |
| test_region_sites | PASS | 167 | 3.0 | 2 |
| test_region_sweep | **red** | 376 | 3.8 | 2 |
| test_region_sweep.alone_on_5f10b7bc | **red** | 320 | 3.8 | 0 |
| test_region_sweep.run2_alone | **red** | 329 | 3.8 | 0 |

test_land_of_plant_atlas:
```
FAIL the atlas shows the Chronicle's own land in the climate: 3268 of 3268 cells wrong
SUMMARY 1 FAILED
```

test_land_of_plant_word:
```
FAIL frozen: every class of land is one that can lie there ["jungle lies 36 degrees off"]
SUMMARY 1 FAILED
```

test_region_far:
```
FAIL page (-1, 1): every far cell lies under each of the 1024 field cells it covers (the nearest comes within -0.00 m, at (-420, 572), 999 m from a road and 999 m from the river; 1.42 m under on average)
REGION FAR: 1 FAILED (28 checks)
```

test_region_lands_seeds_12_sizes_tiny_small_large:
```
FAIL temperate: a fen in 4 of 26 worlds with a wet side
FAIL no land takes half a country of five lands and more: 0.66 (savanna in tiny hot seed 11)
SUMMARY 2 FAILED (180 worlds)
```

test_region_lands_seeds_40_sizes_medium:
```
FAIL no land takes half a country of five lands and more: 0.56 (tundra in medium frozen seed 22)
SUMMARY 1 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 3820093e75db5fea881c8b1c50249a66a10e7bb7b403786ca41703047137f227
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got ca492b096ed53f1fea30e86e7c0d104850f0dee132f76cdd64e44f4338621bf8
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got b3b4209c9461e0f220d3b86bfa1e7c91b11f8234c61c588d390bc2da2e9a0441
```

test_region_plan.run2:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 3820093e75db5fea881c8b1c50249a66a10e7bb7b403786ca41703047137f227
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got ca492b096ed53f1fea30e86e7c0d104850f0dee132f76cdd64e44f4338621bf8
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got b3b4209c9461e0f220d3b86bfa1e7c91b11f8234c61c588d390bc2da2e9a0441
```

test_region_sweep:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (0 misses) and so was the ground 250 m ahead (85 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 452 looks (0 misses) and so was the ground 250 m ahead (24 misses)
FAIL static memory is back where it began: 2120 MB before, 2680 MB at the peak of the sweep, 2174 MB after
REGION SWEEP: 3 FAILED
```

test_region_sweep.alone_on_5f10b7bc:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 322 looks (0 misses) and so was the ground 250 m ahead (82 misses)
FAIL static memory is back where it began: 2119 MB before, 2700 MB at the peak of the sweep, 2175 MB after
REGION SWEEP: 2 FAILED
```

test_region_sweep.run2_alone:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (0 misses) and so was the ground 250 m ahead (87 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 454 looks (0 misses) and so was the ground 250 m ahead (4 misses)
FAIL static memory is back where it began: 2120 MB before, 2693 MB at the peak of the sweep, 2174 MB after
REGION SWEEP: 3 FAILED
```

test_region_lands_seeds_12_sizes_tiny_small_large, all L, T, W, Q and S lines:
```
L tiny    frozen    lands 3 to 4, mean 3.8; 2 different sets in 12; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (204 ms a world)
L         { "crystal_barrens": 9, "glacier": 12, "taiga": 12, "tundra": 12 }
L tiny    cold      lands 6 to 7, mean 6.4; 11 different sets in 12; smallest whole piece 0.14 km2; in every one: ["glacier", "taiga"] (302 ms a world)
L         { "birch_hills": 9, "crystal_barrens": 9, "fen": 3, "glacier": 12, "pine_upland": 10, "taiga": 12, "tundra": 11, "highland_moor": 8, "alpine": 2, "necropolis_plain": 1 }
L tiny    temperate lands 6 to 7, mean 6.6; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (311 ms a world)
L         { "deepwood": 2, "fungal_forest": 4, "highland_moor": 8, "karst": 4, "pine_upland": 10, "temperate_meadow": 12, "witchwood": 4, "fen": 1, "birch_hills": 8, "mixed_forest": 8, "steppe": 4, "taiga": 1, "blossom_vale": 2, "crystal_barrens": 2, "necropolis_plain": 4, "lakeland": 3, "ashlands": 2 }
L tiny    warm      lands 6 to 8, mean 6.7; 11 different sets in 12; smallest whole piece 0.13 km2; in every one: ["karst", "olive_terraces"] (277 ms a world)
L         { "ashlands": 4, "blossom_vale": 2, "deepwood": 2, "fungal_forest": 8, "karst": 12, "laurel_forest": 7, "olive_terraces": 12, "jungle": 1, "necropolis_plain": 6, "badlands": 3, "redrock_canyon": 3, "savanna": 6, "steppe": 8, "oasis": 1, "obsidian_fields": 1, "mixed_forest": 1, "cactus_scrub": 1, "chalk_downs": 1, "crystal_barrens": 1 }
L tiny    hot       lands 5 to 8, mean 6.2; 12 different sets in 12; smallest whole piece 0.14 km2; in every one: ["savanna"] (281 ms a world)
L         { "ashlands": 2, "cactus_scrub": 10, "jungle": 6, "karst": 10, "laurel_forest": 4, "savanna": 12, "obsidian_fields": 5, "badlands": 3, "desert_dunes": 5, "redrock_canyon": 8, "oasis": 2, "crystal_barrens": 5, "olive_terraces": 2 }
L small   frozen    lands 3 to 5, mean 3.9; 4 different sets in 12; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (257 ms a world)
L         { "crystal_barrens": 9, "glacier": 12, "taiga": 12, "tundra": 12, "alpine": 2 }
L small   cold      lands 6 to 8, mean 7.2; 9 different sets in 12; smallest whole piece 0.13 km2; in every one: ["taiga", "tundra"] (371 ms a world)
L         { "birch_hills": 10, "crystal_barrens": 9, "fen": 3, "glacier": 11, "highland_moor": 9, "pine_upland": 10, "taiga": 12, "tundra": 12, "alpine": 9, "necropolis_plain": 2 }
L small   temperate lands 7 to 8, mean 7.6; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (445 ms a world)
L         { "deepwood": 5, "fungal_forest": 3, "highland_moor": 10, "karst": 9, "mixed_forest": 6, "pine_upland": 9, "temperate_meadow": 12, "witchwood": 6, "fen": 2, "alpine": 3, "birch_hills": 8, "steppe": 4, "crystal_barrens": 4, "blossom_vale": 2, "necropolis_plain": 3, "chalk_downs": 1, "lakeland": 3, "ashlands": 1 }
L small   warm      lands 7 to 9, mean 7.5; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["karst", "olive_terraces"] (445 ms a world)
L         { "ashlands": 7, "blossom_vale": 3, "deepwood": 2, "fungal_forest": 7, "karst": 12, "laurel_forest": 10, "olive_terraces": 12, "jungle": 1, "badlands": 4, "chalk_downs": 3, "savanna": 9, "steppe": 9, "crystal_barrens": 2, "necropolis_plain": 4, "oasis": 1, "obsidian_fields": 1, "redrock_canyon": 2, "cactus_scrub": 1 }
L small   hot       lands 6 to 8, mean 7.0; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["savanna"] (385 ms a world)
L         { "cactus_scrub": 10, "crystal_barrens": 6, "jungle": 6, "karst": 10, "laurel_forest": 5, "olive_terraces": 9, "savanna": 12, "obsidian_fields": 6, "badlands": 4, "desert_dunes": 5, "redrock_canyon": 8, "ashlands": 2, "oasis": 1 }
L large   frozen    lands 4 to 5, mean 4.5; 3 different sets in 12; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (556 ms a world)
L         { "alpine": 9, "crystal_barrens": 9, "glacier": 12, "taiga": 12, "tundra": 12 }
L large   cold      lands 7 to 10, mean 8.8; 7 different sets in 12; smallest whole piece 0.15 km2; in every one: ["birch_hills", "glacier", "highland_moor", "taiga", "tundra"] (606 ms a world)
L         { "alpine": 11, "birch_hills": 12, "crystal_barrens": 9, "fen": 5, "glacier": 12, "highland_moor": 12, "lakeland": 5, "pine_upland": 11, "taiga": 12, "tundra": 12, "necropolis_plain": 4 }
L large   temperate lands 9 to 10, mean 9.6; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["pine_upland", "temperate_meadow"] (682 ms a world)
L         { "alpine": 7, "deepwood": 8, "fungal_forest": 7, "highland_moor": 11, "karst": 11, "lakeland": 4, "mixed_forest": 5, "pine_upland": 12, "temperate_meadow": 12, "witchwood": 3, "birch_hills": 10, "fen": 1, "necropolis_plain": 5, "badlands": 1, "steppe": 5, "crystal_barrens": 4, "blossom_vale": 4, "taiga": 2, "ashlands": 2, "chalk_downs": 1 }
L large   warm      lands 9 to 11, mean 9.7; 12 different sets in 12; smallest whole piece 0.14 km2; in every one: ["karst"] (683 ms a world)
L         { "ashlands": 8, "blossom_vale": 8, "deepwood": 2, "fungal_forest": 9, "jungle": 2, "karst": 12, "laurel_forest": 10, "olive_terraces": 11, "pine_upland": 5, "steppe": 11, "savanna": 10, "badlands": 5, "cactus_scrub": 1, "chalk_downs": 5, "crystal_barrens": 4, "highland_moor": 4, "necropolis_plain": 1, "oasis": 1, "redrock_canyon": 3, "obsidian_fields": 1, "lakeland": 1, "mixed_forest": 1, "birch_hills": 1 }
L large   hot       lands 8 to 11, mean 9.3; 11 different sets in 12; smallest whole piece 0.14 km2; in every one: ["karst", "savanna"] (648 ms a world)
L         { "ashlands": 5, "cactus_scrub": 11, "fungal_forest": 3, "jungle": 11, "karst": 12, "laurel_forest": 9, "olive_terraces": 11, "redrock_canyon": 11, "savanna": 12, "crystal_barrens": 4, "badlands": 7, "desert_dunes": 8, "obsidian_fields": 5, "oasis": 3 }
T alpine             frozen 11  cold 22  temperate 10  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 5  warm 19  hot 9
T badlands           frozen 0  cold 0  temperate 1  warm 12  hot 14
T birch_hills        frozen 0  cold 31  temperate 26  warm 1  hot 0
T blossom_vale       frozen 0  cold 0  temperate 8  warm 13  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 3  hot 31
T chalk_downs        frozen 0  cold 0  temperate 2  warm 9  hot 0
T crystal_barrens    frozen 27  cold 27  temperate 10  warm 7  hot 15
T deepwood           frozen 0  cold 0  temperate 15  warm 6  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 18
T fen                frozen 0  cold 11  temperate 4  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 14  warm 24  hot 3
T glacier            frozen 36  cold 35  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 29  temperate 29  warm 4  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 4  hot 23
T karst              frozen 0  cold 0  temperate 24  warm 36  hot 32
T lakeland           frozen 0  cold 5  temperate 10  warm 1  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 27  hot 18
T mixed_forest       frozen 0  cold 0  temperate 19  warm 2  hot 0
T necropolis_plain   frozen 0  cold 7  temperate 12  warm 11  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 3  hot 16
T olive_terraces     frozen 0  cold 0  temperate 0  warm 35  hot 22
T pine_upland        frozen 0  cold 31  temperate 31  warm 5  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 8  hot 27
T savanna            frozen 0  cold 0  temperate 0  warm 25  hot 36
T steppe             frozen 0  cold 0  temperate 13  warm 28  hot 0
T taiga              frozen 36  cold 36  temperate 3  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 36  warm 0  hot 0
T tundra             frozen 36  cold 35  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 13  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [14, 0, 0], "cold": [16, 10, 3], "temperate": [26, 4, 10], "warm": [16, 0, 0], "hot": [12, 0, 0] }
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (296 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }
L medium  cold      lands 6 to 9, mean 8.1; 17 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (446 ms a world)
L         { "alpine": 39, "birch_hills": 38, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 30, "pine_upland": 39, "taiga": 40, "tundra": 40, "lakeland": 9, "necropolis_plain": 8, "skyshard_reach": 3 }
L medium  temperate lands 7 to 10, mean 8.6; 39 different sets in 40; smallest whole piece 0.12 km2; in every one: ["temperate_meadow"] (536 ms a world)
L         { "alpine": 14, "deepwood": 13, "fen": 7, "fungal_forest": 12, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 36, "birch_hills": 30, "steppe": 23, "blossom_vale": 14, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 8, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }
L medium  warm      lands 7 to 11, mean 8.7; 37 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "olive_terraces"] (445 ms a world)
L         { "ashlands": 19, "blossom_vale": 18, "deepwood": 7, "fungal_forest": 23, "jungle": 6, "karst": 40, "laurel_forest": 36, "mixed_forest": 4, "olive_terraces": 40, "badlands": 18, "cactus_scrub": 10, "chalk_downs": 16, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }
L medium  hot       lands 4 to 10, mean 7.8; 37 different sets in 40; smallest whole piece 0.12 km2; in every one: ["savanna"] (428 ms a world)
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
