# Result 1223_133233_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-land @ ecc5410da; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

`game/dialogue/dialogue_context.gd` is still CRLF in all its 312 lines on this branch (since 1f092a55, no word changed).

**For the lane, small but not cosmetic: test_region_plan RGN-H1 is red, the planner calls `pow(` in region_planner.gd:820 and 830 (three times, came with 4a4f80a1).** The rule keeps C-library maths out of the plan because it may round otherwise on Windows than on Linux, and then one seed gives two worlds. All three are squares: `x * x` does it.
The three RGN-D3 digests differ as expected; two runs give the same new values: They may change once more when the squares are written out.
```
seed1_default 1256e20f1b8cec01b6b676cd8e27c5516447b4d92bb9d517f90badac6120e8ae
seed7_default 36486ddbc454716b661f34f450ed3a2ad3313f89082a9a5e10d95c40fd191652
seed424242_tiny_cold f6609fc728447bc7d6f7f10795549ec36e843f65d8c7d46cb2e18156b70fe6d0
```

**test_region_lands: tiny, small and large, 12 seeds, PASS for the first time. Medium, 40 seeds, one row left:** tundra with 0.56 of its country (frozen, seed 22; 0.5 allowed), the same place since cc6e5360. The new rule, no land more than one step of warmth from its world, holds (9 degrees at most) and catches its two planted cases.
**Huge, 40 seeds (left over from the older requests), red rows:** huge cold: worlds differ (11 sets in 40);

**test_region_sweep: red as on the branch's earlier commits and on 5f10b7bc alone** (RES_1223_125532_worldgen.md: older than this work, GT5 has it); this run had three jobs beside it.

3 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_land_of | PASS | 32 | 2.1 | 3 |
| test_region_lands_seeds_12_sizes_tiny_small_large | PASS | 94 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_huge | **red** | 165 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_medium | **red** | 104 | 1.9 | 3 |
| test_region_plan | **red** | 59 | 1.9 | 3 |
| test_region_plan.run2 | **red** | 58 | 1.9 | 3 |
| test_region_sites | PASS | 194 | 2.8 | 3 |
| test_region_sweep | **red** | 389 | 3.8 | 3 |

test_region_lands_seeds_40_sizes_huge:
```
FAIL huge cold: worlds differ (11 sets in 40)
SUMMARY 1 FAILED (200 worlds)
```

test_region_lands_seeds_40_sizes_medium:
```
FAIL no land takes half a country of five lands and more: 0.56 (tundra in medium frozen seed 22)
SUMMARY 1 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 1256e20f1b8cec01b6b676cd8e27c5516447b4d92bb9d517f90badac6120e8ae
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got 36486ddbc454716b661f34f450ed3a2ad3313f89082a9a5e10d95c40fd191652
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got f6609fc728447bc7d6f7f10795549ec36e843f65d8c7d46cb2e18156b70fe6d0
  [FAIL] [RGN-H1] planner sources: no raw RNG, clock, OS, files, scene tree, C-library maths or registry nouns -- region_planner.gd:pow( region_planner.gd:pow( region_planner.gd:pow( 
```

