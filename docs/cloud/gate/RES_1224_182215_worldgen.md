# Result 1224_182215_worldgen (final, 18:43 UTC, by GT3)
- branch: claude/one @ b7919ac0a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**On claude/prod-worldgen-home 8436e257 "-- seeds=40" (tiny and medium) is green in 219 s, with three other jobs beside it** (the 8 seeds of the default took 65 to 82 s).

The trunk's rows: the test of 8436e257 laid over b7919ac0, line 133 with an empty default for `strange` and nothing else changed (REPAIRED_COPY). Only their L lines count, not the verdicts.

**The trunk b7919ac0, medium frozen, the L lines:**
```
seeds_40:
L medium  frozen    lands 6 to 6, mean 6.0; 7 different sets in 40; smallest whole piece 0.09 km2; in every one: ["glacier", "mixed_forest", "temperate_meadow", "tundra"] (486 ms a world)
L         { "glacier": 40, "lakeland": 24, "mixed_forest": 40, "pine_upland": 32, "temperate_meadow": 40, "tundra": 40, "steppe": 19, "savanna": 1, "highland_moor": 1, "birch_hills": 2, "fen": 1 }; ground for 0.0 usual ones on the mean
L         most often: ["18 x [\"glacier\", \"lakeland\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\", \"tundra\"]", "12 x [\"glacier\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\", \"tundra\"]", "5 x [\"glacier\", \"lakeland\", \"mixed_forest\", \"steppe\", \"temperate_meadow\", \"tundra\"]"]
seeds_8:
L medium  frozen    lands 6 to 6, mean 6.0; 4 different sets in 8; smallest whole piece 0.14 km2; in every one: ["glacier", "mixed_forest", "temperate_meadow", "tundra"] (680 ms a world)
L         { "glacier": 8, "lakeland": 3, "mixed_forest": 8, "pine_upland": 7, "temperate_meadow": 8, "tundra": 8, "steppe": 5, "savanna": 1 }; ground for 0.0 usual ones on the mean
L         most often: ["4 x [\"glacier\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\", \"tundra\"]", "2 x [\"glacier\", \"lakeland\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\", \"tundra\"]", "1 x [\"glacier\", \"mixed_forest\", \"pine_upland\", \"savanna\", \"temperate_meadow\", \"tundra\"]"]
```

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_medium_frozen_seeds_40.on_one.REPAIRED_COPY | **red** | 61 | 2.0 | 3 |
| test_region_lands_medium_frozen_seeds_8.on_one.REPAIRED_COPY | **red** | 49 | 2.0 | 3 |
| test_region_lands_seeds_40.on_home_8436e257 | PASS | 219 | 2.0 | 3 |

test_region_lands_medium_frozen_seeds_40.on_one.REPAIRED_COPY:
```
FAIL no dunes, savanna or jungle below warm, no glacier or tundra above cold (1)
FAIL no land more than one step of warmth from its world: 34 degrees at most (savanna in medium frozen seed 4)
FAIL the smallest land's whole piece is 0.09 km2 (glacier in medium frozen seed 12)
FAIL no land takes half a country of five lands and more: 0.58 (tundra in medium frozen seed 23) ["glacier", "lakeland", "mixed_forest", "steppe", "temperate_meadow", "tundra"] [0.0849609375, 0.0693359375, 0.087890625, 0.0634765625, 0.111328125, 0.5830078125] { "biomes_patched": 4 }
SUMMARY 4 FAILED (40 worlds)
```

test_region_lands_medium_frozen_seeds_8.on_one.REPAIRED_COPY:
```
FAIL no dunes, savanna or jungle below warm, no glacier or tundra above cold (1)
FAIL no land more than one step of warmth from its world: 34 degrees at most (savanna in medium frozen seed 4)
SUMMARY 2 FAILED (8 worlds)
```

