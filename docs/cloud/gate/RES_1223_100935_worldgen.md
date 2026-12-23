# Result 1223_100935_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 7c1422a05; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_region_lands parses and is red, 13 rows (80 worlds, 8 seeds): counts from fixed seeds, so load has no part in it.** The bar is 5 lands in a tiny world and 7 in every other (the message prints the number found, not the bar: "at least 6 lands" means 6 where 7 are wanted). Tiny misses it in frozen, cold and hot; medium in all five climates (frozen 3, cold 4 to 5, temperate and warm 6, hot 5 to 6). Frozen worlds are one and the same set in all 8 seeds, cold ones two sets. The smallest whole piece is 0.07 km2 (highland_moor, tiny temperate, seed 5; bar 0.1). Nine lands come in none of the 80 worlds: alpine, badlands, cactus_scrub, chalk_downs, desert_dunes, fen, lakeland, redrock_canyon, steppe. The 40 seeds a size follow below.

**test_region_plan: four rows red.** Three are the RGN-D3 digests (seed1_default, seed7_default, seed424242_tiny_cold), which a new choice of lands is bound to change; the new values stand below, not blessed here. The fourth is of the plan itself: RGN-F1, a cold world has 5 lands and an automatic count wants at least 6, the same shortage as in test_region_lands. A second run and one on the parent d3f1b978 follow.

**40 seeds a size say the same.** Huge worlds hold no more lands than medium ones (frozen 3, cold from 4, warm and hot from 5; only temperate reaches 7), though the commit means the number to follow the size. In 200 huge and 200 medium worlds alike these never come: alpine, badlands, cactus_scrub, chalk_downs, desert_dunes, lakeland, redrock_canyon (steppe comes in medium only).

Over all 1000 worlds of 40 seeds and five sizes, six lands never come: alpine, badlands, cactus_scrub, desert_dunes, lakeland, redrock_canyon.

**On the parent d3f1b978 test_region_plan is green; on 7c1422a0 it is red twice with the same four rows: all four come with this commit.**

2 pass, 8 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands | **red** | 47 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_huge | **red** | 175 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_large | **red** | 127 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_medium | **red** | 91 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_small | **red** | 94 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_tiny | **red** | 80 | 1.9 | 3 |
| test_region_plan | **red** | 68 | 1.9 | 3 |
| test_region_plan.run2 | **red** | 59 | 1.9 | 3 |
| test_region_plan_on_base_d3f1b978f | PASS | 60 | 1.9 | 3 |
| test_region_sites | PASS | 219 | 2.8 | 3 |

test_region_lands:
```
FAIL tiny frozen: at least 3 lands
FAIL tiny frozen: worlds differ (1 sets in 8)
FAIL tiny cold: at least 4 lands
FAIL tiny cold: worlds differ (2 sets in 8)
FAIL tiny hot: at least 4 lands
FAIL medium frozen: at least 3 lands
FAIL medium frozen: worlds differ (1 sets in 8)
FAIL medium cold: at least 4 lands
FAIL medium cold: worlds differ (2 sets in 8)
FAIL medium temperate: at least 6 lands
FAIL medium warm: at least 6 lands
FAIL medium hot: at least 5 lands
FAIL the smallest land's whole piece is 0.07 km2 (highland_moor in tiny temperate seed 5)
SUMMARY 13 FAILED (80 worlds)
```

test_region_lands_seeds_40_sizes_huge:
```
FAIL huge frozen: at least 3 lands
FAIL huge frozen: worlds differ (2 sets in 40)
FAIL huge cold: at least 4 lands
FAIL huge cold: worlds differ (4 sets in 40)
FAIL huge warm: at least 5 lands
FAIL huge hot: at least 5 lands
FAIL huge hot: worlds differ (13 sets in 40)
FAIL every land that needs no coast comes somewhere; never: ["alpine", "badlands", "cactus_scrub", "chalk_downs", "desert_dunes", "lakeland", "redrock_canyon", "steppe"]
SUMMARY 8 FAILED (200 worlds)
```

