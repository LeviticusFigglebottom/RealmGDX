# Result 1223_160845_worldgen (final, 17:26 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 5e8b96115; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside


**test_every_script_loads PASS on 5e8b9611: test_biome_flora parses again. test_region_plan: the three RGN-D3 digests only, those of 0569b1cf to the digit** (seed1 bca86000..., seed7 62c6e637..., seed424242 be1ebb4b...).

**test_region_lands, medium, 40 seeds: PASS, for the first time; the tundra of seed 22 is worn back too.**

**test_biome_looks looks at many more borders now (143 rows, 31 before) and has six red:** five go back too far on their way, all of the mixed forest (three to the witchwood, two to the fen), and the widths of all borders together have a 4 and a 5 m among them (none under 10 wanted). With the place of each:
```
FAIL border mixed_forest/witchwood: near monotone (worst step back 50 %)
   border mixed_forest -> witchwood at (-314, -581): change 0.125, 10-90 % width 63 m, biggest 1 m step 11 %, worst step back 50 %, patchy metres 41, a third land 0.00
FAIL border mixed_forest/witchwood: near monotone (worst step back 87 %)
   border mixed_forest -> witchwood at (90, 654): change 0.096, 10-90 % width 157 m, biggest 1 m step 23 %, worst step back 87 %, patchy metres 85, a third land 0.00
FAIL border mixed_forest/witchwood: near monotone (worst step back 49 %)
   border mixed_forest -> witchwood at (-294, -591): change 0.125, 10-90 % width 64 m, biggest 1 m step 12 %, worst step back 49 %, patchy metres 37, a third land 0.00
FAIL border mixed_forest/fen: near monotone (worst step back 49 %)
   border mixed_forest -> fen at (166, -597): change 0.128, 10-90 % width 46 m, biggest 1 m step 13 %, worst step back 49 %, patchy metres 22, a third land 0.00
FAIL border mixed_forest/fen: near monotone (worst step back 53 %)
   border mixed_forest -> fen at (176, -594): change 0.128, 10-90 % width 46 m, biggest 1 m step 14 %, worst step back 53 %, patchy metres 30, a third land 0.00
FAIL borders change colour over >= 20 m, one in fifteen may be steeper, none under 10 m ([4, 5, 13, 17, 22, 23, 23, 24, 26, 30, 31, 34, 35, 35, 39, 39, 40, 44, 46, 46, 46, 48, 48, 49, 50, 52, 52, 53, 53, 55, 56, 58, 63, 64, 67, 68, 80, 110, 119, 119, 122, 157])
   border mixed_forest -> witchwood at (-674, -306): change 0.125, 10-90 % width 4 m, biggest 1 m step 21 %, worst step back 6 %, patchy metres 8, a third land 0.00
   border mixed_forest -> witchwood at (-669, -317): change 0.125, 10-90 % width 5 m, biggest 1 m step 22 %, worst step back 2 %, patchy metres 9, a third land 0.00
FAIL: 137 passed, 6 failed
```

Suites whose names end in on_f115f6dc or on_03c93834 run on the newer commits of the branch (1223_163523, 1223_172411, 1223_172447); a suite of this list that 1223_172411 or 1223_172447 repeats has its answer there, not here.

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_kept_ground

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 101 | 2.2 | 3 |
| test_every_script_loads | PASS | 119 | 2.2 | 3 |
| test_kept_ground | PASS | 302 | 3.6 | 3 |
| test_region_lands_seeds_40_sizes_medium | PASS | 115 | 2.1 | 3 |
| test_region_plan | **red** | 71 | 2.1 | 3 |

