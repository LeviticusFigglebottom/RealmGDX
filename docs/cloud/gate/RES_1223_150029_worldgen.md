# Result 1223_150029_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-home @ ab13c99e7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**ab13c99e: test_settlement_actors is green for the first time, 39 of 39:** 37 and 8 walkers in the morning, and the planted net without links is caught (seed 1: 11 astray).
**test_region_plan: only the three RGN-D3 digests differ, and they have been the same since 6c4a625e** (measured there, on e98dd742 and here; seed1 6f5ebe1b..., seed7 b8821ecd..., seed424242 443ed622...).
**test_region_lands, medium, 40 seeds: the tundra of seed 22 stands as before, 0.56, to the last digit; b140d184 does not reach that world.** The line whole:
```
FAIL no land takes half a country of five lands and more: 0.56 (tundra in medium frozen seed 22) ["crystal_barrens", "glacier", "skyshard_reach", "taiga", "tundra"] [0.09375, 0.1181640625, 0.0263671875, 0.1982421875, 0.564453125] { "lands_fit": 3, "overlays": 1 }
```
Why, as I read it: the planner wears a wide land back only from four lands on (`k < 4`, region_planner.gd), and only three fit this world ("lands_fit": 3: glacier, taiga, tundra). The test asks wherever five names stand, and it counts crystal_barrens, a strange land, and skyshard_reach, an overlay, with them. So planner and test count differently: either the wear begins at three, or the test leaves the strange ones and the overlays out of its five.

**test_settlement_tiers PASS, 21 of 21: the castle's chapel faces its yard, seeds 1 to 4 have no fault left.**

2 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_seeds_40_sizes_medium | **red** | 139 | 1.9 | 3 |
| test_region_plan | **red** | 77 | 1.9 | 3 |
| test_settlement_actors | PASS | 96 | 2.0 | 3 |
| test_settlement_tiers | PASS | 304 | 2.0 | 3 |

test_region_lands_seeds_40_sizes_medium:
```
FAIL no land takes half a country of five lands and more: 0.56 (tundra in medium frozen seed 22) ["crystal_barrens", "glacier", "skyshard_reach", "taiga", "tundra"] [0.09375, 0.1181640625, 0.0263671875, 0.1982421875, 0.564453125] { "lands_fit": 3, "overlays": 1 }
SUMMARY 1 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 6f5ebe1bda2909479b9ddce1dd3ef402dff7f00824e124002b233b63decf8b40
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got b8821ecd7f58bb3c1ee67de65849d53391282c832162f8dd30707c9096d86d24
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got 443ed622e825753ebc30599a8ae994c667de4a56815b19a7459c51871b6887a2
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (379 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }; ground for 3.3 usual ones on the mean
L         most often: ["15 x [\"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]", "10 x [\"glacier\", \"taiga\", \"tundra\"]", "8 x [\"alpine\", \"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]"]
L medium  cold      lands 5 to 9, mean 7.6; 23 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (548 ms a world)
L         { "birch_hills": 37, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 28, "taiga": 40, "tundra": 40, "lakeland": 7, "pine_upland": 34, "alpine": 31, "necropolis_plain": 8, "skyshard_reach": 3 }; ground for 7.4 usual ones on the mean
L         most often: ["3 x [\"birch_hills\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"necropolis_plain\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"lakeland\", \"pine_upland\", \"taiga\", \"tundra\"]"]
L medium  temperate lands 7 to 10, mean 8.6; 38 different sets in 40; smallest whole piece 0.12 km2; in every one: ["temperate_meadow"] (613 ms a world)
L         { "alpine": 15, "deepwood": 13, "fen": 11, "fungal_forest": 11, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 35, "birch_hills": 30, "steppe": 22, "blossom_vale": 13, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 7, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }; ground for 13.8 usual ones on the mean
L         most often: ["2 x [\"alpine\", \"birch_hills\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\"]", "2 x [\"birch_hills\", \"deepwood\", \"fen\", \"fungal_forest\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\"]", "1 x [\"alpine\", \"ashlands\", \"birch_hills\", \"highland_moor\", \"karst\", \"pine_upland\", \"skyshard_reach\", \"steppe\", \"taiga\", \"temperate_meadow\"]"]
L medium  warm      lands 7 to 11, mean 8.5; 38 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "olive_terraces"] (621 ms a world)
L         { "ashlands": 19, "blossom_vale": 18, "deepwood": 7, "fungal_forest": 23, "jungle": 4, "karst": 40, "laurel_forest": 35, "olive_terraces": 40, "badlands": 18, "cactus_scrub": 10, "chalk_downs": 15, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "mixed_forest": 3, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }; ground for 9.3 usual ones on the mean
L         most often: ["2 x [\"blossom_vale\", \"chalk_downs\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"steppe\"]", "2 x [\"badlands\", \"chalk_downs\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"redrock_canyon\", \"savanna\", \"steppe\"]", "1 x [\"ashlands\", \"badlands\", \"cactus_scrub\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"skyshard_reach\", \"steppe\"]"]
L medium  hot       lands 4 to 10, mean 7.8; 37 different sets in 40; smallest whole piece 0.12 km2; in every one: ["savanna"] (548 ms a world)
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