test_region_plan.run2:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 1256e20f1b8cec01b6b676cd8e27c5516447b4d92bb9d517f90badac6120e8ae
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got 36486ddbc454716b661f34f450ed3a2ad3313f89082a9a5e10d95c40fd191652
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got f6609fc728447bc7d6f7f10795549ec36e843f65d8c7d46cb2e18156b70fe6d0
  [FAIL] [RGN-H1] planner sources: no raw RNG, clock, OS, files, scene tree, C-library maths or registry nouns -- region_planner.gd:pow( region_planner.gd:pow( region_planner.gd:pow( 
```

test_region_sweep:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 319 looks (0 misses) and so was the ground 250 m ahead (125 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 451 looks (0 misses) and so was the ground 250 m ahead (95 misses)
FAIL static memory is back where it began: 2122 MB before, 2662 MB at the peak of the sweep, 2173 MB after
REGION SWEEP: 3 FAILED
```

test_region_lands_seeds_12_sizes_tiny_small_large, all L, T, W, Q and S lines:
```
L tiny    frozen    lands 3 to 4, mean 3.8; 2 different sets in 12; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (172 ms a world)
L         { "crystal_barrens": 9, "glacier": 12, "taiga": 12, "tundra": 12 }
L tiny    cold      lands 6 to 7, mean 6.4; 11 different sets in 12; smallest whole piece 0.14 km2; in every one: ["glacier", "taiga"] (275 ms a world)
L         { "birch_hills": 9, "crystal_barrens": 9, "fen": 3, "glacier": 12, "pine_upland": 10, "taiga": 12, "tundra": 11, "highland_moor": 8, "alpine": 2, "necropolis_plain": 1 }
L tiny    temperate lands 6 to 7, mean 6.6; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (250 ms a world)
L         { "deepwood": 2, "fungal_forest": 4, "highland_moor": 7, "karst": 4, "pine_upland": 10, "temperate_meadow": 12, "witchwood": 4, "fen": 2, "birch_hills": 8, "mixed_forest": 8, "steppe": 4, "taiga": 1, "blossom_vale": 2, "crystal_barrens": 2, "necropolis_plain": 4, "lakeland": 3, "ashlands": 2 }
L tiny    warm      lands 6 to 8, mean 6.7; 11 different sets in 12; smallest whole piece 0.13 km2; in every one: ["karst", "olive_terraces"] (210 ms a world)
L         { "ashlands": 4, "blossom_vale": 2, "deepwood": 2, "fungal_forest": 8, "karst": 12, "laurel_forest": 7, "olive_terraces": 12, "jungle": 1, "necropolis_plain": 6, "badlands": 3, "redrock_canyon": 3, "savanna": 6, "steppe": 8, "oasis": 1, "obsidian_fields": 1, "mixed_forest": 1, "cactus_scrub": 1, "chalk_downs": 1, "crystal_barrens": 1 }
L tiny    hot       lands 5 to 8, mean 6.2; 12 different sets in 12; smallest whole piece 0.14 km2; in every one: ["savanna"] (234 ms a world)
L         { "ashlands": 2, "cactus_scrub": 10, "jungle": 6, "karst": 10, "laurel_forest": 4, "savanna": 12, "obsidian_fields": 5, "badlands": 3, "desert_dunes": 5, "redrock_canyon": 8, "oasis": 2, "crystal_barrens": 5, "olive_terraces": 2 }
L small   frozen    lands 3 to 5, mean 3.9; 4 different sets in 12; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (240 ms a world)
L         { "crystal_barrens": 9, "glacier": 12, "taiga": 12, "tundra": 12, "alpine": 2 }
L small   cold      lands 6 to 8, mean 7.2; 9 different sets in 12; smallest whole piece 0.13 km2; in every one: ["taiga", "tundra"] (349 ms a world)
L         { "birch_hills": 10, "crystal_barrens": 9, "fen": 3, "glacier": 11, "highland_moor": 9, "pine_upland": 10, "taiga": 12, "tundra": 12, "alpine": 9, "necropolis_plain": 2 }
L small   temperate lands 7 to 8, mean 7.6; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (413 ms a world)
L         { "deepwood": 4, "fungal_forest": 3, "highland_moor": 10, "karst": 9, "mixed_forest": 6, "pine_upland": 9, "temperate_meadow": 12, "witchwood": 5, "fen": 3, "alpine": 4, "birch_hills": 8, "steppe": 4, "crystal_barrens": 3, "blossom_vale": 1, "necropolis_plain": 3, "chalk_downs": 1, "lakeland": 3, "ashlands": 3 }
L small   warm      lands 7 to 9, mean 7.5; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["karst", "olive_terraces"] (362 ms a world)
L         { "ashlands": 7, "blossom_vale": 3, "deepwood": 2, "fungal_forest": 7, "karst": 12, "laurel_forest": 10, "olive_terraces": 12, "jungle": 1, "badlands": 4, "chalk_downs": 3, "savanna": 9, "steppe": 9, "crystal_barrens": 2, "necropolis_plain": 4, "oasis": 1, "obsidian_fields": 1, "redrock_canyon": 2, "cactus_scrub": 1 }
L small   hot       lands 6 to 8, mean 7.0; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["savanna"] (342 ms a world)
L         { "cactus_scrub": 10, "crystal_barrens": 6, "jungle": 6, "karst": 10, "laurel_forest": 5, "olive_terraces": 9, "savanna": 12, "obsidian_fields": 6, "badlands": 4, "desert_dunes": 5, "redrock_canyon": 8, "ashlands": 2, "oasis": 1 }
L large   frozen    lands 4 to 5, mean 4.5; 3 different sets in 12; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (296 ms a world)
L         { "alpine": 9, "crystal_barrens": 9, "glacier": 12, "taiga": 12, "tundra": 12 }
L large   cold      lands 7 to 10, mean 8.8; 7 different sets in 12; smallest whole piece 0.15 km2; in every one: ["birch_hills", "glacier", "highland_moor", "taiga", "tundra"] (521 ms a world)
L         { "alpine": 11, "birch_hills": 12, "crystal_barrens": 9, "fen": 5, "glacier": 12, "highland_moor": 12, "lakeland": 5, "pine_upland": 11, "taiga": 12, "tundra": 12, "necropolis_plain": 4 }
L large   temperate lands 9 to 10, mean 9.6; 12 different sets in 12; smallest whole piece 0.13 km2; in every one: ["pine_upland", "temperate_meadow"] (602 ms a world)
L         { "alpine": 7, "deepwood": 7, "fungal_forest": 6, "highland_moor": 11, "karst": 11, "lakeland": 4, "mixed_forest": 6, "pine_upland": 12, "temperate_meadow": 12, "witchwood": 4, "birch_hills": 10, "fen": 2, "necropolis_plain": 4, "badlands": 1, "steppe": 5, "crystal_barrens": 4, "blossom_vale": 4, "taiga": 2, "ashlands": 2, "chalk_downs": 1 }
L large   warm      lands 9 to 11, mean 9.7; 12 different sets in 12; smallest whole piece 0.14 km2; in every one: ["karst"] (690 ms a world)
L         { "ashlands": 8, "blossom_vale": 8, "deepwood": 2, "fungal_forest": 9, "jungle": 2, "karst": 12, "laurel_forest": 10, "olive_terraces": 11, "pine_upland": 6, "steppe": 11, "savanna": 10, "badlands": 5, "cactus_scrub": 1, "chalk_downs": 5, "crystal_barrens": 4, "highland_moor": 4, "necropolis_plain": 1, "oasis": 1, "redrock_canyon": 3, "obsidian_fields": 1, "mixed_forest": 1, "birch_hills": 1 }
L large   hot       lands 8 to 11, mean 9.3; 11 different sets in 12; smallest whole piece 0.14 km2; in every one: ["karst", "savanna"] (641 ms a world)
L         { "ashlands": 5, "cactus_scrub": 11, "fungal_forest": 3, "jungle": 11, "karst": 12, "laurel_forest": 9, "olive_terraces": 11, "redrock_canyon": 11, "savanna": 12, "crystal_barrens": 4, "badlands": 7, "desert_dunes": 8, "obsidian_fields": 5, "oasis": 3 }
T alpine             frozen 11  cold 22  temperate 11  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 7  warm 19  hot 9
T badlands           frozen 0  cold 0  temperate 1  warm 12  hot 14
T birch_hills        frozen 0  cold 31  temperate 26  warm 1  hot 0
T blossom_vale       frozen 0  cold 0  temperate 7  warm 13  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 3  hot 31
T chalk_downs        frozen 0  cold 0  temperate 2  warm 9  hot 0
T crystal_barrens    frozen 27  cold 27  temperate 9  warm 7  hot 15
T deepwood           frozen 0  cold 0  temperate 13  warm 6  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 18
T fen                frozen 0  cold 11  temperate 7  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 13  warm 24  hot 3
T glacier            frozen 36  cold 35  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 29  temperate 28  warm 4  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 4  hot 23
T karst              frozen 0  cold 0  temperate 24  warm 36  hot 32
T lakeland           frozen 0  cold 5  temperate 10  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 27  hot 18
T mixed_forest       frozen 0  cold 0  temperate 20  warm 2  hot 0
T necropolis_plain   frozen 0  cold 7  temperate 11  warm 11  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 3  hot 16
T olive_terraces     frozen 0  cold 0  temperate 0  warm 35  hot 22
T pine_upland        frozen 0  cold 31  temperate 31  warm 6  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 8  hot 27
T savanna            frozen 0  cold 0  temperate 0  warm 25  hot 36
T steppe             frozen 0  cold 0  temperate 13  warm 28  hot 0
T taiga              frozen 36  cold 36  temperate 3  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 36  warm 0  hot 0
T tundra             frozen 36  cold 35  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 13  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [14, 0, 0], "cold": [16, 10, 3], "temperate": [26, 7, 10], "warm": [16, 0, 0], "hot": [12, 0, 0] }
```

test_region_lands_seeds_40_sizes_huge, all L, T, W, Q and S lines:
```
L huge    frozen    lands 3 to 6, mean 4.5; 5 different sets in 40; smallest whole piece 0.11 km2; in every one: ["glacier", "taiga", "tundra"] (450 ms a world)
L         { "alpine": 29, "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "skyshard_reach": 3 }
L huge    cold      lands 7 to 11, mean 8.7; 11 different sets in 40; smallest whole piece 0.13 km2; in every one: ["alpine", "birch_hills", "glacier", "highland_moor", "pine_upland", "taiga", "tundra"] (634 ms a world)
L         { "alpine": 40, "birch_hills": 40, "crystal_barrens": 26, "fen": 13, "glacier": 40, "highland_moor": 40, "lakeland": 18, "pine_upland": 40, "taiga": 40, "tundra": 40, "necropolis_plain": 9, "skyshard_reach": 3 }
L huge    temperate lands 11 to 12, mean 11.1; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["pine_upland", "temperate_meadow"] (772 ms a world)
L         { "alpine": 36, "deepwood": 30, "fen": 10, "fungal_forest": 28, "highland_moor": 39, "karst": 38, "lakeland": 9, "necropolis_plain": 14, "pine_upland": 40, "taiga": 27, "temperate_meadow": 40, "blossom_vale": 12, "steppe": 29, "badlands": 10, "birch_hills": 28, "mixed_forest": 18, "ashlands": 9, "crystal_barrens": 10, "chalk_downs": 10, "redrock_canyon": 1, "skyshard_reach": 3, "obsidian_fields": 1, "witchwood": 1 }
L huge    warm      lands 11 to 12, mean 11.2; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["karst"] (712 ms a world)
L         { "ashlands": 16, "birch_hills": 13, "deepwood": 6, "fungal_forest": 25, "highland_moor": 27, "jungle": 6, "karst": 40, "laurel_forest": 37, "olive_terraces": 37, "pine_upland": 36, "steppe": 38, "blossom_vale": 11, "mixed_forest": 1, "obsidian_fields": 9, "savanna": 36, "badlands": 25, "cactus_scrub": 15, "chalk_downs": 9, "desert_dunes": 9, "redrock_canyon": 28, "crystal_barrens": 9, "oasis": 5, "lakeland": 5, "necropolis_plain": 1, "skyshard_reach": 3, "fen": 1 }
L huge    hot       lands 7 to 12, mean 9.8; 26 different sets in 40; smallest whole piece 0.13 km2; in every one: ["cactus_scrub", "karst", "olive_terraces", "redrock_canyon", "savanna"] (875 ms a world)
L         { "ashlands": 10, "cactus_scrub": 40, "fungal_forest": 7, "jungle": 34, "karst": 40, "laurel_forest": 35, "olive_terraces": 40, "redrock_canyon": 40, "savanna": 40, "badlands": 36, "obsidian_fields": 14, "desert_dunes": 34, "crystal_barrens": 11, "oasis": 10, "skyshard_reach": 3 }
T alpine             frozen 29  cold 40  temperate 36  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 16  hot 10
T badlands           frozen 0  cold 0  temperate 10  warm 25  hot 36
T birch_hills        frozen 0  cold 40  temperate 28  warm 13  hot 0
T blossom_vale       frozen 0  cold 0  temperate 12  warm 11  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 15  hot 40
T chalk_downs        frozen 0  cold 0  temperate 10  warm 9  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 10  warm 9  hot 11
T deepwood           frozen 0  cold 0  temperate 30  warm 6  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 9  hot 34
T fen                frozen 0  cold 13  temperate 10  warm 1  hot 0
T fungal_forest      frozen 0  cold 0  temperate 28  warm 25  hot 7
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 40  temperate 39  warm 27  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 6  hot 34
T karst              frozen 0  cold 0  temperate 38  warm 40  hot 40
T lakeland           frozen 0  cold 18  temperate 9  warm 5  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 37  hot 35
T mixed_forest       frozen 0  cold 0  temperate 18  warm 1  hot 0
T necropolis_plain   frozen 0  cold 9  temperate 14  warm 1  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 1  warm 9  hot 14
T olive_terraces     frozen 0  cold 0  temperate 0  warm 37  hot 40
T pine_upland        frozen 0  cold 40  temperate 40  warm 36  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 1  warm 28  hot 40
T savanna            frozen 0  cold 0  temperate 0  warm 36  hot 40
T steppe             frozen 0  cold 0  temperate 29  warm 38  hot 0
T taiga              frozen 40  cold 40  temperate 27  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 40  warm 0  hot 0
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 1  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [17, 0, 0], "cold": [23, 12, 16], "temperate": [32, 10, 9], "warm": [23, 1, 5], "hot": [13, 0, 0] }
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (243 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }
L medium  cold      lands 6 to 9, mean 8.1; 17 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (417 ms a world)
L         { "alpine": 39, "birch_hills": 38, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 30, "pine_upland": 39, "taiga": 40, "tundra": 40, "lakeland": 9, "necropolis_plain": 8, "skyshard_reach": 3 }
L medium  temperate lands 7 to 10, mean 8.6; 38 different sets in 40; smallest whole piece 0.12 km2; in every one: ["temperate_meadow"] (456 ms a world)
L         { "alpine": 15, "deepwood": 13, "fen": 11, "fungal_forest": 11, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 35, "birch_hills": 30, "steppe": 22, "blossom_vale": 13, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 7, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }
L medium  warm      lands 7 to 11, mean 8.7; 37 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "olive_terraces"] (400 ms a world)
L         { "ashlands": 19, "blossom_vale": 18, "deepwood": 7, "fungal_forest": 23, "jungle": 6, "karst": 40, "laurel_forest": 36, "mixed_forest": 4, "olive_terraces": 40, "badlands": 18, "cactus_scrub": 10, "chalk_downs": 16, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }
L medium  hot       lands 4 to 10, mean 7.8; 37 different sets in 40; smallest whole piece 0.12 km2; in every one: ["savanna"] (415 ms a world)
L         { "ashlands": 13, "cactus_scrub": 35, "jungle": 20, "karst": 36, "laurel_forest": 20, "olive_terraces": 35, "savanna": 40, "obsidian_fields": 15, "badlands": 22, "desert_dunes": 23, "redrock_canyon": 31, "oasis": 13, "crystal_barrens": 7, "skyshard_reach": 3 }
T alpine             frozen 13  cold 39  temperate 15  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 19  hot 13
T badlands           frozen 0  cold 0  temperate 4  warm 18  hot 22
T birch_hills        frozen 0  cold 38  temperate 30  warm 1  hot 0
T blossom_vale       frozen 0  cold 0  temperate 13  warm 18  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 10  hot 35
T chalk_downs        frozen 0  cold 0  temperate 11  warm 16  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 4  warm 6  hot 7
T deepwood           frozen 0  cold 0  temperate 13  warm 7  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 23
T fen                frozen 0  cold 10  temperate 11  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 11  warm 23  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 30  temperate 35  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 6  hot 20
T karst              frozen 0  cold 0  temperate 28  warm 40  hot 36
T lakeland           frozen 0  cold 9  temperate 7  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 36  hot 20
T mixed_forest       frozen 0  cold 0  temperate 24  warm 4  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 12  warm 6  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 4  hot 15
T olive_terraces     frozen 0  cold 0  temperate 0  warm 40  hot 35
T pine_upland        frozen 0  cold 39  temperate 35  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 18  hot 31
T savanna            frozen 0  cold 0  temperate 0  warm 34  hot 40
T steppe             frozen 0  cold 0  temperate 22  warm 33  hot 0
T taiga              frozen 40  cold 40  temperate 8  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 40  warm 0  hot 0
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 9  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [12, 0, 0], "cold": [16, 8, 6], "temperate": [24, 10, 6], "warm": [16, 0, 0], "hot": [7, 0, 0] }
```