test_biome_looks:
```
FAIL border mixed_forest/witchwood: near monotone (worst step back 50 %)
FAIL border mixed_forest/witchwood: near monotone (worst step back 87 %)
FAIL border mixed_forest/witchwood: near monotone (worst step back 49 %)
FAIL border mixed_forest/fen: near monotone (worst step back 49 %)
FAIL border mixed_forest/fen: near monotone (worst step back 53 %)
FAIL borders change colour over >= 20 m, one in fifteen may be steeper, none under 10 m ([4, 5, 13, 17, 22, 23, 23, 24, 26, 30, 31, 34, 35, 35, 39, 39, 40, 44, 46, 46, 46, 48, 48, 49, 50, 52, 52, 53, 53, 55, 56, 58, 63, 64, 67, 68, 80, 110, 119, 119, 122, 157])
FAIL: 137 passed, 6 failed
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (286 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }; ground for 3.3 usual ones on the mean
L         most often: ["15 x [\"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]", "10 x [\"glacier\", \"taiga\", \"tundra\"]", "8 x [\"alpine\", \"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]"]
L medium  cold      lands 5 to 9, mean 7.6; 23 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (437 ms a world)
L         { "birch_hills": 37, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 28, "taiga": 40, "tundra": 40, "lakeland": 7, "pine_upland": 34, "alpine": 31, "necropolis_plain": 8, "skyshard_reach": 3 }; ground for 7.4 usual ones on the mean
L         most often: ["3 x [\"birch_hills\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"necropolis_plain\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"lakeland\", \"pine_upland\", \"taiga\", \"tundra\"]"]
L medium  temperate lands 7 to 10, mean 8.6; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (480 ms a world)
L         { "alpine": 15, "deepwood": 13, "fen": 11, "fungal_forest": 11, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 35, "birch_hills": 30, "steppe": 22, "blossom_vale": 13, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 7, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }; ground for 13.8 usual ones on the mean
L         most often: ["2 x [\"alpine\", \"birch_hills\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\"]", "2 x [\"birch_hills\", \"deepwood\", \"fen\", \"fungal_forest\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\"]", "1 x [\"alpine\", \"ashlands\", \"birch_hills\", \"highland_moor\", \"karst\", \"pine_upland\", \"skyshard_reach\", \"steppe\", \"taiga\", \"temperate_meadow\"]"]
L medium  warm      lands 7 to 11, mean 8.5; 38 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "olive_terraces"] (451 ms a world)
L         { "ashlands": 19, "blossom_vale": 18, "deepwood": 7, "fungal_forest": 23, "jungle": 4, "karst": 40, "laurel_forest": 35, "olive_terraces": 40, "badlands": 18, "cactus_scrub": 10, "chalk_downs": 15, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "mixed_forest": 3, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }; ground for 9.3 usual ones on the mean
L         most often: ["2 x [\"blossom_vale\", \"chalk_downs\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"steppe\"]", "2 x [\"badlands\", \"chalk_downs\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"redrock_canyon\", \"savanna\", \"steppe\"]", "1 x [\"ashlands\", \"badlands\", \"cactus_scrub\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"skyshard_reach\", \"steppe\"]"]
L medium  hot       lands 4 to 10, mean 7.8; 37 different sets in 40; smallest whole piece 0.13 km2; in every one: ["savanna"] (432 ms a world)
L         { "ashlands": 13, "cactus_scrub": 35, "jungle": 20, "karst": 36, "laurel_forest": 20, "olive_terraces": 35, "savanna": 40, "obsidian_fields": 15, "badlands": 22, "desert_dunes": 23, "redrock_canyon": 30, "oasis": 13, "crystal_barrens": 7, "skyshard_reach": 3 }; ground for 6.9 usual ones on the mean
L         most often: ["2 x [\"cactus_scrub\", \"jungle\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"karst\", \"oasis\", \"obsidian_fields\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"karst\", \"oasis\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]"]
T alpine             frozen 13  cold 31  temperate 15  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 19  hot 13
T badlands           frozen 0  cold 0  temperate 4  warm 18  hot 22
T birch_hills        frozen 0  cold 37  temperate 30  warm 1  hot 0
T blossom_vale       frozen 0  cold 0  temperate 13  warm 18  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 10  hot 35
T chalk_downs        frozen 0  cold 0  temperate 11  warm 15  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 4  warm 6  hot 7
T deepwood           frozen 0  cold 0  temperate 13  warm 7  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 23
T fen                frozen 0  cold 10  temperate 11  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 11  warm 23  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 28  temperate 35  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 4  hot 20
T karst              frozen 0  cold 0  temperate 28  warm 40  hot 36
T lakeland           frozen 0  cold 7  temperate 7  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 35  hot 20
T mixed_forest       frozen 0  cold 0  temperate 24  warm 3  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 12  warm 6  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 4  hot 15
T olive_terraces     frozen 0  cold 0  temperate 0  warm 40  hot 35
T pine_upland        frozen 0  cold 34  temperate 35  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 18  hot 30
T savanna            frozen 0  cold 0  temperate 0  warm 34  hot 40
T steppe             frozen 0  cold 0  temperate 22  warm 33  hot 0
T taiga              frozen 40  cold 40  temperate 8  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 40  warm 0  hot 0
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 9  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [12, 0, 0], "cold": [16, 8, 5], "temperate": [24, 10, 6], "warm": [16, 0, 0], "hot": [7, 0, 0] }
```