test_region_lands_medium_frozen_seeds_40.on_one.REPAIRED_COPY, all L, T, W, Q and S lines:
```
L medium  frozen    lands 6 to 6, mean 6.0; 7 different sets in 40; smallest whole piece 0.09 km2; in every one: ["glacier", "mixed_forest", "temperate_meadow", "tundra"] (486 ms a world)
L         { "glacier": 40, "lakeland": 24, "mixed_forest": 40, "pine_upland": 32, "temperate_meadow": 40, "tundra": 40, "steppe": 19, "savanna": 1, "highland_moor": 1, "birch_hills": 2, "fen": 1 }; ground for 0.0 usual ones on the mean
L         most often: ["18 x [\"glacier\", \"lakeland\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\", \"tundra\"]", "12 x [\"glacier\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\", \"tundra\"]", "5 x [\"glacier\", \"lakeland\", \"mixed_forest\", \"steppe\", \"temperate_meadow\", \"tundra\"]"]
T alpine             frozen 0
T ashlands           frozen 0
T badlands           frozen 0
T birch_hills        frozen 2
T blossom_vale       frozen 0
T cactus_scrub       frozen 0
T chalk_downs        frozen 0
T crystal_barrens    frozen 0
T deepwood           frozen 0
T desert_dunes       frozen 0
T fen                frozen 1
T fungal_forest      frozen 0
T glacier            frozen 40
T highland_moor      frozen 1
T jungle             frozen 0
T karst              frozen 0
T lakeland           frozen 24
T laurel_forest      frozen 0
T mixed_forest       frozen 40
T necropolis_plain   frozen 0
T obsidian_fields    frozen 0
T olive_terraces     frozen 0
T pine_upland        frozen 32
T redrock_canyon     frozen 0
T savanna            frozen 1
T steppe             frozen 19
T taiga              frozen 0
T temperate_meadow   frozen 40
T tundra             frozen 40
T witchwood          frozen 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [33, 1, 21] }
```

test_region_lands_medium_frozen_seeds_8.on_one.REPAIRED_COPY, all L, T, W, Q and S lines:
```
L medium  frozen    lands 6 to 6, mean 6.0; 4 different sets in 8; smallest whole piece 0.14 km2; in every one: ["glacier", "mixed_forest", "temperate_meadow", "tundra"] (680 ms a world)
L         { "glacier": 8, "lakeland": 3, "mixed_forest": 8, "pine_upland": 7, "temperate_meadow": 8, "tundra": 8, "steppe": 5, "savanna": 1 }; ground for 0.0 usual ones on the mean
L         most often: ["4 x [\"glacier\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\", \"tundra\"]", "2 x [\"glacier\", \"lakeland\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\", \"tundra\"]", "1 x [\"glacier\", \"mixed_forest\", \"pine_upland\", \"savanna\", \"temperate_meadow\", \"tundra\"]"]
T alpine             frozen 0
T ashlands           frozen 0
T badlands           frozen 0
T birch_hills        frozen 0
T blossom_vale       frozen 0
T cactus_scrub       frozen 0
T chalk_downs        frozen 0
T crystal_barrens    frozen 0
T deepwood           frozen 0
T desert_dunes       frozen 0
T fen                frozen 0
T fungal_forest      frozen 0
T glacier            frozen 8
T highland_moor      frozen 0
T jungle             frozen 0
T karst              frozen 0
T lakeland           frozen 3
T laurel_forest      frozen 0
T mixed_forest       frozen 8
T necropolis_plain   frozen 0
T obsidian_fields    frozen 0
T olive_terraces     frozen 0
T pine_upland        frozen 7
T redrock_canyon     frozen 0
T savanna            frozen 1
T steppe             frozen 5
T taiga              frozen 0
T temperate_meadow   frozen 8
T tundra             frozen 8
T witchwood          frozen 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [6, 0, 3] }
```

