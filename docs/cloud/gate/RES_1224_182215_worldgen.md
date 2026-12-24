# Result 1224_182215_worldgen (part, 2 to come, 18:36 UTC, by GT3)
- branch: claude/one @ b7919ac0a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

The trunk's rows: the test of 8436e257 laid over b7919ac0, line 133 with an empty default for `strange` and nothing else changed (REPAIRED_COPY). Only their L lines count, not the verdicts.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_medium_frozen_seeds_8.on_one.REPAIRED_COPY | **red** | 49 | 2.0 | 3 |

test_region_lands_medium_frozen_seeds_8.on_one.REPAIRED_COPY:
```
FAIL no dunes, savanna or jungle below warm, no glacier or tundra above cold (1)
FAIL no land more than one step of warmth from its world: 34 degrees at most (savanna in medium frozen seed 4)
SUMMARY 2 FAILED (8 worlds)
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
