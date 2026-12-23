# Result 1223_140704_worldgen (part, 5 to come, 14:27 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 6c4a625e7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**theme_lint: 8 findings groups in 6 files, the same files as on 83245ec2, none new by this commit:** `nature/plant_meshes.gd` (9 "dwarf", 2 "iron", 5 colours), `nature/cave_plants.gd` 16 to 27 (9 colours), `foliage/voxel_flora_bank.gd:47` ("witch"), `grammar/valley_site_plan.gd` (one "barrow" over its baseline), `region_biome_look.gd` 186 and 249, `region_pager.gd` 3091 and 3120. land_lint is green.
op_lint green, test_settlement_people green.

**test_region_lands, medium, 40 seeds, two red rows:** the old one, tundra with 0.56 of its country (frozen, seed 22), and one that ecc5410d did not have: a warm world with only 6 lands (7 wanted; 8.4 on the mean). It came after ecc5410d, most likely with c2b7f20c, by whose rule "a world with room for every land does without one or two". The squares are written out: no pow() in the planner any more.
**test_region_plan: only the three RGN-D3 digests differ; RGN-H1 is green again.** Values below, a second run follows.

**test_home_land_climate PASS, the frozen mill's bay has its ice. But plant=thin PASSES too, and it must fail:** every line of the two runs is the same, the count of places that bear among them. The plant shifts only the first ice box by 40 m, and that box seems not to lie in the patch the test looks at. A scratch copy that shifts all boxes follows, to see whether the row can bite at all.
**test_region_lands huge, 40 seeds: PASS. test_land_of: PASS.**
**test_settlement_actors: the three known rows, nobody walks from 07:00 to 08:00 in seeds 1 and 4;** the duty branch's 3a37f108 says it mends that (1223_140739).

**test_biome_looks: the same two borders as on 730700ce, not mended and not new** (fen / deepwood at (444, 374), mixed_forest / witchwood at (-656, -246)): RES_1223_132051_worldgen.md.

**test_settlement_tiers, two places, the known ones of ecc5410d:** settlement_hamlet_2_b3's door does not face its street, seeds 1 and 3; mended on the forms branch 58325f1f (there the chapel faces the yard), which is not in this one.

**test_biome_flora: savanna and deepwood are mended; left are steppe with 43 plants in a tree's foot (under 40 wanted), the border row D (3 switches in 160 m, 4 wanted) and the two pins.** Which commit moved the pins: the runs with digest_only=1 give, for the scatter (pin 7f492a19a507ede5/11085),

| commit | flora scatter |
|---|---|
| ca6844cd^ (7eb64182) | 43b1a745af026ff2/11263 |
| ca6844cd | 43b1a745af026ff2/11263 |
| cc6e5360 | e498e3d9fef9d67e/11267 |
| 759862c3 | 43b1a745af026ff2/11263 |
| 6c4a625e | 43b1a745af026ff2/11263 |

**None of the four moved it: it had moved before ca6844cd^ already, and on the line of cc6e5360 too, otherwise.** The pin 7f492a19 was measured on claude/prod-nature-bark; 7eb64182 has that branch merged with the far ground (d3e67d8d). Two more runs follow, at aecbc483 (nature-bark as it was merged) and at the merge d3e67d8d.

12 pass, 8 not; SCRIPT ERROR 0; leaks at exit: test_home_land_climate, test_home_land_climate_SCRATCH_all_ice_moved, test_home_land_climate_plant_thin

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| land_lint | PASS | 4 | 0 | 1 |
| op_lint | PASS | 83 | 1.2 | 0 |
| test_biome_flora | **red** | 346 | 2.7 | 3 |
| test_biome_flora_digest_only_1.at_6c4a625e | PASS | 86 | 2.6 | 3 |
| test_biome_flora_digest_only_1.at_759862c3d | PASS | 96 | 2.6 | 3 |
| test_biome_flora_digest_only_1.at_ca6844cd0 | PASS | 100 | 2.6 | 3 |
| test_biome_flora_digest_only_1.at_ca6844cd0_parent | PASS | 100 | 2.6 | 3 |
| test_biome_flora_digest_only_1.at_cc6e53607 | PASS | 99 | 2.6 | 3 |
| test_biome_looks | **red** | 91 | 1.9 | 3 |
| test_home_land_climate | PASS | 405 | 3.3 | 3 |
| test_home_land_climate_SCRATCH_all_ice_moved | **red** | 348 | 3.3 | 3 |
| test_home_land_climate_plant_thin | PASS | 408 | 3.3 | 3 |
| test_land_of | PASS | 32 | 2.1 | 3 |
| test_region_lands_seeds_40_sizes_huge | PASS | 170 | 1.9 | 3 |
| test_region_lands_seeds_40_sizes_medium | **red** | 97 | 1.9 | 2 |
| test_region_plan | **red** | 59 | 1.9 | 3 |
| test_settlement_actors | **red** | 72 | 1.9 | 3 |
| test_settlement_people | PASS | 75 | 1.9 | 3 |
| test_settlement_tiers | **red** | 267 | 2.0 | 3 |
| theme_lint | **red** | 5 | 0.0 | 2 |

