# Result 1230_154109_worldgen_gt12 (complete, by GT12, 16:42 UTC)
- branch: claude/prod-worldgen-four-try2 @ f32e8a6fbc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **4 pass, 3 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2


Plans are not repeated alone. test_quarter_edge_places: 15 faults in QP1 (19 on 580f8a80, GT11), and one new row QP3, a wall on a door's path (seed 5, hamlet_5).

**test_biome_looks, once more alone: the map builds in 44.3 s on an empty box** (39.7 s beside other games; 7.0 s on the base 62c9a3d8 and 29.7 s on 580f8a80, GT11). So it is not the load. The list of borders is the same in both runs; six are under 20 m (10, 14, 15, 16, 17, 18).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_biome_looks.again | f32e8a6f | **FAIL** rc=1 | 258 | 3.2 | 0 | 0 |
| test_biome_looks | f32e8a6f | **FAIL** rc=1 | 273 | 3.2 | 0 | 2 |
| test_hamlet_book | f32e8a6f | pass | 503 | 3.3 | 0 | 2 |
| test_map_rim | f32e8a6f | pass | 74 | 3.3 | 0 | 2 |
| test_place_signs | f32e8a6f | pass | 48 | 3.0 | 0 | 2 |
| test_player_words | f32e8a6f | pass | 304 | 4.4 | 0 | 2 |
| test_quarter_edge_places | f32e8a6f | **FAIL** rc=1 | 680 | 3.3 | 0 | 2 |

**test_biome_looks.again** @ f32e8a6f (rc=1, 258 s)
```
     seed 1 biomes ["alpine", "birch_hills", "blossom_vale", "deepwood", "fungal_forest", "highland_moor", "karst", "laurel_forest", "necropolis_plain", "pine_upland", "taiga", "temperate_meadow"], extent [P: (-4352.0, -4352.0), S: (8704.0, 8704.0)]
     map 2176 x 2176 texels at 4.0 m, start (main thread) 10.9 ms, worker build 44342 ms
FAIL the map builds on workers in 44342 ms
     border blossom_vale -> highland_moor at (38, 539): change 0.272, 10-90 % width 70 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 50, a third land 0.00
     border temperate_meadow -> blossom_vale at (-507, 695): change 0.134, 10-90 % width 49 m, biggest 1 m step 9 %, worst step back 8 %, patchy metres 18, a third land 0.00
     border birch_hills -> pine_upland at (-486, 119): change 0.250, 10-90 % width 18 m, biggest 1 m step 7 %, worst step back 5 %, patchy metres 10, a third land 0.00
     border birch_hills -> pine_upland at (-520, -257): change 0.263, 10-90 % width 111 m, biggest 1 m step 4 %, worst step back 3 %, patchy metres 66, a third land 0.00
     border birch_hills -> pine_upland at (-376, -862): change 0.263, 10-90 % width 68 m, biggest 1 m step 11 %, worst step back 18 %, patchy metres 49, a third land 0.00
     border highland_moor -> alpine at (752, -495): change 0.188, 10-90 % width 81 m, biggest 1 m step 3 %, worst step back 7 %, patchy metres 47, a third land 0.00
FAIL every border changes colour over >= 20 m ([10, 14, 15, 16, 17, 18, 22, 25, 33, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
     border highland_moor -> pine_upland at (551, -363): change 0.171, 10-90 % width 33 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 27, a third land 0.00
     border fen -> deepwood at (457, 54): change 0.159, 10-90 % width 37 m, biggest 1 m step 3 %, worst step back 18 %, patchy metres 41, a third land 0.00
     at (900.0, 0.0, -700.0): { "biome": "alpine", "weights": { "alpine": 1.0 }, "sky_tint": "#6aa8f0", "light_tint": "#f8f8ff", "fog_color": "#d8e0e8", "fog_density": 0.0003 }
     ambience { "biome": "alpine", "day": { "cowbells": 1.0, "wind": 1.0, "marmot_whistle": 1.0 }, "night": { "wind_howl": 1.0, "ice_crack": 1.0 }, "music": { "alphorn": 1.0, "choir_bright": 1.0 }, "tags": { "majestic": 1.0, "open": 1.0 } }
     fauna { "critters": { "marmot": 1.0, "alpine_salamander": 1.0 }, "game": { "ibex": 1.0, "chamois": 1.0 }, "birds": { "chough": 1.0, "golden_eagle": 1.0, "lammergeier": 1.0 } }
     weather { "fronts": { "clear": 0.34782608695652, "cloudy": 0.26086956521739, "drizzle": 0.08695652173913, "rain": 0.17391304347826, "downpour": 0.04347826086957, "storm": 0.08695652173913 }, "specials": [{ "id": "whiteout", "weight": 0.4, "biome": "alpine" }, { "id": "alpenglow", "weight": 0.5, "biome": "alpine" }] }
FAIL: 354 passed, 2 failed
```

