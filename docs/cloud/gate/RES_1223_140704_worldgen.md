# Result 1223_140704_worldgen (part, 15 to come, 14:15 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 6c4a625e7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**theme_lint: 8 findings groups in 6 files, the same files as on 83245ec2, none new by this commit:** `nature/plant_meshes.gd` (9 "dwarf", 2 "iron", 5 colours), `nature/cave_plants.gd` 16 to 27 (9 colours), `foliage/voxel_flora_bank.gd:47` ("witch"), `grammar/valley_site_plan.gd` (one "barrow" over its baseline), `region_biome_look.gd` 186 and 249, `region_pager.gd` 3091 and 3120. land_lint is green.
op_lint green, test_settlement_people green.

**test_region_lands, medium, 40 seeds, two red rows:** the old one, tundra with 0.56 of its country (frozen, seed 22), and one that ecc5410d did not have: a warm world with only 6 lands (7 wanted; 8.4 on the mean). It came after ecc5410d, most likely with c2b7f20c, by whose rule "a world with room for every land does without one or two". The squares are written out: no pow() in the planner any more.
**test_region_plan: only the three RGN-D3 digests differ; RGN-H1 is green again.** Values below, a second run follows.

4 pass, 3 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| land_lint | PASS | 4 | 0 | 1 |
| op_lint | PASS | 83 | 1.2 | 0 |
| test_land_of | PASS | 32 | 2.1 | 3 |
| test_region_lands_seeds_40_sizes_medium | **red** | 97 | 1.9 | 2 |
| test_region_plan | **red** | 59 | 1.9 | 3 |
| test_settlement_people | PASS | 75 | 1.9 | 3 |
| theme_lint | **red** | 5 | 0.0 | 2 |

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