test_biome_flora:
```
FAIL A Belorgard's flora scatter and shared variants unchanged (43b1a745af026ff2/11263, expected 7f492a19a507ede5/11085)
FAIL A the woods the game plants in Belorgard unchanged (829c40999256fe37/6244, expected 95c874e9e4693f04/6060)
FAIL A2 steppe: every plant stands where the temperate one does (3817 of 6244, 43 in a tree's foot)
FAIL D every border interfingers: along the border's middle the draws switch biome at least 4 times in 160 m (fewest 3)
FAILS 4
```

test_biome_looks:
```
FAIL border fen/deepwood: near monotone (worst step back 84 %)
FAIL border mixed_forest/witchwood: the colour changes over >= 20 m (13 m)
FAIL: 29 passed, 2 failed
```

test_home_land_climate_SCRATCH_all_ice_moved:
```
FAIL it bears where the water stands still (3 places) and nowhere on the river (9246); wrong in 1018
SUMMARY 1 FAILED
```

test_region_lands_seeds_40_sizes_medium:
```
FAIL medium warm: 6 lands and more where there is ground for more, 8.4 on the mean (7 and 7 wanted)
FAIL no land takes half a country of five lands and more: 0.56 (tundra in medium frozen seed 22)
SUMMARY 2 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 6f5ebe1bda2909479b9ddce1dd3ef402dff7f00824e124002b233b63decf8b40
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got b8821ecd7f58bb3c1ee67de65849d53391282c832162f8dd30707c9096d86d24
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got 443ed622e825753ebc30599a8ae994c667de4a56815b19a7459c51871b6887a2
```

test_settlement_actors:
```
FAIL seed 1: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL seed 4: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL planted: a net without links leaves walkers off the streets ()
FAILED (3)
```

test_settlement_tiers:
```
FAIL every town, city and metropolis of seeds 1 to 4 is sound (2 faults)
```

theme_lint:
```
ERROR   T01 game/world/nature/plant_meshes.gd:225: rule 'iron' (2 rule findings, baseline 0). a fantasy rule (coin, metal, feudal rank, wheel...) in code: make it a theme data entry read through ThemeData.table() (game/themes/theme_data.gd), or key the code off a neutral role id. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:1000: rule 'iron' (2 rule findings, baseline 0). a fantasy rule (coin, metal, feudal rank, wheel...) in code: make it a theme data entry read through ThemeData.table() (game/themes/theme_data.gd), or key the code off a neutral role id. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:556: palette '#8a9a88' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:587: palette '#8a9a58' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:595: palette '#7a8a4a' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:691: palette '#a08a40' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:732: palette '#a0ac8c' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/region/region_biome_look.gd:186: palette 'Color(1.0, 0.0, 0.0, 0.0)' (10 palette findings, baseline 8). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/region/region_biome_look.gd:249: palette '#5a5048' (10 palette findings, baseline 8). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/region/region_pager.gd:3091: palette 'Color(1, 0, 0)' (5 palette findings, baseline 3). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/region/region_pager.gd:3120: palette 'Color(1.0 if on else 0.0, float(b.cover_)' (5 palette findings, baseline 3). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
8 T01 errors, 0 T02 errors; 13074 findings in 215 files (baseline 13043)
```

