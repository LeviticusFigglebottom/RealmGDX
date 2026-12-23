# Result 1223_155033_worldgen (final, 16:12 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 0569b1cf7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_biome_flora does not parse on 0569b1cf: lines 148 and 149 use `what`, which nothing declares** (beside `var at := {}` it wants `var what := {}`). test_every_script_loads names it as well. I run a scratch copy with that one line added (REPAIRED_COPY).
**The rest of this request and 1223_155109 wait behind the third playtest's core list** (claude/pc-playtest3 b39e1a4d), by the lead's order.

**test_region_lands, medium, 40 seeds: the tundra of seed 22 still, 0.56, unchanged since cc6e5360.** Why it is never reached: the planner wears a wide land back from four fitting lands on, and here only three fit ("lands_fit": 3); the test counts five names, a strange land and an overlay among them (RES_1223_150029_worldgen.md).

**test_region_plan: only the three RGN-D3 digests differ, and they are new again:** they had stood still from 6c4a625e to ab13c99e and moved with this merge (natural slopes, cf221e33's changes to the lands). One run, not blessed here:
```
seed1_default bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a
seed7_default 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1
seed424242_tiny_cold be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945
```

**test_biome_looks 30 of 31: the one known border,** mixed_forest / witchwood at (-656, -246), 13 m (20 wanted).

**Closed: 1223_160845 (5e8b9611, the same branch) repeats what is not in the table.**

0 pass, 4 not; SCRIPT ERROR lines 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 91 | 2.2 | 3 |
| test_every_script_loads | **red** | 103 | 2.2 | 2 |
| test_region_lands_seeds_40_sizes_medium | **red** | 108 | 2.1 | 3 |
| test_region_plan | **red** | 67 | 2.1 | 3 |

test_biome_looks:
```
FAIL border mixed_forest/witchwood: the colour changes over >= 20 m (13 m)
FAIL: 30 passed, 1 failed
```

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Identifier "what" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "what" not declared in the current scope.
FAIL ES0 2395 scripts load  [res://world/region/tests/test_biome_flora.gd]
```

test_region_lands_seeds_40_sizes_medium:
```
FAIL no land takes half a country of five lands and more: 0.56 (tundra in medium frozen seed 22) ["crystal_barrens", "glacier", "skyshard_reach", "taiga", "tundra"] [0.09375, 0.1181640625, 0.0263671875, 0.1982421875, 0.564453125] { "lands_fit": 3, "overlays": 1 }
SUMMARY 1 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (263 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }; ground for 3.3 usual ones on the mean
L         most often: ["15 x [\"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]", "10 x [\"glacier\", \"taiga\", \"tundra\"]", "8 x [\"alpine\", \"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]"]
L medium  cold      lands 5 to 9, mean 7.6; 23 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (414 ms a world)
L         { "birch_hills": 37, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 28, "taiga": 40, "tundra": 40, "lakeland": 7, "pine_upland": 34, "alpine": 31, "necropolis_plain": 8, "skyshard_reach": 3 }; ground for 7.4 usual ones on the mean
L         most often: ["3 x [\"birch_hills\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"necropolis_plain\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"lakeland\", \"pine_upland\", \"taiga\", \"tundra\"]"]
L medium  temperate lands 7 to 10, mean 8.6; 38 different sets in 40; smallest whole piece 0.12 km2; in every one: ["temperate_meadow"] (471 ms a world)
L         { "alpine": 15, "deepwood": 13, "fen": 11, "fungal_forest": 11, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 35, "birch_hills": 30, "steppe": 22, "blossom_vale": 13, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 7, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }; ground for 13.8 usual ones on the mean
L         most often: ["2 x [\"alpine\", \"birch_hills\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\"]", "2 x [\"birch_hills\", \"deepwood\", \"fen\", \"fungal_forest\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\"]", "1 x [\"alpine\", \"ashlands\", \"birch_hills\", \"highland_moor\", \"karst\", \"pine_upland\", \"skyshard_reach\", \"steppe\", \"taiga\", \"temperate_meadow\"]"]
L medium  warm      lands 7 to 11, mean 8.5; 38 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "olive_terraces"] (433 ms a world)
L         { "ashlands": 19, "blossom_vale": 18, "deepwood": 7, "fungal_forest": 23, "jungle": 4, "karst": 40, "laurel_forest": 35, "olive_terraces": 40, "badlands": 18, "cactus_scrub": 10, "chalk_downs": 15, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "mixed_forest": 3, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }; ground for 9.3 usual ones on the mean
L         most often: ["2 x [\"blossom_vale\", \"chalk_downs\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"steppe\"]", "2 x [\"badlands\", \"chalk_downs\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"redrock_canyon\", \"savanna\", \"steppe\"]", "1 x [\"ashlands\", \"badlands\", \"cactus_scrub\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"skyshard_reach\", \"steppe\"]"]
L medium  hot       lands 4 to 10, mean 7.8; 37 different sets in 40; smallest whole piece 0.12 km2; in every one: ["savanna"] (390 ms a world)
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