test_region_lands_seeds_40_sizes_large:
```
FAIL large frozen: at least 3 lands
FAIL large frozen: worlds differ (2 sets in 40)
FAIL large cold: at least 4 lands
FAIL large cold: worlds differ (5 sets in 40)
FAIL large temperate: at least 6 lands
FAIL large warm: at least 6 lands
FAIL large hot: at least 5 lands
FAIL large hot: worlds differ (12 sets in 40)
FAIL every land that needs no coast comes somewhere; never: ["alpine", "badlands", "cactus_scrub", "chalk_downs", "desert_dunes", "lakeland", "redrock_canyon", "steppe"]
SUMMARY 9 FAILED (200 worlds)
```

test_region_lands_seeds_40_sizes_medium:
```
FAIL medium frozen: at least 3 lands
FAIL medium frozen: worlds differ (1 sets in 40)
FAIL medium cold: at least 4 lands
FAIL medium cold: worlds differ (4 sets in 40)
FAIL medium temperate: at least 6 lands
FAIL medium warm: at least 6 lands
FAIL medium warm: worlds differ (15 sets in 40)
FAIL medium hot: at least 4 lands
FAIL medium hot: worlds differ (9 sets in 40)
FAIL every land that needs no coast comes somewhere; never: ["alpine", "badlands", "cactus_scrub", "chalk_downs", "desert_dunes", "lakeland", "redrock_canyon"]
FAIL the smallest land's whole piece is 0.07 km2 (karst in medium warm seed 25)
SUMMARY 11 FAILED (200 worlds)
```

test_region_lands_seeds_40_sizes_small:
```
FAIL small frozen: at least 3 lands
FAIL small frozen: worlds differ (1 sets in 40)
FAIL small cold: at least 4 lands
FAIL small cold: worlds differ (3 sets in 40)
FAIL small temperate: at least 6 lands
FAIL small warm: at least 6 lands
FAIL small warm: worlds differ (19 sets in 40)
FAIL small hot: at least 4 lands
FAIL small hot: worlds differ (10 sets in 40)
FAIL every land that needs no coast comes somewhere; never: ["alpine", "badlands", "cactus_scrub", "chalk_downs", "desert_dunes", "lakeland", "redrock_canyon"]
FAIL the smallest land's whole piece is 0.04 km2 (karst in small warm seed 25)
SUMMARY 11 FAILED (200 worlds)
```

test_region_lands_seeds_40_sizes_tiny:
```
FAIL tiny frozen: at least 3 lands
FAIL tiny frozen: worlds differ (1 sets in 40)
FAIL tiny cold: at least 4 lands
FAIL tiny cold: worlds differ (4 sets in 40)
FAIL tiny hot: at least 4 lands
FAIL tiny hot: worlds differ (10 sets in 40)
FAIL every land that needs no coast comes somewhere; never: ["alpine", "badlands", "cactus_scrub", "desert_dunes", "lakeland", "redrock_canyon"]
FAIL the smallest land's whole piece is 0.04 km2 (laurel_forest in tiny warm seed 26)
SUMMARY 8 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got a6fd4838a1af4186d94e6bf2f9fe41fb1660e4599e1dfd0e5332ee354a2b4643
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got a1100c56d90902530fff197401d75892573fef9f0e8e9153b2d2bf1dfaf940cd
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got c64c58e68a215344fd667572806e34df67bdd2c69dcff014cc4653a7ac1c55c4
  [FAIL] [RGN-F1] world.climate cold: a valid plan that differs from the others -- ["biomes: 5 biomes, an automatic count wants at least 6"]
```

test_region_plan.run2:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got a6fd4838a1af4186d94e6bf2f9fe41fb1660e4599e1dfd0e5332ee354a2b4643
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got a1100c56d90902530fff197401d75892573fef9f0e8e9153b2d2bf1dfaf940cd
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got c64c58e68a215344fd667572806e34df67bdd2c69dcff014cc4653a7ac1c55c4
  [FAIL] [RGN-F1] world.climate cold: a valid plan that differs from the others -- ["biomes: 5 biomes, an automatic count wants at least 6"]