test_region_lands_seeds_40_sizes_huge, all L, T, W, Q and S lines:
```
L huge    frozen    lands 3 to 6, mean 4.5; 5 different sets in 40; smallest whole piece 0.11 km2; in every one: ["glacier", "taiga", "tundra"] (450 ms a world)
L         { "alpine": 29, "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "skyshard_reach": 3 }; ground for 3.7 usual ones on the mean
L         most often: ["16 x [\"alpine\", \"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]", "10 x [\"alpine\", \"glacier\", \"taiga\", \"tundra\"]", "7 x [\"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]"]
L huge    cold      lands 6 to 11, mean 8.1; 23 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "highland_moor", "taiga"] (724 ms a world)
L         { "alpine": 36, "birch_hills": 34, "crystal_barrens": 26, "fen": 12, "glacier": 40, "highland_moor": 40, "taiga": 40, "tundra": 39, "pine_upland": 33, "lakeland": 12, "necropolis_plain": 9, "skyshard_reach": 3 }; ground for 7.8 usual ones on the mean
L         most often: ["4 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"necropolis_plain\", \"pine_upland\", \"taiga\", \"tundra\"]", "4 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"glacier\", \"highland_moor\", \"taiga\", \"tundra\"]"]
L huge    temperate lands 11 to 12, mean 11.1; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["pine_upland", "temperate_meadow"] (807 ms a world)
L         { "alpine": 36, "deepwood": 30, "fen": 10, "fungal_forest": 28, "highland_moor": 39, "karst": 38, "lakeland": 9, "necropolis_plain": 14, "pine_upland": 40, "taiga": 27, "temperate_meadow": 40, "blossom_vale": 12, "steppe": 29, "badlands": 10, "birch_hills": 28, "mixed_forest": 18, "ashlands": 9, "crystal_barrens": 10, "chalk_downs": 10, "redrock_canyon": 1, "skyshard_reach": 3, "obsidian_fields": 1, "witchwood": 1 }; ground for 15.8 usual ones on the mean
L         most often: ["2 x [\"alpine\", \"birch_hills\", \"chalk_downs\", \"crystal_barrens\", \"deepwood\", \"highland_moor\", \"karst\", \"pine_upland\", \"steppe\", \"taiga\", \"temperate_meadow\"]", "2 x [\"alpine\", \"badlands\", \"birch_hills\", \"chalk_downs\", \"fungal_forest\", \"highland_moor\", \"karst\", \"pine_upland\", \"steppe\", \"taiga\", \"temperate_meadow\"]", "1 x [\"alpine\", \"badlands\", \"chalk_downs\", \"fungal_forest\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"taiga\", \"temperate_meadow\"]"]
L huge    warm      lands 11 to 12, mean 11.2; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["karst"] (857 ms a world)
L         { "ashlands": 16, "birch_hills": 13, "deepwood": 6, "fungal_forest": 25, "highland_moor": 27, "jungle": 6, "karst": 40, "laurel_forest": 37, "olive_terraces": 37, "pine_upland": 35, "steppe": 38, "blossom_vale": 11, "mixed_forest": 1, "obsidian_fields": 9, "savanna": 36, "badlands": 25, "cactus_scrub": 15, "chalk_downs": 9, "desert_dunes": 9, "redrock_canyon": 28, "crystal_barrens": 9, "oasis": 5, "lakeland": 5, "necropolis_plain": 1, "skyshard_reach": 3, "fen": 1 }; ground for 14.8 usual ones on the mean
L         most often: ["2 x [\"badlands\", \"birch_hills\", \"fungal_forest\", \"highland_moor\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"pine_upland\", \"redrock_canyon\", \"savanna\", \"steppe\"]", "2 x [\"blossom_vale\", \"chalk_downs\", \"fungal_forest\", \"highland_moor\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"pine_upland\", \"redrock_canyon\", \"savanna\", \"steppe\"]", "1 x [\"ashlands\", \"badlands\", \"cactus_scrub\", \"chalk_downs\", \"desert_dunes\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"pine_upland\", \"redrock_canyon\", \"skyshard_reach\", \"steppe\"]"]
L huge    hot       lands 6 to 12, mean 9.1; 31 different sets in 40; smallest whole piece 0.13 km2; in every one: ["cactus_scrub", "savanna"] (743 ms a world)
L         { "ashlands": 10, "cactus_scrub": 40, "jungle": 33, "karst": 37, "laurel_forest": 28, "olive_terraces": 39, "savanna": 40, "badlands": 25, "obsidian_fields": 14, "desert_dunes": 33, "redrock_canyon": 37, "fungal_forest": 2, "crystal_barrens": 11, "oasis": 11, "skyshard_reach": 3 }; ground for 8.7 usual ones on the mean
L         most often: ["2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"jungle\", \"karst\", \"oasis\", \"obsidian_fields\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"jungle\", \"karst\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]", "2 x [\"ashlands\", \"badlands\", \"cactus_scrub\", \"desert_dunes\", \"jungle\", \"karst\", \"laurel_forest\", \"oasis\", \"obsidian_fields\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]"]
T alpine             frozen 29  cold 36  temperate 36  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 16  hot 10
T badlands           frozen 0  cold 0  temperate 10  warm 25  hot 25
T birch_hills        frozen 0  cold 34  temperate 28  warm 13  hot 0
T blossom_vale       frozen 0  cold 0  temperate 12  warm 11  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 15  hot 40
T chalk_downs        frozen 0  cold 0  temperate 10  warm 9  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 10  warm 9  hot 11
T deepwood           frozen 0  cold 0  temperate 30  warm 6  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 9  hot 33
T fen                frozen 0  cold 12  temperate 10  warm 1  hot 0
T fungal_forest      frozen 0  cold 0  temperate 28  warm 25  hot 2
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 40  temperate 39  warm 27  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 6  hot 33
T karst              frozen 0  cold 0  temperate 38  warm 40  hot 37
T lakeland           frozen 0  cold 12  temperate 9  warm 5  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 37  hot 28
T mixed_forest       frozen 0  cold 0  temperate 18  warm 1  hot 0
T necropolis_plain   frozen 0  cold 9  temperate 14  warm 1  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 1  warm 9  hot 14
T olive_terraces     frozen 0  cold 0  temperate 0  warm 37  hot 39
T pine_upland        frozen 0  cold 33  temperate 40  warm 35  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 1  warm 28  hot 37
T savanna            frozen 0  cold 0  temperate 0  warm 36  hot 40
T steppe             frozen 0  cold 0  temperate 29  warm 38  hot 0
T taiga              frozen 40  cold 40  temperate 27  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 40  warm 0  hot 0
T tundra             frozen 40  cold 39  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 1  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [17, 0, 0], "cold": [23, 12, 10], "temperate": [32, 10, 9], "warm": [23, 1, 5], "hot": [13, 0, 0] }
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (231 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }; ground for 3.3 usual ones on the mean
L         most often: ["15 x [\"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]", "10 x [\"glacier\", \"taiga\", \"tundra\"]", "8 x [\"alpine\", \"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]"]
L medium  cold      lands 5 to 9, mean 7.6; 23 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (351 ms a world)
L         { "birch_hills": 37, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 28, "taiga": 40, "tundra": 40, "lakeland": 7, "pine_upland": 34, "alpine": 31, "necropolis_plain": 8, "skyshard_reach": 3 }; ground for 7.4 usual ones on the mean
L         most often: ["3 x [\"birch_hills\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"necropolis_plain\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"lakeland\", \"pine_upland\", \"taiga\", \"tundra\"]"]
L medium  temperate lands 7 to 10, mean 8.6; 38 different sets in 40; smallest whole piece 0.12 km2; in every one: ["temperate_meadow"] (419 ms a world)
L         { "alpine": 15, "deepwood": 13, "fen": 11, "fungal_forest": 11, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 35, "birch_hills": 30, "steppe": 22, "blossom_vale": 13, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 7, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }; ground for 13.8 usual ones on the mean
L         most often: ["2 x [\"alpine\", \"birch_hills\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\"]", "2 x [\"birch_hills\", \"deepwood\", \"fen\", \"fungal_forest\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\"]", "1 x [\"alpine\", \"ashlands\", \"birch_hills\", \"highland_moor\", \"karst\", \"pine_upland\", \"skyshard_reach\", \"steppe\", \"taiga\", \"temperate_meadow\"]"]
L medium  warm      lands 6 to 11, mean 8.4; 38 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "olive_terraces"] (369 ms a world)
L         { "ashlands": 19, "blossom_vale": 17, "fungal_forest": 23, "jungle": 3, "karst": 40, "laurel_forest": 35, "olive_terraces": 40, "deepwood": 6, "badlands": 18, "cactus_scrub": 9, "chalk_downs": 13, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "mixed_forest": 3, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }; ground for 9.3 usual ones on the mean
L         most often: ["2 x [\"blossom_vale\", \"chalk_downs\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"steppe\"]", "2 x [\"badlands\", \"chalk_downs\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"redrock_canyon\", \"savanna\", \"steppe\"]", "1 x [\"ashlands\", \"badlands\", \"cactus_scrub\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"skyshard_reach\", \"steppe\"]"]
L medium  hot       lands 4 to 10, mean 7.5; 37 different sets in 40; smallest whole piece 0.12 km2; in every one: ["savanna"] (392 ms a world)
L         { "ashlands": 14, "cactus_scrub": 35, "jungle": 19, "karst": 35, "laurel_forest": 20, "savanna": 40, "obsidian_fields": 14, "olive_terraces": 33, "desert_dunes": 23, "redrock_canyon": 27, "badlands": 19, "oasis": 13, "crystal_barrens": 7, "skyshard_reach": 3 }; ground for 6.9 usual ones on the mean
L         most often: ["2 x [\"cactus_scrub\", \"desert_dunes\", \"karst\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]", "2 x [\"cactus_scrub\", \"jungle\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\"]", "2 x [\"ashlands\", \"cactus_scrub\", \"jungle\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\"]"]
T alpine             frozen 13  cold 31  temperate 15  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 19  hot 14
T badlands           frozen 0  cold 0  temperate 4  warm 18  hot 19
T birch_hills        frozen 0  cold 37  temperate 30  warm 1  hot 0
T blossom_vale       frozen 0  cold 0  temperate 13  warm 17  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 9  hot 35
T chalk_downs        frozen 0  cold 0  temperate 11  warm 13  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 4  warm 6  hot 7
T deepwood           frozen 0  cold 0  temperate 13  warm 6  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 23
T fen                frozen 0  cold 10  temperate 11  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 11  warm 23  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 28  temperate 35  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 3  hot 19
T karst              frozen 0  cold 0  temperate 28  warm 40  hot 35
T lakeland           frozen 0  cold 7  temperate 7  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 35  hot 20
T mixed_forest       frozen 0  cold 0  temperate 24  warm 3  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 12  warm 6  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 4  hot 14
T olive_terraces     frozen 0  cold 0  temperate 0  warm 40  hot 33
T pine_upland        frozen 0  cold 34  temperate 35  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 18  hot 27
T savanna            frozen 0  cold 0  temperate 0  warm 34  hot 40
T steppe             frozen 0  cold 0  temperate 22  warm 33  hot 0
T taiga              frozen 40  cold 40  temperate 8  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 40  warm 0  hot 0
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 9  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [12, 0, 0], "cold": [16, 8, 5], "temperate": [24, 10, 6], "warm": [16, 0, 0], "hot": [7, 0, 0] }
```

