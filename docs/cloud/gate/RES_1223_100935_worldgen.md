# Result 1223_100935_worldgen (part, 6 to come, 10:21 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 7c1422a05; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_region_lands parses and is red, 13 rows (80 worlds, 8 seeds): counts from fixed seeds, so load has no part in it.** The bar is 5 lands in a tiny world and 7 in every other (the message prints the number found, not the bar: "at least 6 lands" means 6 where 7 are wanted). Tiny misses it in frozen, cold and hot; medium in all five climates (frozen 3, cold 4 to 5, temperate and warm 6, hot 5 to 6). Frozen worlds are one and the same set in all 8 seeds, cold ones two sets. The smallest whole piece is 0.07 km2 (highland_moor, tiny temperate, seed 5; bar 0.1). Nine lands come in none of the 80 worlds: alpine, badlands, cactus_scrub, chalk_downs, desert_dunes, fen, lakeland, redrock_canyon, steppe. The 40 seeds a size follow below.

**test_region_plan: four rows red.** Three are the RGN-D3 digests (seed1_default, seed7_default, seed424242_tiny_cold), which a new choice of lands is bound to change; the new values stand below, not blessed here. The fourth is of the plan itself: RGN-F1, a cold world has 5 lands and an automatic count wants at least 6, the same shortage as in test_region_lands. A second run and one on the parent d3f1b978 follow.

1 pass, 3 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands | **red** | 47 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_huge | **red** | 175 | 1.9 | 3 |
| test_region_plan | **red** | 68 | 1.9 | 3 |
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

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got a6fd4838a1af4186d94e6bf2f9fe41fb1660e4599e1dfd0e5332ee354a2b4643
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got a1100c56d90902530fff197401d75892573fef9f0e8e9153b2d2bf1dfaf940cd
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got c64c58e68a215344fd667572806e34df67bdd2c69dcff014cc4653a7ac1c55c4
  [FAIL] [RGN-F1] world.climate cold: a valid plan that differs from the others -- ["biomes: 5 biomes, an automatic count wants at least 6"]
```

test_region_lands_seeds_40_sizes_huge, all L and T lines:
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