```

test_region_lands_seeds_40_sizes_huge, all L, T, W, Q and S lines:
```
L huge    frozen    lands 3 to 4, mean 3.1; 2 different sets in 40; smallest whole piece 0.17 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (573 ms a world)
L         { "glacier": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3 }
L huge    cold      lands 4 to 6, mean 4.8; 4 different sets in 40; smallest whole piece 0.15 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (715 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3, "fen": 1 }
L huge    temperate lands 7 to 9, mean 7.3; 30 different sets in 40; smallest whole piece 0.13 km2; in every one: ["highland_moor", "pine_upland", "temperate_meadow"] (874 ms a world)
L         { "birch_hills": 36, "deepwood": 11, "highland_moor": 40, "karst": 17, "mixed_forest": 37, "pine_upland": 40, "temperate_meadow": 40, "witchwood": 16, "blossom_vale": 25, "necropolis_plain": 5, "ashlands": 7, "crystal_barrens": 7, "taiga": 4, "fungal_forest": 3, "skyshard_reach": 3 }
L huge    warm      lands 5 to 9, mean 7.0; 23 different sets in 40; smallest whole piece 0.14 km2; in every one: ["karst", "laurel_forest", "temperate_meadow"] (650 ms a world)
L         { "ashlands": 15, "blossom_vale": 21, "fungal_forest": 39, "karst": 40, "laurel_forest": 40, "olive_terraces": 37, "savanna": 22, "temperate_meadow": 40, "crystal_barrens": 12, "obsidian_fields": 2, "necropolis_plain": 6, "skyshard_reach": 3, "deepwood": 2 }
L huge    hot       lands 5 to 7, mean 6.1; 13 different sets in 40; smallest whole piece 0.19 km2; in every one: ["jungle", "karst", "savanna", "temperate_meadow"] (547 ms a world)
L         { "ashlands": 14, "jungle": 40, "karst": 40, "laurel_forest": 39, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 8, "crystal_barrens": 13, "olive_terraces": 6, "skyshard_reach": 3 }
T alpine             frozen 0  cold 0  temperate 0  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 7  warm 15  hot 14
T badlands           frozen 0  cold 0  temperate 0  warm 0  hot 0
T birch_hills        frozen 0  cold 0  temperate 36  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 25  warm 21  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 0  hot 0
T chalk_downs        frozen 0  cold 0  temperate 0  warm 0  hot 0
T crystal_barrens    frozen 0  cold 26  temperate 7  warm 12  hot 13
T deepwood           frozen 0  cold 0  temperate 11  warm 2  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 0
T fen                frozen 0  cold 1  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 3  warm 39  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 40  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 0  hot 40
T karst              frozen 0  cold 0  temperate 17  warm 40  hot 40
T lakeland           frozen 0  cold 0  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 40  hot 39
T mixed_forest       frozen 0  cold 0  temperate 37  warm 0  hot 0
T necropolis_plain   frozen 0  cold 0  temperate 5  warm 6  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 2  hot 8
T olive_terraces     frozen 0  cold 0  temperate 0  warm 37  hot 6
T pine_upland        frozen 0  cold 0  temperate 40  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 0  hot 0
T savanna            frozen 0  cold 0  temperate 0  warm 22  hot 40
T steppe             frozen 0  cold 0  temperate 0  warm 0  hot 0
T taiga              frozen 0  cold 40  temperate 4  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 16  warm 0  hot 0
```

test_region_lands_seeds_40_sizes_large, all L, T, W, Q and S lines:
```
L large   frozen    lands 3 to 4, mean 3.1; 2 different sets in 40; smallest whole piece 0.19 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (329 ms a world)
L         { "glacier": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3 }
L large   cold      lands 4 to 6, mean 4.8; 5 different sets in 40; smallest whole piece 0.15 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (413 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3, "fen": 2 }
L large   temperate lands 6 to 8, mean 6.7; 28 different sets in 40; smallest whole piece 0.14 km2; in every one: ["pine_upland", "temperate_meadow"] (535 ms a world)
L         { "birch_hills": 36, "highland_moor": 38, "karst": 13, "mixed_forest": 35, "pine_upland": 40, "temperate_meadow": 40, "witchwood": 16, "crystal_barrens": 8, "blossom_vale": 20, "deepwood": 9, "necropolis_plain": 5, "ashlands": 2, "skyshard_reach": 3, "taiga": 2, "fungal_forest": 1 }
L large   warm      lands 6 to 8, mean 6.6; 24 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "laurel_forest", "temperate_meadow"] (571 ms a world)
L         { "blossom_vale": 29, "crystal_barrens": 7, "fungal_forest": 37, "karst": 40, "laurel_forest": 40, "olive_terraces": 37, "temperate_meadow": 40, "ashlands": 16, "savanna": 5, "necropolis_plain": 5, "obsidian_fields": 3, "skyshard_reach": 3, "deepwood": 3 }
L large   hot       lands 5 to 7, mean 6.0; 12 different sets in 40; smallest whole piece 0.20 km2; in every one: ["jungle", "karst", "laurel_forest", "savanna", "temperate_meadow"] (602 ms a world)
L         { "ashlands": 15, "jungle": 40, "karst": 40, "laurel_forest": 40, "savanna": 40, "temperate_meadow": 40, "crystal_barrens": 8, "obsidian_fields": 8, "olive_terraces": 4, "skyshard_reach": 3 }
T alpine             frozen 0  cold 0  temperate 0  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 2  warm 16  hot 15
T badlands           frozen 0  cold 0  temperate 0  warm 0  hot 0
T birch_hills        frozen 0  cold 0  temperate 36  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 20  warm 29  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 0  hot 0
T chalk_downs        frozen 0  cold 0  temperate 0  warm 0  hot 0
T crystal_barrens    frozen 0  cold 26  temperate 8  warm 7  hot 8
T deepwood           frozen 0  cold 0  temperate 9  warm 3  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 0
T fen                frozen 0  cold 2  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 1  warm 37  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 38  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 0  hot 40
T karst              frozen 0  cold 0  temperate 13  warm 40  hot 40
T lakeland           frozen 0  cold 0  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 40  hot 40
T mixed_forest       frozen 0  cold 0  temperate 35  warm 0  hot 0
T necropolis_plain   frozen 0  cold 0  temperate 5  warm 5  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 3  hot 8
T olive_terraces     frozen 0  cold 0  temperate 0  warm 37  hot 4
T pine_upland        frozen 0  cold 0  temperate 40  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 0  hot 0
T savanna            frozen 0  cold 0  temperate 0  warm 5  hot 40
T steppe             frozen 0  cold 0  temperate 0  warm 0  hot 0
T taiga              frozen 0  cold 40  temperate 2  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 16  warm 0  hot 0
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 3, mean 3.0; 1 different sets in 40; smallest whole piece 0.10 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (298 ms a world)
L         { "glacier": 40, "temperate_meadow": 40, "tundra": 40 }
L medium  cold      lands 4 to 6, mean 4.7; 4 different sets in 40; smallest whole piece 0.10 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (296 ms a world)
L         { "crystal_barrens": 25, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "fen": 2 }
L medium  temperate lands 6 to 6, mean 6.0; 23 different sets in 40; smallest whole piece 0.09 km2; in every one: ["temperate_meadow"] (363 ms a world)
L         { "birch_hills": 32, "blossom_vale": 15, "deepwood": 7, "highland_moor": 36, "temperate_meadow": 40, "witchwood": 19, "mixed_forest": 34, "pine_upland": 35, "karst": 12, "necropolis_plain": 4, "crystal_barrens": 2, "fungal_forest": 3, "ashlands": 1 }
L medium  warm      lands 6 to 6, mean 6.0; 15 different sets in 40; smallest whole piece 0.07 km2; in every one: ["karst", "laurel_forest", "temperate_meadow"] (301 ms a world)
L         { "ashlands": 11, "blossom_vale": 22, "fungal_forest": 29, "karst": 40, "laurel_forest": 40, "temperate_meadow": 40, "olive_terraces": 35, "savanna": 3, "necropolis_plain": 7, "crystal_barrens": 6, "steppe": 2, "deepwood": 3, "obsidian_fields": 2 }
L medium  hot       lands 4 to 6, mean 5.6; 9 different sets in 40; smallest whole piece 0.14 km2; in every one: ["jungle", "karst", "savanna", "temperate_meadow"] (324 ms a world)
L         { "ashlands": 13, "jungle": 40, "karst": 40, "laurel_forest": 36, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 6, "crystal_barrens": 7, "olive_terraces": 2 }
T alpine             frozen 0  cold 0  temperate 0  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 1  warm 11  hot 13
T badlands           frozen 0  cold 0  temperate 0  warm 0  hot 0
T birch_hills        frozen 0  cold 0  temperate 32  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 15  warm 22  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 0  hot 0
T chalk_downs        frozen 0  cold 0  temperate 0  warm 0  hot 0
T crystal_barrens    frozen 0  cold 25  temperate 2  warm 6  hot 7
T deepwood           frozen 0  cold 0  temperate 7  warm 3  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 0
T fen                frozen 0  cold 2  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 3  warm 29  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 36  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 0  hot 40
T karst              frozen 0  cold 0  temperate 12  warm 40  hot 40
T lakeland           frozen 0  cold 0  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 40  hot 36
T mixed_forest       frozen 0  cold 0  temperate 34  warm 0  hot 0
T necropolis_plain   frozen 0  cold 0  temperate 4  warm 7  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 2  hot 6
T olive_terraces     frozen 0  cold 0  temperate 0  warm 35  hot 2
T pine_upland        frozen 0  cold 0  temperate 35  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 0  hot 0
T savanna            frozen 0  cold 0  temperate 0  warm 3  hot 40
T steppe             frozen 0  cold 0  temperate 0  warm 2  hot 0
T taiga              frozen 0  cold 40  temperate 0  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 19  warm 0  hot 0
```

test_region_lands_seeds_40_sizes_small, all L, T, W, Q and S lines:
```
L small   frozen    lands 3 to 3, mean 3.0; 1 different sets in 40; smallest whole piece 0.06 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (285 ms a world)
L         { "glacier": 40, "temperate_meadow": 40, "tundra": 40 }
L small   cold      lands 4 to 6, mean 4.7; 3 different sets in 40; smallest whole piece 0.11 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (290 ms a world)
L         { "crystal_barrens": 25, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "fen": 3 }
L small   temperate lands 6 to 6, mean 6.0; 24 different sets in 40; smallest whole piece 0.06 km2; in every one: ["temperate_meadow"] (323 ms a world)
L         { "birch_hills": 29, "blossom_vale": 16, "deepwood": 8, "pine_upland": 37, "temperate_meadow": 40, "witchwood": 16, "highland_moor": 35, "mixed_forest": 32, "karst": 16, "necropolis_plain": 3, "crystal_barrens": 6, "fungal_forest": 1, "ashlands": 1 }
L small   warm      lands 6 to 6, mean 6.0; 19 different sets in 40; smallest whole piece 0.04 km2; in every one: ["karst", "temperate_meadow"] (410 ms a world)
L         { "ashlands": 12, "blossom_vale": 24, "fungal_forest": 33, "karst": 40, "laurel_forest": 35, "temperate_meadow": 40, "olive_terraces": 33, "savanna": 3, "necropolis_plain": 6, "deepwood": 3, "crystal_barrens": 5, "steppe": 3, "obsidian_fields": 3 }
L small   hot       lands 4 to 6, mean 5.5; 10 different sets in 40; smallest whole piece 0.10 km2; in every one: ["jungle", "karst", "temperate_meadow"] (294 ms a world)
L         { "ashlands": 16, "jungle": 40, "karst": 40, "laurel_forest": 34, "savanna": 39, "temperate_meadow": 40, "crystal_barrens": 5, "obsidian_fields": 5, "olive_terraces": 3 }
T alpine             frozen 0  cold 0  temperate 0  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 1  warm 12  hot 16
T badlands           frozen 0  cold 0  temperate 0  warm 0  hot 0
T birch_hills        frozen 0  cold 0  temperate 29  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 16  warm 24  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 0  hot 0
T chalk_downs        frozen 0  cold 0  temperate 0  warm 0  hot 0
T crystal_barrens    frozen 0  cold 25  temperate 6  warm 5  hot 5
T deepwood           frozen 0  cold 0  temperate 8  warm 3  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 0
T fen                frozen 0  cold 3  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 1  warm 33  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 35  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 0  hot 40
T karst              frozen 0  cold 0  temperate 16  warm 40  hot 40
T lakeland           frozen 0  cold 0  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 35  hot 34
T mixed_forest       frozen 0  cold 0  temperate 32  warm 0  hot 0
T necropolis_plain   frozen 0  cold 0  temperate 3  warm 6  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 3  hot 5
T olive_terraces     frozen 0  cold 0  temperate 0  warm 33  hot 3
T pine_upland        frozen 0  cold 0  temperate 37  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 0  hot 0
T savanna            frozen 0  cold 0  temperate 0  warm 3  hot 39
T steppe             frozen 0  cold 0  temperate 0  warm 3  hot 0
T taiga              frozen 0  cold 40  temperate 0  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 16  warm 0  hot 0
```

test_region_lands_seeds_40_sizes_tiny, all L, T, W, Q and S lines:
```
L tiny    frozen    lands 3 to 3, mean 3.0; 1 different sets in 40; smallest whole piece 0.08 km2; in every one: ["glacier", "temperate_meadow", "tundra"] (168 ms a world)
L         { "glacier": 40, "temperate_meadow": 40, "tundra": 40 }
L tiny    cold      lands 4 to 6, mean 4.7; 4 different sets in 40; smallest whole piece 0.09 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (244 ms a world)
L         { "crystal_barrens": 25, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "fen": 4 }
L tiny    temperate lands 6 to 6, mean 6.0; 27 different sets in 40; smallest whole piece 0.06 km2; in every one: ["temperate_meadow"] (300 ms a world)
L         { "birch_hills": 31, "blossom_vale": 17, "crystal_barrens": 5, "deepwood": 4, "pine_upland": 32, "temperate_meadow": 40, "fungal_forest": 1, "highland_moor": 34, "mixed_forest": 35, "witchwood": 16, "karst": 17, "necropolis_plain": 2, "ashlands": 3, "chalk_downs": 2, "steppe": 1 }
L tiny    warm      lands 6 to 6, mean 6.0; 20 different sets in 40; smallest whole piece 0.04 km2; in every one: ["karst", "temperate_meadow"] (231 ms a world)
L         { "ashlands": 10, "blossom_vale": 23, "fungal_forest": 32, "karst": 40, "laurel_forest": 36, "temperate_meadow": 40, "crystal_barrens": 7, "olive_terraces": 29, "savanna": 6, "necropolis_plain": 8, "deepwood": 7, "steppe": 1, "obsidian_fields": 1 }
L tiny    hot       lands 4 to 6, mean 5.4; 10 different sets in 40; smallest whole piece 0.07 km2; in every one: ["jungle", "karst", "savanna", "temperate_meadow"] (244 ms a world)
L         { "ashlands": 11, "jungle": 40, "karst": 40, "laurel_forest": 29, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 5, "crystal_barrens": 10, "olive_terraces": 2 }
T alpine             frozen 0  cold 0  temperate 0  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 3  warm 10  hot 11
T badlands           frozen 0  cold 0  temperate 0  warm 0  hot 0
T birch_hills        frozen 0  cold 0  temperate 31  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 17  warm 23  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 0  hot 0
T chalk_downs        frozen 0  cold 0  temperate 2  warm 0  hot 0
T crystal_barrens    frozen 0  cold 25  temperate 5  warm 7  hot 10
T deepwood           frozen 0  cold 0  temperate 4  warm 7  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 0
T fen                frozen 0  cold 4  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 1  warm 32  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 34  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 0  hot 40
T karst              frozen 0  cold 0  temperate 17  warm 40  hot 40
T lakeland           frozen 0  cold 0  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 36  hot 29
T mixed_forest       frozen 0  cold 0  temperate 35  warm 0  hot 0
T necropolis_plain   frozen 0  cold 0  temperate 2  warm 8  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 1  hot 5
T olive_terraces     frozen 0  cold 0  temperate 0  warm 29  hot 2
T pine_upland        frozen 0  cold 0  temperate 32  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 0  hot 0
T savanna            frozen 0  cold 0  temperate 0  warm 6  hot 40
T steppe             frozen 0  cold 0  temperate 1  warm 1  hot 0
T taiga              frozen 0  cold 40  temperate 0  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 16  warm 0  hot 0
```