test_home_land_climate, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   temperate: the meadow it was made in
ok   frozen: each of its lands comes: { "taiga": 200 }
ok   frozen: taiga is a land without a coast
ok   taiga is known
ok   cold: each of its lands comes: { "birch_hills": 93, "highland_moor": 107 }
ok   cold: highland_moor is a land without a coast
ok   highland_moor is known
ok   cold: birch_hills is a land without a coast
ok   birch_hills is known
ok   warm: each of its lands comes: { "laurel_forest": 93, "olive_terraces": 107 }
ok   warm: olive_terraces is a land without a coast
ok   olive_terraces is known
ok   warm: laurel_forest is a land without a coast
ok   laurel_forest is known
ok   hot: each of its lands comes: { "cactus_scrub": 93, "savanna": 107 }
ok   hot: savanna is a land without a coast
ok   savanna is known
ok   hot: cactus_scrub is a land without a coast
ok   cactus_scrub is known
ok   a word that is no land is the meadow
ok   every world's word is a land the basin can wear: { "daggerfall_classic": "", "dark_age": "", "free_cities": "", "frontier_colonies": "", "old_empire": "", "shattered_provinces": "" }
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
ok   deepwood wears what there is
ok   highland_moor wears what there is
ok   taiga wears what there is
ok   olive_terraces wears what there is
ok   laurel_forest wears what there is
ok   savanna wears what there is
ok   cactus_scrub wears what there is
ok   steppe wears what there is
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:71)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:71)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a temperate journey: no other land
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ok   it is saved
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a frozen journey: the mill's bay is ice (585 boxes)
ok   it bears where the water stands still (1259 places) and nowhere on the river (9246); wrong in 0
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:1896)
         [3] build_valley (res://scenes/valley/valley_world.gd:457)
         [4] _ready (res://scenes/valley/living_valley.gd:619)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/test_home_land_climate.gd:128)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:698)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/test_home_land_climate.gd:128)
         [6] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY PASS
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_home_land_climate_SCRATCH_all_ice_moved, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   temperate: the meadow it was made in
ok   frozen: each of its lands comes: { "taiga": 200 }
ok   frozen: taiga is a land without a coast
ok   taiga is known
ok   cold: each of its lands comes: { "birch_hills": 93, "highland_moor": 107 }
ok   cold: highland_moor is a land without a coast
ok   highland_moor is known
ok   cold: birch_hills is a land without a coast
ok   birch_hills is known
ok   warm: each of its lands comes: { "laurel_forest": 93, "olive_terraces": 107 }
ok   warm: olive_terraces is a land without a coast
ok   olive_terraces is known
ok   warm: laurel_forest is a land without a coast
ok   laurel_forest is known
ok   hot: each of its lands comes: { "cactus_scrub": 93, "savanna": 107 }
ok   hot: savanna is a land without a coast
ok   savanna is known
ok   hot: cactus_scrub is a land without a coast
ok   cactus_scrub is known
ok   a word that is no land is the meadow
ok   every world's word is a land the basin can wear: { "daggerfall_classic": "", "dark_age": "", "free_cities": "", "frontier_colonies": "", "old_empire": "", "shattered_provinces": "" }
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
ok   deepwood wears what there is
ok   highland_moor wears what there is
ok   taiga wears what there is
ok   olive_terraces wears what there is
ok   laurel_forest wears what there is
ok   savanna wears what there is
ok   cactus_scrub wears what there is
ok   steppe wears what there is
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:71)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:71)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a temperate journey: no other land
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ok   it is saved
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a frozen journey: the mill's bay is ice (585 boxes)
scratch: first box was (-91.75, -1.705, -145.75) of 585
FAIL it bears where the water stands still (3 places) and nowhere on the river (9246); wrong in 1018
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:122)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:122)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:1896)
         [3] build_valley (res://scenes/valley/valley_world.gd:457)
         [4] _ready (res://scenes/valley/living_valley.gd:619)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/scratch_climate_all_boxes.gd:130)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:130)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:130)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_climate_all_boxes.gd:130)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:698)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/scratch_climate_all_boxes.gd:130)
         [6] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY 1 FAILED
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_home_land_climate_plant_thin, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   temperate: the meadow it was made in
ok   frozen: each of its lands comes: { "taiga": 200 }
ok   frozen: taiga is a land without a coast
ok   taiga is known
ok   cold: each of its lands comes: { "birch_hills": 93, "highland_moor": 107 }
ok   cold: highland_moor is a land without a coast
ok   highland_moor is known
ok   cold: birch_hills is a land without a coast
ok   birch_hills is known
ok   warm: each of its lands comes: { "laurel_forest": 93, "olive_terraces": 107 }
ok   warm: olive_terraces is a land without a coast
ok   olive_terraces is known
ok   warm: laurel_forest is a land without a coast
ok   laurel_forest is known
ok   hot: each of its lands comes: { "cactus_scrub": 93, "savanna": 107 }
ok   hot: savanna is a land without a coast
ok   savanna is known
ok   hot: cactus_scrub is a land without a coast
ok   cactus_scrub is known
ok   a word that is no land is the meadow
ok   every world's word is a land the basin can wear: { "daggerfall_classic": "", "dark_age": "", "free_cities": "", "frontier_colonies": "", "old_empire": "", "shattered_provinces": "" }
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
ok   deepwood wears what there is
ok   highland_moor wears what there is
ok   taiga wears what there is
ok   olive_terraces wears what there is
ok   laurel_forest wears what there is
ok   savanna wears what there is
ok   cactus_scrub wears what there is
ok   steppe wears what there is
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:71)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:71)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a temperate journey: no other land
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ok   it is saved
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a frozen journey: the mill's bay is ice (585 boxes)
ok   it bears where the water stands still (1259 places) and nowhere on the river (9246); wrong in 0
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:1896)
         [3] build_valley (res://scenes/valley/valley_world.gd:457)
         [4] _ready (res://scenes/valley/living_valley.gd:619)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/test_home_land_climate.gd:128)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:698)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/test_home_land_climate.gd:128)
         [6] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY PASS
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