test_region_lands_seeds_40.on_home_8436e257, all L, T, W, Q and S lines:
```
L tiny    frozen    lands 3 to 5, mean 3.7; 3 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (325 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "skyshard_reach": 3 }; ground for 3.0 usual ones on the mean
L         most often: ["23 x [\"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]", "14 x [\"glacier\", \"taiga\", \"tundra\"]", "3 x [\"crystal_barrens\", \"glacier\", \"skyshard_reach\", \"taiga\", \"tundra\"]"]
L tiny    cold      lands 4 to 8, mean 6.3; 25 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga"] (328 ms a world)
L         { "birch_hills": 33, "crystal_barrens": 26, "fen": 5, "glacier": 40, "pine_upland": 30, "taiga": 40, "highland_moor": 24, "tundra": 38, "alpine": 7, "necropolis_plain": 3, "skyshard_reach": 3, "lakeland": 3 }; ground for 6.5 usual ones on the mean
L         most often: ["8 x [\"birch_hills\", \"crystal_barrens\", \"glacier\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"crystal_barrens\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]"]
L tiny    temperate lands 6 to 8, mean 6.6; 40 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (419 ms a world)
L         { "deepwood": 9, "fungal_forest": 5, "highland_moor": 25, "karst": 14, "pine_upland": 31, "temperate_meadow": 40, "witchwood": 9, "fen": 9, "birch_hills": 27, "mixed_forest": 23, "steppe": 17, "taiga": 5, "blossom_vale": 7, "crystal_barrens": 6, "necropolis_plain": 8, "lakeland": 7, "ashlands": 8, "alpine": 2, "badlands": 4, "chalk_downs": 6, "skyshard_reach": 3 }; ground for 12.9 usual ones on the mean
L         most often: ["1 x [\"badlands\", \"birch_hills\", \"highland_moor\", \"pine_upland\", \"steppe\", \"temperate_meadow\"]", "1 x [\"ashlands\", \"birch_hills\", \"blossom_vale\", \"highland_moor\", \"pine_upland\", \"skyshard_reach\", \"steppe\", \"temperate_meadow\"]", "1 x [\"birch_hills\", \"chalk_downs\", \"crystal_barrens\", \"pine_upland\", \"skyshard_reach\", \"steppe\", \"taiga\", \"temperate_meadow\"]"]
L tiny    warm      lands 6 to 8, mean 6.8; 36 different sets in 40; smallest whole piece 0.09 km2; in every one: ["olive_terraces"] (321 ms a world)
L         { "ashlands": 10, "blossom_vale": 13, "deepwood": 5, "fungal_forest": 15, "karst": 39, "laurel_forest": 28, "olive_terraces": 40, "jungle": 1, "necropolis_plain": 11, "badlands": 13, "redrock_canyon": 12, "savanna": 27, "steppe": 25, "oasis": 6, "obsidian_fields": 3, "mixed_forest": 2, "cactus_scrub": 7, "chalk_downs": 3, "crystal_barrens": 7, "skyshard_reach": 3 }; ground for 7.9 usual ones on the mean
L         most often: ["3 x [\"blossom_vale\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"steppe\"]", "3 x [\"fungal_forest\", \"karst\", \"laurel_forest\", \"necropolis_plain\", \"olive_terraces\", \"savanna\"]", "1 x [\"badlands\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"redrock_canyon\", \"steppe\"]"]
L tiny    hot       lands 4 to 8, mean 6.3; 36 different sets in 40; smallest whole piece 0.13 km2; in every one: ["savanna"] (363 ms a world)
L         { "ashlands": 6, "cactus_scrub": 35, "jungle": 18, "karst": 29, "laurel_forest": 10, "savanna": 40, "obsidian_fields": 16, "badlands": 12, "desert_dunes": 21, "redrock_canyon": 26, "oasis": 15, "crystal_barrens": 9, "olive_terraces": 11, "skyshard_reach": 3 }; ground for 5.3 usual ones on the mean
L         most often: ["2 x [\"cactus_scrub\", \"jungle\", \"karst\", \"laurel_forest\", \"obsidian_fields\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"oasis\", \"obsidian_fields\", \"redrock_canyon\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"obsidian_fields\", \"redrock_canyon\", \"savanna\"]"]
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (310 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }; ground for 3.3 usual ones on the mean
L         most often: ["15 x [\"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]", "10 x [\"glacier\", \"taiga\", \"tundra\"]", "8 x [\"alpine\", \"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]"]
L medium  cold      lands 5 to 9, mean 7.6; 23 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (578 ms a world)
L         { "birch_hills": 37, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 28, "taiga": 40, "tundra": 40, "lakeland": 7, "pine_upland": 34, "alpine": 31, "necropolis_plain": 8, "skyshard_reach": 3 }; ground for 7.4 usual ones on the mean
L         most often: ["3 x [\"birch_hills\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"necropolis_plain\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"lakeland\", \"pine_upland\", \"taiga\", \"tundra\"]"]
L medium  temperate lands 7 to 10, mean 8.6; 38 different sets in 40; smallest whole piece 0.13 km2; in every one: ["temperate_meadow"] (626 ms a world)
L         { "alpine": 15, "deepwood": 13, "fen": 11, "fungal_forest": 11, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 35, "birch_hills": 30, "steppe": 22, "blossom_vale": 13, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 7, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }; ground for 13.8 usual ones on the mean
L         most often: ["2 x [\"alpine\", \"birch_hills\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\"]", "2 x [\"birch_hills\", \"deepwood\", \"fen\", \"fungal_forest\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\"]", "1 x [\"alpine\", \"ashlands\", \"birch_hills\", \"highland_moor\", \"karst\", \"pine_upland\", \"skyshard_reach\", \"steppe\", \"taiga\", \"temperate_meadow\"]"]
L medium  warm      lands 7 to 11, mean 8.5; 38 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "olive_terraces"] (587 ms a world)
L         { "ashlands": 19, "blossom_vale": 18, "deepwood": 7, "fungal_forest": 23, "jungle": 4, "karst": 40, "laurel_forest": 35, "olive_terraces": 40, "badlands": 18, "cactus_scrub": 10, "chalk_downs": 15, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "mixed_forest": 3, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }; ground for 9.3 usual ones on the mean
L         most often: ["2 x [\"blossom_vale\", \"chalk_downs\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"steppe\"]", "2 x [\"badlands\", \"chalk_downs\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"redrock_canyon\", \"savanna\", \"steppe\"]", "1 x [\"ashlands\", \"badlands\", \"cactus_scrub\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"skyshard_reach\", \"steppe\"]"]
L medium  hot       lands 4 to 10, mean 7.8; 37 different sets in 40; smallest whole piece 0.13 km2; in every one: ["savanna"] (568 ms a world)
L         { "ashlands": 13, "cactus_scrub": 35, "jungle": 20, "karst": 36, "laurel_forest": 20, "olive_terraces": 35, "savanna": 40, "obsidian_fields": 15, "badlands": 22, "desert_dunes": 23, "redrock_canyon": 30, "oasis": 13, "crystal_barrens": 7, "skyshard_reach": 3 }; ground for 6.9 usual ones on the mean
L         most often: ["2 x [\"cactus_scrub\", \"jungle\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"karst\", \"oasis\", \"obsidian_fields\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"karst\", \"oasis\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]"]
T alpine             frozen 13  cold 38  temperate 17  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 17  warm 29  hot 19
T badlands           frozen 0  cold 0  temperate 8  warm 31  hot 34
T birch_hills        frozen 0  cold 70  temperate 57  warm 1  hot 0
T blossom_vale       frozen 0  cold 0  temperate 20  warm 31  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 17  hot 70
T chalk_downs        frozen 0  cold 0  temperate 17  warm 18  hot 0
T crystal_barrens    frozen 52  cold 52  temperate 10  warm 13  hot 16
T deepwood           frozen 0  cold 0  temperate 22  warm 12  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 44
T fen                frozen 0  cold 15  temperate 20  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 16  warm 38  hot 0
T glacier            frozen 80  cold 80  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 52  temperate 60  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 5  hot 38
T karst              frozen 0  cold 0  temperate 42  warm 79  hot 65
T lakeland           frozen 0  cold 10  temperate 14  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 63  hot 30
T mixed_forest       frozen 0  cold 0  temperate 47  warm 5  hot 0
T necropolis_plain   frozen 0  cold 11  temperate 20  warm 17  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 7  hot 31
T olive_terraces     frozen 0  cold 0  temperate 0  warm 80  hot 46
T pine_upland        frozen 0  cold 64  temperate 66  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 30  hot 56
T savanna            frozen 0  cold 0  temperate 0  warm 61  hot 80
T steppe             frozen 0  cold 0  temperate 39  warm 58  hot 0
T taiga              frozen 80  cold 80  temperate 13  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 80  warm 0  hot 0
T tundra             frozen 80  cold 78  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 18  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [22, 0, 0], "cold": [28, 13, 7], "temperate": [45, 19, 12], "warm": [28, 0, 0], "hot": [13, 0, 0] }
```