**test_biome_looks** @ f32e8a6f (rc=1, 273 s)
```
     seed 1 biomes ["alpine", "birch_hills", "blossom_vale", "deepwood", "fungal_forest", "highland_moor", "karst", "laurel_forest", "necropolis_plain", "pine_upland", "taiga", "temperate_meadow"], extent [P: (-4352.0, -4352.0), S: (8704.0, 8704.0)]
     map 2176 x 2176 texels at 4.0 m, start (main thread) 11.2 ms, worker build 39689 ms
FAIL the map builds on workers in 39689 ms
     border blossom_vale -> highland_moor at (38, 539): change 0.272, 10-90 % width 70 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 50, a third land 0.00
     border temperate_meadow -> blossom_vale at (-507, 695): change 0.134, 10-90 % width 49 m, biggest 1 m step 9 %, worst step back 8 %, patchy metres 18, a third land 0.00
     border birch_hills -> pine_upland at (-486, 119): change 0.250, 10-90 % width 18 m, biggest 1 m step 7 %, worst step back 5 %, patchy metres 10, a third land 0.00
     border birch_hills -> pine_upland at (-520, -257): change 0.263, 10-90 % width 111 m, biggest 1 m step 4 %, worst step back 3 %, patchy metres 66, a third land 0.00
     border birch_hills -> pine_upland at (-376, -862): change 0.263, 10-90 % width 68 m, biggest 1 m step 11 %, worst step back 18 %, patchy metres 49, a third land 0.00
     border highland_moor -> alpine at (752, -495): change 0.188, 10-90 % width 81 m, biggest 1 m step 3 %, worst step back 7 %, patchy metres 47, a third land 0.00
FAIL every border changes colour over >= 20 m ([10, 14, 15, 16, 17, 18, 22, 25, 33, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
     border highland_moor -> pine_upland at (551, -363): change 0.171, 10-90 % width 33 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 27, a third land 0.00
     border fen -> deepwood at (457, 54): change 0.159, 10-90 % width 37 m, biggest 1 m step 3 %, worst step back 18 %, patchy metres 41, a third land 0.00
     at (900.0, 0.0, -700.0): { "biome": "alpine", "weights": { "alpine": 1.0 }, "sky_tint": "#6aa8f0", "light_tint": "#f8f8ff", "fog_color": "#d8e0e8", "fog_density": 0.0003 }
     ambience { "biome": "alpine", "day": { "cowbells": 1.0, "wind": 1.0, "marmot_whistle": 1.0 }, "night": { "wind_howl": 1.0, "ice_crack": 1.0 }, "music": { "alphorn": 1.0, "choir_bright": 1.0 }, "tags": { "majestic": 1.0, "open": 1.0 } }
     fauna { "critters": { "marmot": 1.0, "alpine_salamander": 1.0 }, "game": { "ibex": 1.0, "chamois": 1.0 }, "birds": { "chough": 1.0, "golden_eagle": 1.0, "lammergeier": 1.0 } }
     weather { "fronts": { "clear": 0.34782608695652, "cloudy": 0.26086956521739, "drizzle": 0.08695652173913, "rain": 0.17391304347826, "downpour": 0.04347826086957, "storm": 0.08695652173913 }, "specials": [{ "id": "whiteout", "weight": 0.4, "biome": "alpine" }, { "id": "alpenglow", "weight": 0.5, "biome": "alpine" }] }
FAIL: 354 passed, 2 failed
```

**test_quarter_edge_places** @ f32e8a6f (rc=1, 680 s)
```
     seed 2 q0: open at (-500.7, 440.2)
     seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
     seed 2 q0: open at (-627.7, -766.7)
     seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in
     seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in
     seed 3 q0: open at (-41.7, 603.6)
     seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1)
     seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in
     seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in
     seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6)
     seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3)
     seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
     seed 5 settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5
FAIL QP1 50 quarters, 33 with a line, 4788 m of it, 78 ways in, 27 open on a side; 15 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in; seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in; seed 3 q0: open at (-41.7, 603.6); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in; seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in; seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6); seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3); seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
     seed 2 q0: open at (-500.7, 440.2)
     seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
     seed 2 q0: open at (-627.7, -766.7)
     seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in
     seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in
     seed 3 q0: open at (-41.7, 603.6)
     seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1)
     seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in
     seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in
     seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6)
     seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3)
     seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
     seed 5 settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5
FAIL QP3 1 breaches of the dressing's rule: seed 5 settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5
```
