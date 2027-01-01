# Result 0101_130849_worldgen-h2-p4_gt3 (FINAL, 13:26 UTC, by GT3)
- branch: claude/prod-worldgen-five-try53-p4 @ 2d7792696; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**FINAL.**
**GT3 has the whole of this list, on 2d7792696c, the voxel library built from this very sha.**
**test_biome_looks RED in one line of 513:** `FAIL every border changes colour over >= 20 m ([11, 14, 19, 25, 26, 33, 34, 36, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])`
Three of its 52 borders are too narrow: 11, 14 and 19 m.

**Every line, whole, of the runs that have ended:**

test_biome_looks
```
ok   every listed biome (39) has a look and a registry file []
ok   every class ramp has 3-6 valid sRGB shades []
ok   no two biomes share a turf ramp (39 distinct of 39)
ok   no two biomes share even the meadow class (39 of 39)
ok   badlands strata are earthy: no purple, saturation <= 0.6 []
     seed 1 biomes ["alpine", "birch_hills", "blossom_vale", "deepwood", "fungal_forest", "highland_moor", "karst", "laurel_forest", "necropolis_plain", "pine_upland", "taiga", "temperate_meadow"], extent [P: (-4352.0, -4352.0), S: (8704.0, 8704.0)]
     map 2176 x 2176 texels at 4.0 m, start (main thread) 9.1 ms, worker build 1266 ms
ok   the main-thread part of start() stays under 100 ms (9.1 ms)
ok   the map builds on workers in 1266 ms
ok   same seed, same map bytes (18939904 bytes)
ok   another seed, another map
ok   a frozen home lies white in field and wood (thinnest snow 1.00)
ok   planted: snow that thins above the snowline is caught (0.00)
ok   no snow lies in the valley of a home that is not frozen []
ok   planted: a frozen wood's drifts on the moor are caught (1.00)
     border highland_moor -> alpine at (1020, 0): change 0.188, 10-90 % width 41 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 30, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 0 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (30 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (474, 399): change 0.189, 10-90 % width 37 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 32, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/deepwood: near monotone (worst step back 2 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (32 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (92, 532): change 0.272, 10-90 % width 48 m, biggest 1 m step 4 %, worst step back 1 %, patchy metres 35, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (4 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 1 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (35 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-434, 742): change 0.134, 10-90 % width 36 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 21, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (3 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 0 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (21 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-471, 167): change 0.205, 10-90 % width 36 m, biggest 1 m step 3 %, worst step back 15 %, patchy metres 40, a third land 0.20
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 15 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (40 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-468, -175): change 0.234, 10-90 % width 41 m, biggest 1 m step 4 %, worst step back 12 %, patchy metres 52, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 12 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (52 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-441, -784): change 0.263, 10-90 % width 34 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 24, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 1 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (24 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (760, -619): change 0.188, 10-90 % width 66 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 30, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 3 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (30 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (1020, 17): change 0.188, 10-90 % width 43 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 41, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 0 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (498, 434): change 0.189, 10-90 % width 79 m, biggest 1 m step 3 %, worst step back 19 %, patchy metres 38, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/deepwood: near monotone (worst step back 19 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (38 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (83, 534): change 0.272, 10-90 % width 45 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 29, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (4 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 0 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (29 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-447, 735): change 0.134, 10-90 % width 25 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 20, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (4 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 0 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (20 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-474, 160): change 0.162, 10-90 % width 26 m, biggest 1 m step 4 %, worst step back 24 %, patchy metres 40, a third land 0.14
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 24 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (40 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-502, -198): change 0.263, 10-90 % width 108 m, biggest 1 m step 4 %, worst step back 13 %, patchy metres 49, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 13 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (49 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-428, -792): change 0.263, 10-90 % width 47 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 29, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 1 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (29 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (770, -606): change 0.188, 10-90 % width 120 m, biggest 1 m step 4 %, worst step back 15 %, patchy metres 42, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/alpine: near monotone (worst step back 15 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (42 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (1019, 34): change 0.188, 10-90 % width 49 m, biggest 1 m step 8 %, worst step back 0 %, patchy metres 34, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (8 %)
ok   border highland_moor/alpine: near monotone (worst step back 0 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (34 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (490, 442): change 0.189, 10-90 % width 80 m, biggest 1 m step 3 %, worst step back 19 %, patchy metres 45, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/deepwood: near monotone (worst step back 19 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (45 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (74, 535): change 0.272, 10-90 % width 48 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 31, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 2 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (31 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-459, 727): change 0.134, 10-90 % width 33 m, biggest 1 m step 5 %, worst step back 0 %, patchy metres 22, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (5 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 0 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (22 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-476, 152): change 0.127, 10-90 % width 19 m, biggest 1 m step 5 %, worst step back 29 %, patchy metres 41, a third land 0.07
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (5 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 29 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-499, -206): change 0.263, 10-90 % width 119 m, biggest 1 m step 3 %, worst step back 15 %, patchy metres 56, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 15 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (56 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-415, -799): change 0.263, 10-90 % width 49 m, biggest 1 m step 7 %, worst step back 1 %, patchy metres 27, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (7 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 1 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (27 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (780, -593): change 0.188, 10-90 % width 90 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 37, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 6 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (37 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (1019, 51): change 0.188, 10-90 % width 54 m, biggest 1 m step 6 %, worst step back 4 %, patchy metres 37, a third land 0.01
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (6 %)
ok   border highland_moor/alpine: near monotone (worst step back 4 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (37 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (483, 450): change 0.189, 10-90 % width 78 m, biggest 1 m step 3 %, worst step back 16 %, patchy metres 46, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/deepwood: near monotone (worst step back 16 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (46 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (65, 536): change 0.272, 10-90 % width 73 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 50, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 6 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (50 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-471, 720): change 0.134, 10-90 % width 58 m, biggest 1 m step 3 %, worst step back 5 %, patchy metres 23, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (3 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 5 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (23 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-479, 144): change 0.090, 10-90 % width 14 m, biggest 1 m step 7 %, worst step back 38 %, patchy metres 30, a third land 0.03
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (7 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 38 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (30 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-532, -231): change 0.263, 10-90 % width 113 m, biggest 1 m step 3 %, worst step back 16 %, patchy metres 71, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 16 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (71 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-401, -806): change 0.263, 10-90 % width 50 m, biggest 1 m step 6 %, worst step back 0 %, patchy metres 34, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (6 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 0 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (34 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (758, -556): change 0.188, 10-90 % width 104 m, biggest 1 m step 4 %, worst step back 24 %, patchy metres 56, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/alpine: near monotone (worst step back 24 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (56 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (1018, 69): change 0.188, 10-90 % width 45 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 28, a third land 0.11
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 2 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (28 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (475, 458): change 0.189, 10-90 % width 64 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 43, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/deepwood: near monotone (worst step back 3 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (43 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (56, 537): change 0.272, 10-90 % width 82 m, biggest 1 m step 4 %, worst step back 17 %, patchy metres 46, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (4 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 17 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (46 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-483, 712): change 0.134, 10-90 % width 61 m, biggest 1 m step 4 %, worst step back 6 %, patchy metres 41, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (4 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 6 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-481, 135): change 0.064, 10-90 % width 11 m, biggest 1 m step 8 %, worst step back 38 %, patchy metres 22, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (8 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 38 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (22 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-528, -239): change 0.263, 10-90 % width 120 m, biggest 1 m step 2 %, worst step back 21 %, patchy metres 69, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (2 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 21 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (69 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-388, -812): change 0.263, 10-90 % width 52 m, biggest 1 m step 6 %, worst step back 9 %, patchy metres 38, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (6 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 9 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (38 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (767, -543): change 0.188, 10-90 % width 122 m, biggest 1 m step 5 %, worst step back 16 %, patchy metres 69, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (5 %)
ok   border highland_moor/alpine: near monotone (worst step back 16 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (69 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (467, 466): change 0.188, 10-90 % width 52 m, biggest 1 m step 2 %, worst step back 1 %, patchy metres 43, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (2 %)
ok   border highland_moor/deepwood: near monotone (worst step back 1 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (43 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (47, 538): change 0.272, 10-90 % width 83 m, biggest 1 m step 3 %, worst step back 22 %, patchy metres 45, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 22 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (45 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-495, 703): change 0.134, 10-90 % width 63 m, biggest 1 m step 4 %, worst step back 11 %, patchy metres 39, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (4 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 11 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (39 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-524, -248): change 0.263, 10-90 % width 105 m, biggest 1 m step 3 %, worst step back 11 %, patchy metres 72, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 11 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (72 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-390, -855): change 0.263, 10-90 % width 71 m, biggest 1 m step 6 %, worst step back 26 %, patchy metres 39, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (6 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 26 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (39 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (743, -508): change 0.188, 10-90 % width 107 m, biggest 1 m step 5 %, worst step back 17 %, patchy metres 65, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (5 %)
ok   border highland_moor/alpine: near monotone (worst step back 17 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (65 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (459, 474): change 0.189, 10-90 % width 79 m, biggest 1 m step 5 %, worst step back 4 %, patchy metres 41, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (5 %)
ok   border highland_moor/deepwood: near monotone (worst step back 4 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (38, 539): change 0.272, 10-90 % width 70 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 50, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 2 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (50 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-507, 695): change 0.134, 10-90 % width 49 m, biggest 1 m step 9 %, worst step back 8 %, patchy metres 18, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (9 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 8 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (18 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-520, -257): change 0.263, 10-90 % width 111 m, biggest 1 m step 4 %, worst step back 3 %, patchy metres 66, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 3 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (66 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-376, -862): change 0.263, 10-90 % width 68 m, biggest 1 m step 11 %, worst step back 18 %, patchy metres 49, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (11 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 18 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (49 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (752, -495): change 0.188, 10-90 % width 81 m, biggest 1 m step 3 %, worst step back 7 %, patchy metres 47, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 7 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (47 metres off the smooth blend by > 15 %)
FAIL every border changes colour over >= 20 m ([11, 14, 19, 25, 26, 33, 34, 36, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
ok   planted: one soft border of 13 m among five wide ones is caught, and so is a run that met none
ok   a border between two looked biomes was found and sampled (52 sampled of 59 candidates)
     border highland_moor -> alpine at (1020, 0): change 0.188, 10-90 % width 41 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 30, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 0 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (30 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (474, 399): change 0.189, 10-90 % width 37 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 32, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/deepwood: near monotone (worst step back 2 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (32 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (92, 532): change 0.272, 10-90 % width 48 m, biggest 1 m step 4 %, worst step back 1 %, patchy metres 35, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (4 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 1 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (35 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-434, 742): change 0.134, 10-90 % width 36 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 21, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (3 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 0 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (21 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-471, 167): change 0.222, 10-90 % width 34 m, biggest 1 m step 5 %, worst step back 17 %, patchy metres 37, a third land 0.20
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (5 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 17 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (37 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-468, -175): change 0.234, 10-90 % width 41 m, biggest 1 m step 4 %, worst step back 12 %, patchy metres 52, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 12 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (52 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-441, -784): change 0.263, 10-90 % width 34 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 24, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 1 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (24 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (760, -619): change 0.188, 10-90 % width 66 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 30, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 3 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (30 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (1020, 17): change 0.188, 10-90 % width 43 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 41, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 0 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (498, 434): change 0.189, 10-90 % width 79 m, biggest 1 m step 3 %, worst step back 19 %, patchy metres 38, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/deepwood: near monotone (worst step back 19 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (38 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (83, 534): change 0.272, 10-90 % width 45 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 29, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (4 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 0 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (29 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-447, 735): change 0.134, 10-90 % width 25 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 20, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (4 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 0 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (20 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-474, 160): change 0.213, 10-90 % width 21 m, biggest 1 m step 5 %, worst step back 23 %, patchy metres 23, a third land 0.14
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (5 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 23 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (23 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-502, -198): change 0.263, 10-90 % width 108 m, biggest 1 m step 4 %, worst step back 13 %, patchy metres 49, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 13 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (49 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-428, -792): change 0.263, 10-90 % width 47 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 29, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 1 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (29 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (770, -606): change 0.188, 10-90 % width 120 m, biggest 1 m step 4 %, worst step back 15 %, patchy metres 42, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/alpine: near monotone (worst step back 15 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (42 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (1019, 34): change 0.188, 10-90 % width 49 m, biggest 1 m step 8 %, worst step back 0 %, patchy metres 34, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (8 %)
ok   border highland_moor/alpine: near monotone (worst step back 0 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (34 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (490, 442): change 0.189, 10-90 % width 80 m, biggest 1 m step 3 %, worst step back 19 %, patchy metres 45, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/deepwood: near monotone (worst step back 19 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (45 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (74, 535): change 0.272, 10-90 % width 48 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 31, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 2 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (31 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-459, 727): change 0.134, 10-90 % width 33 m, biggest 1 m step 5 %, worst step back 0 %, patchy metres 22, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (5 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 0 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (22 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-476, 152): change 0.216, 10-90 % width 13 m, biggest 1 m step 9 %, worst step back 22 %, patchy metres 26, a third land 0.07
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (9 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 22 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (26 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-499, -206): change 0.263, 10-90 % width 119 m, biggest 1 m step 3 %, worst step back 15 %, patchy metres 56, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 15 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (56 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-415, -799): change 0.263, 10-90 % width 49 m, biggest 1 m step 7 %, worst step back 1 %, patchy metres 27, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (7 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 1 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (27 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (780, -593): change 0.188, 10-90 % width 90 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 37, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 6 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (37 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (1019, 51): change 0.188, 10-90 % width 54 m, biggest 1 m step 6 %, worst step back 4 %, patchy metres 37, a third land 0.01
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (6 %)
ok   border highland_moor/alpine: near monotone (worst step back 4 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (37 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (483, 450): change 0.189, 10-90 % width 78 m, biggest 1 m step 3 %, worst step back 16 %, patchy metres 46, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/deepwood: near monotone (worst step back 16 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (46 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (65, 536): change 0.272, 10-90 % width 73 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 50, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 6 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (50 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-471, 720): change 0.134, 10-90 % width 58 m, biggest 1 m step 3 %, worst step back 5 %, patchy metres 23, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (3 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 5 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (23 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-479, 144): change 0.218, 10-90 % width 12 m, biggest 1 m step 8 %, worst step back 21 %, patchy metres 21, a third land 0.03
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (8 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 21 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (21 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-532, -231): change 0.263, 10-90 % width 113 m, biggest 1 m step 3 %, worst step back 16 %, patchy metres 71, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 16 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (71 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-401, -806): change 0.263, 10-90 % width 50 m, biggest 1 m step 6 %, worst step back 0 %, patchy metres 34, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (6 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 0 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (34 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (758, -556): change 0.188, 10-90 % width 104 m, biggest 1 m step 4 %, worst step back 24 %, patchy metres 56, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/alpine: near monotone (worst step back 24 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (56 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (1018, 69): change 0.188, 10-90 % width 45 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 28, a third land 0.11
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 2 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (28 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (475, 458): change 0.189, 10-90 % width 64 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 43, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/deepwood: near monotone (worst step back 3 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (43 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (56, 537): change 0.272, 10-90 % width 82 m, biggest 1 m step 4 %, worst step back 17 %, patchy metres 46, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (4 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 17 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (46 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-483, 712): change 0.134, 10-90 % width 61 m, biggest 1 m step 4 %, worst step back 6 %, patchy metres 41, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (4 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 6 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-481, 135): change 0.232, 10-90 % width 17 m, biggest 1 m step 6 %, worst step back 13 %, patchy metres 18, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (6 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 13 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (18 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-528, -239): change 0.263, 10-90 % width 120 m, biggest 1 m step 2 %, worst step back 21 %, patchy metres 69, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (2 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 21 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (69 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-388, -812): change 0.263, 10-90 % width 52 m, biggest 1 m step 6 %, worst step back 9 %, patchy metres 38, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (6 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 9 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (38 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (767, -543): change 0.188, 10-90 % width 122 m, biggest 1 m step 5 %, worst step back 16 %, patchy metres 69, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (5 %)
ok   border highland_moor/alpine: near monotone (worst step back 16 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (69 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (467, 466): change 0.188, 10-90 % width 52 m, biggest 1 m step 2 %, worst step back 1 %, patchy metres 43, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (2 %)
ok   border highland_moor/deepwood: near monotone (worst step back 1 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (43 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (47, 538): change 0.272, 10-90 % width 83 m, biggest 1 m step 3 %, worst step back 22 %, patchy metres 45, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 22 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (45 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-495, 703): change 0.134, 10-90 % width 63 m, biggest 1 m step 4 %, worst step back 11 %, patchy metres 39, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (4 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 11 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (39 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-484, 127): change 0.248, 10-90 % width 22 m, biggest 1 m step 5 %, worst step back 6 %, patchy metres 19, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (5 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 6 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (19 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-524, -248): change 0.263, 10-90 % width 105 m, biggest 1 m step 3 %, worst step back 11 %, patchy metres 72, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 11 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (72 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-390, -855): change 0.263, 10-90 % width 71 m, biggest 1 m step 6 %, worst step back 26 %, patchy metres 39, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (6 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 26 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (39 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (743, -508): change 0.188, 10-90 % width 107 m, biggest 1 m step 5 %, worst step back 17 %, patchy metres 65, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (5 %)
ok   border highland_moor/alpine: near monotone (worst step back 17 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (65 metres off the smooth blend by > 15 %)
     border highland_moor -> deepwood at (459, 474): change 0.189, 10-90 % width 79 m, biggest 1 m step 5 %, worst step back 4 %, patchy metres 41, a third land 0.00
ok   border highland_moor/deepwood: no 1 m step over 25 % of the change (5 %)
ok   border highland_moor/deepwood: near monotone (worst step back 4 %)
ok   border highland_moor/deepwood: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border blossom_vale -> highland_moor at (38, 539): change 0.272, 10-90 % width 70 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 50, a third land 0.00
ok   border blossom_vale/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border blossom_vale/highland_moor: near monotone (worst step back 2 %)
ok   border blossom_vale/highland_moor: patchy, not a plain gradient (50 metres off the smooth blend by > 15 %)
     border temperate_meadow -> blossom_vale at (-507, 695): change 0.134, 10-90 % width 49 m, biggest 1 m step 9 %, worst step back 8 %, patchy metres 18, a third land 0.00
ok   border temperate_meadow/blossom_vale: no 1 m step over 25 % of the change (9 %)
ok   border temperate_meadow/blossom_vale: near monotone (worst step back 8 %)
ok   border temperate_meadow/blossom_vale: patchy, not a plain gradient (18 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-486, 119): change 0.250, 10-90 % width 21 m, biggest 1 m step 4 %, worst step back 5 %, patchy metres 14, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 5 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (14 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-520, -257): change 0.263, 10-90 % width 111 m, biggest 1 m step 4 %, worst step back 3 %, patchy metres 66, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 3 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (66 metres off the smooth blend by > 15 %)
     border birch_hills -> pine_upland at (-376, -862): change 0.263, 10-90 % width 68 m, biggest 1 m step 11 %, worst step back 18 %, patchy metres 49, a third land 0.00
ok   border birch_hills/pine_upland: no 1 m step over 25 % of the change (11 %)
ok   border birch_hills/pine_upland: near monotone (worst step back 18 %)
ok   border birch_hills/pine_upland: patchy, not a plain gradient (49 metres off the smooth blend by > 15 %)
     border highland_moor -> alpine at (752, -495): change 0.188, 10-90 % width 81 m, biggest 1 m step 3 %, worst step back 7 %, patchy metres 47, a third land 0.00
ok   border highland_moor/alpine: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/alpine: near monotone (worst step back 7 %)
ok   border highland_moor/alpine: patchy, not a plain gradient (47 metres off the smooth blend by > 15 %)
ok   planted: the edge of a village's fields as it was, with clumps in its line, is caught ([12, 13, 17, 21, 21, 22, 25, 33, 34, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
     border fen -> deepwood at (460, 0): change 0.178, 10-90 % width 47 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 44, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 6 %)
ok   border fen/deepwood: patchy, not a plain gradient (44 metres off the smooth blend by > 15 %)
     border deepwood -> pine_upland at (750, 631): change 0.157, 10-90 % width 62 m, biggest 1 m step 4 %, worst step back 4 %, patchy metres 50, a third land 0.00
ok   border deepwood/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border deepwood/pine_upland: near monotone (worst step back 4 %)
ok   border deepwood/pine_upland: patchy, not a plain gradient (50 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-596, 1019): change 0.188, 10-90 % width 60 m, biggest 1 m step 4 %, worst step back 4 %, patchy metres 32, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 4 %)
ok   border fen/deepwood: patchy, not a plain gradient (32 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-584, 208): change 0.188, 10-90 % width 49 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 28, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 0 %)
ok   border fen/deepwood: patchy, not a plain gradient (28 metres off the smooth blend by > 15 %)
     border deepwood -> temperate_meadow at (-955, -358): change 0.154, 10-90 % width 68 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 42, a third land 0.00
ok   border deepwood/temperate_meadow: no 1 m step over 25 % of the change (3 %)
ok   border deepwood/temperate_meadow: near monotone (worst step back 3 %)
ok   border deepwood/temperate_meadow: patchy, not a plain gradient (42 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (123, -648): change 0.171, 10-90 % width 35 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 23, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (23 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (481, -391): change 0.171, 10-90 % width 48 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 16, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (16 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (460, 8): change 0.177, 10-90 % width 51 m, biggest 1 m step 4 %, worst step back 6 %, patchy metres 36, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 6 %)
ok   border fen/deepwood: patchy, not a plain gradient (36 metres off the smooth blend by > 15 %)
     border deepwood -> pine_upland at (739, 644): change 0.153, 10-90 % width 105 m, biggest 1 m step 3 %, worst step back 13 %, patchy metres 67, a third land 0.00
ok   border deepwood/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border deepwood/pine_upland: near monotone (worst step back 13 %)
ok   border deepwood/pine_upland: patchy, not a plain gradient (67 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-613, 1008): change 0.188, 10-90 % width 58 m, biggest 1 m step 5 %, worst step back 1 %, patchy metres 34, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (5 %)
ok   border fen/deepwood: near monotone (worst step back 1 %)
ok   border fen/deepwood: patchy, not a plain gradient (34 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-588, 198): change 0.188, 10-90 % width 51 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 26, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 0 %)
ok   border fen/deepwood: patchy, not a plain gradient (26 metres off the smooth blend by > 15 %)
     border deepwood -> temperate_meadow at (-949, -374): change 0.154, 10-90 % width 63 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 43, a third land 0.00
ok   border deepwood/temperate_meadow: no 1 m step over 25 % of the change (3 %)
ok   border deepwood/temperate_meadow: near monotone (worst step back 0 %)
ok   border deepwood/temperate_meadow: patchy, not a plain gradient (43 metres off the smooth blend by > 15 %)
     border fen -> highland_moor at (-238, -440): change 0.154, 10-90 % width 65 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 25, a third land 0.01
ok   border fen/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border fen/highland_moor: near monotone (worst step back 0 %)
ok   border fen/highland_moor: patchy, not a plain gradient (25 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (134, -646): change 0.171, 10-90 % width 31 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 19, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (19 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (487, -383): change 0.171, 10-90 % width 50 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 16, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (16 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (460, 15): change 0.171, 10-90 % width 51 m, biggest 1 m step 4 %, worst step back 10 %, patchy metres 35, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 10 %)
ok   border fen/deepwood: patchy, not a plain gradient (35 metres off the smooth blend by > 15 %)
     border deepwood -> pine_upland at (758, 683): change 0.157, 10-90 % width 80 m, biggest 1 m step 3 %, worst step back 5 %, patchy metres 56, a third land 0.00
ok   border deepwood/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border deepwood/pine_upland: near monotone (worst step back 5 %)
ok   border deepwood/pine_upland: patchy, not a plain gradient (56 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-630, 998): change 0.188, 10-90 % width 39 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 39, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 0 %)
ok   border fen/deepwood: patchy, not a plain gradient (39 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-591, 188): change 0.188, 10-90 % width 56 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 33, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 2 %)
ok   border fen/deepwood: patchy, not a plain gradient (33 metres off the smooth blend by > 15 %)
     border deepwood -> temperate_meadow at (-943, -390): change 0.154, 10-90 % width 71 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 41, a third land 0.00
ok   border deepwood/temperate_meadow: no 1 m step over 25 % of the change (3 %)
ok   border deepwood/temperate_meadow: near monotone (worst step back 3 %)
ok   border deepwood/temperate_meadow: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border fen -> highland_moor at (-230, -444): change 0.153, 10-90 % width 57 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 34, a third land 0.00
ok   border fen/highland_moor: no 1 m step over 25 % of the change (3 %)
ok   border fen/highland_moor: near monotone (worst step back 3 %)
ok   border fen/highland_moor: patchy, not a plain gradient (34 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (145, -644): change 0.171, 10-90 % width 46 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 27, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 1 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (27 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (494, -375): change 0.171, 10-90 % width 44 m, biggest 1 m step 5 %, worst step back 0 %, patchy metres 25, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (5 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (25 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (459, 23): change 0.162, 10-90 % width 35 m, biggest 1 m step 6 %, worst step back 16 %, patchy metres 39, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (6 %)
ok   border fen/deepwood: near monotone (worst step back 16 %)
ok   border fen/deepwood: patchy, not a plain gradient (39 metres off the smooth blend by > 15 %)
     border deepwood -> pine_upland at (805, 750): change 0.157, 10-90 % width 54 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 35, a third land 0.00
ok   border deepwood/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border deepwood/pine_upland: near monotone (worst step back 2 %)
ok   border deepwood/pine_upland: patchy, not a plain gradient (35 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-646, 987): change 0.188, 10-90 % width 36 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 26, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 0 %)
ok   border fen/deepwood: patchy, not a plain gradient (26 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-632, 189): change 0.188, 10-90 % width 75 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 44, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 6 %)
ok   border fen/deepwood: patchy, not a plain gradient (44 metres off the smooth blend by > 15 %)
     border deepwood -> temperate_meadow at (-936, -406): change 0.154, 10-90 % width 66 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 38, a third land 0.00
ok   border deepwood/temperate_meadow: no 1 m step over 25 % of the change (4 %)
ok   border deepwood/temperate_meadow: near monotone (worst step back 2 %)
ok   border deepwood/temperate_meadow: patchy, not a plain gradient (38 metres off the smooth blend by > 15 %)
     border fen -> highland_moor at (-223, -448): change 0.152, 10-90 % width 65 m, biggest 1 m step 7 %, worst step back 4 %, patchy metres 36, a third land 0.00
ok   border fen/highland_moor: no 1 m step over 25 % of the change (7 %)
ok   border fen/highland_moor: near monotone (worst step back 4 %)
ok   border fen/highland_moor: patchy, not a plain gradient (36 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (146, -603): change 0.171, 10-90 % width 60 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 24, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (24 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (532, -390): change 0.171, 10-90 % width 47 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 25, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (25 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (459, 31): change 0.163, 10-90 % width 37 m, biggest 1 m step 4 %, worst step back 15 %, patchy metres 34, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 15 %)
ok   border fen/deepwood: patchy, not a plain gradient (34 metres off the smooth blend by > 15 %)
     border deepwood -> pine_upland at (792, 764): change 0.157, 10-90 % width 46 m, biggest 1 m step 5 %, worst step back 3 %, patchy metres 35, a third land 0.00
ok   border deepwood/pine_upland: no 1 m step over 25 % of the change (5 %)
ok   border deepwood/pine_upland: near monotone (worst step back 3 %)
ok   border deepwood/pine_upland: patchy, not a plain gradient (35 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-663, 976): change 0.188, 10-90 % width 27 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 18, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 0 %)
ok   border fen/deepwood: patchy, not a plain gradient (18 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-635, 179): change 0.188, 10-90 % width 76 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 41, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 2 %)
ok   border fen/deepwood: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border deepwood -> temperate_meadow at (-929, -421): change 0.154, 10-90 % width 66 m, biggest 1 m step 4 %, worst step back 1 %, patchy metres 38, a third land 0.00
ok   border deepwood/temperate_meadow: no 1 m step over 25 % of the change (4 %)
ok   border deepwood/temperate_meadow: near monotone (worst step back 1 %)
ok   border deepwood/temperate_meadow: patchy, not a plain gradient (38 metres off the smooth blend by > 15 %)
     border fen -> highland_moor at (-215, -451): change 0.151, 10-90 % width 58 m, biggest 1 m step 9 %, worst step back 7 %, patchy metres 29, a third land 0.00
ok   border fen/highland_moor: no 1 m step over 25 % of the change (9 %)
ok   border fen/highland_moor: near monotone (worst step back 7 %)
ok   border fen/highland_moor: patchy, not a plain gradient (29 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (156, -600): change 0.171, 10-90 % width 65 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 33, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 2 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (33 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (539, -381): change 0.171, 10-90 % width 50 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 33, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 2 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (33 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (458, 39): change 0.163, 10-90 % width 35 m, biggest 1 m step 3 %, worst step back 15 %, patchy metres 22, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 15 %)
ok   border fen/deepwood: patchy, not a plain gradient (22 metres off the smooth blend by > 15 %)
     border deepwood -> pine_upland at (807, 805): change 0.157, 10-90 % width 57 m, biggest 1 m step 5 %, worst step back 3 %, patchy metres 35, a third land 0.00
ok   border deepwood/pine_upland: no 1 m step over 25 % of the change (5 %)
ok   border deepwood/pine_upland: near monotone (worst step back 3 %)
ok   border deepwood/pine_upland: patchy, not a plain gradient (35 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-679, 965): change 0.188, 10-90 % width 26 m, biggest 1 m step 6 %, worst step back 2 %, patchy metres 18, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (6 %)
ok   border fen/deepwood: near monotone (worst step back 2 %)
ok   border fen/deepwood: patchy, not a plain gradient (18 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-638, 168): change 0.188, 10-90 % width 72 m, biggest 1 m step 4 %, worst step back 6 %, patchy metres 34, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 6 %)
ok   border fen/deepwood: patchy, not a plain gradient (34 metres off the smooth blend by > 15 %)
     border deepwood -> temperate_meadow at (-886, -420): change 0.154, 10-90 % width 71 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 39, a third land 0.00
ok   border deepwood/temperate_meadow: no 1 m step over 25 % of the change (3 %)
ok   border deepwood/temperate_meadow: near monotone (worst step back 1 %)
ok   border deepwood/temperate_meadow: patchy, not a plain gradient (39 metres off the smooth blend by > 15 %)
     border fen -> highland_moor at (-208, -455): change 0.149, 10-90 % width 57 m, biggest 1 m step 10 %, worst step back 10 %, patchy metres 31, a third land 0.00
ok   border fen/highland_moor: no 1 m step over 25 % of the change (10 %)
ok   border fen/highland_moor: near monotone (worst step back 10 %)
ok   border fen/highland_moor: patchy, not a plain gradient (31 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (166, -597): change 0.171, 10-90 % width 60 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 35, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (35 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (545, -372): change 0.171, 10-90 % width 35 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 26, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (26 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (458, 46): change 0.161, 10-90 % width 31 m, biggest 1 m step 3 %, worst step back 17 %, patchy metres 33, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 17 %)
ok   border fen/deepwood: patchy, not a plain gradient (33 metres off the smooth blend by > 15 %)
     border deepwood -> pine_upland at (821, 847): change 0.157, 10-90 % width 67 m, biggest 1 m step 3 %, worst step back 5 %, patchy metres 49, a third land 0.00
ok   border deepwood/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border deepwood/pine_upland: near monotone (worst step back 5 %)
ok   border deepwood/pine_upland: patchy, not a plain gradient (49 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-695, 953): change 0.188, 10-90 % width 48 m, biggest 1 m step 4 %, worst step back 9 %, patchy metres 24, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 9 %)
ok   border fen/deepwood: patchy, not a plain gradient (24 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (-641, 157): change 0.188, 10-90 % width 64 m, biggest 1 m step 4 %, worst step back 7 %, patchy metres 30, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (4 %)
ok   border fen/deepwood: near monotone (worst step back 7 %)
ok   border fen/deepwood: patchy, not a plain gradient (30 metres off the smooth blend by > 15 %)
     border deepwood -> temperate_meadow at (-914, -452): change 0.154, 10-90 % width 65 m, biggest 1 m step 4 %, worst step back 3 %, patchy metres 41, a third land 0.00
ok   border deepwood/temperate_meadow: no 1 m step over 25 % of the change (4 %)
ok   border deepwood/temperate_meadow: near monotone (worst step back 3 %)
ok   border deepwood/temperate_meadow: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
     border fen -> highland_moor at (-200, -458): change 0.149, 10-90 % width 60 m, biggest 1 m step 11 %, worst step back 7 %, patchy metres 25, a third land 0.00
ok   border fen/highland_moor: no 1 m step over 25 % of the change (11 %)
ok   border fen/highland_moor: near monotone (worst step back 7 %)
ok   border fen/highland_moor: patchy, not a plain gradient (25 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (176, -594): change 0.171, 10-90 % width 46 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 29, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (4 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 0 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (29 metres off the smooth blend by > 15 %)
     border highland_moor -> pine_upland at (551, -363): change 0.171, 10-90 % width 33 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 27, a third land 0.00
ok   border highland_moor/pine_upland: no 1 m step over 25 % of the change (3 %)
ok   border highland_moor/pine_upland: near monotone (worst step back 1 %)
ok   border highland_moor/pine_upland: patchy, not a plain gradient (27 metres off the smooth blend by > 15 %)
     border fen -> deepwood at (457, 54): change 0.159, 10-90 % width 37 m, biggest 1 m step 3 %, worst step back 18 %, patchy metres 41, a third land 0.00
ok   border fen/deepwood: no 1 m step over 25 % of the change (3 %)
ok   border fen/deepwood: near monotone (worst step back 18 %)
ok   border fen/deepwood: patchy, not a plain gradient (41 metres off the smooth blend by > 15 %)
ok   every border changes colour over >= 20 m ([26, 27, 31, 31, 33, 35, 35, 35, 35, 36, 37, 37, 39, 44, 46, 46, 46, 47, 47, 48, 48, 49, 50, 50, 51, 51, 51, 54, 56, 57, 57, 57, 58, 58, 60, 60, 60, 60, 62, 63, 64, 65, 65, 65, 65, 66, 66, 67, 68, 71, 71, 72, 75, 76, 80, 105])
ok   planted: one soft border of 13 m among five wide ones is caught, and so is a run that met none
ok   a border between two looked biomes was found and sampled (56 sampled of 56 candidates)
ok   Belorgard's terrain and water materials keep the look path off
ok   the page materials are copies with the path on (same shader)
     at (900.0, 0.0, -700.0): { "biome": "alpine", "weights": { "alpine": 1.0 }, "sky_tint": "#6aa8f0", "light_tint": "#f8f8ff", "fog_color": "#d8e0e8", "fog_density": 0.0003 }
     ambience { "biome": "alpine", "day": { "cowbells": 1.0, "wind": 1.0, "marmot_whistle": 1.0 }, "night": { "wind_howl": 1.0, "ice_crack": 1.0 }, "music": { "alphorn": 1.0, "choir_bright": 1.0 }, "tags": { "majestic": 1.0, "open": 1.0 } }
     fauna { "critters": { "marmot": 1.0, "alpine_salamander": 1.0 }, "game": { "ibex": 1.0, "chamois": 1.0 }, "birds": { "chough": 1.0, "golden_eagle": 1.0, "lammergeier": 1.0 } }
     weather { "fronts": { "clear": 0.34782608695652, "cloudy": 0.26086956521739, "drizzle": 0.08695652173913, "rain": 0.17391304347826, "downpour": 0.04347826086957, "storm": 0.08695652173913 }, "specials": [{ "id": "whiteout", "weight": 0.4, "biome": "alpine" }, { "id": "alpenglow", "weight": 0.5, "biome": "alpine" }] }
ok   atmosphere_at answers (alpine)
ok   ambience_at, fauna_at and weather_odds_at answer
ok   tint_snapshot carries the blended tints
ok   planted: 6 of 96 shown blocks find no layer for their covers
ok   when others go the ones that waited get theirs (0 without)
FAIL: 512 passed, 1 failed
```

test_every_script_loads
```
PASS ES0 4416 scripts load  []
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

test_home_place
```
PASS HP2 a journey that asks for nothing begins in the basin
PASS HP2b the basin answers with its own places
PASS HP1 a journey begun in Wilowyn has it for its home, with all a beginning needs
PASS HP1b and each stands in it
PASS HP1c asked twice it says the same
PASS HP4 the first dungeon on the way from Wilowyn lies nearer to it than to the basin ({ "site": "site_15", "pos": (-540.0, -3300.0), "way_m": 473.0625 }; from the basin it is site_9)
PASS HP3 a place left to the seed is settled, and the same on every run
PASS HP3b a place this country has not is the basin
PASS HP3c the save carries the word
PASS HP3e and is read back
PASS HP3d planted: a save without it has its home in the basin, whatever its settings ask for
test_home_place: PASS
```

test_look_map
```
PASS LM0 number 3: the kernel makes the map
PASS LM1 number 3: 640 x 640 texels, the kernel's and the script's the same (0 unlike); kernel 212 ms, script 7540 ms; 109eb73dbac8eddf
PASS LM2 number 3: one worker alone makes the same map (180 ms)
PASS LM3 planted: one texel that differs is caught
PASS LM0 number 4: the kernel makes the map
PASS LM1 number 4: 2176 x 2176 texels, the kernel's and the script's the same (0 unlike); kernel 1242 ms, script 39366 ms; 88709f24a986ad4a
PASS LM2 number 4: one worker alone makes the same map (1228 ms)
PASS LM3 planted: one texel that differs is caught
PASS LM0 number 5: the kernel makes the map
PASS LM1 number 5: 2176 x 2176 texels, the kernel's and the script's the same (0 unlike); kernel 1228 ms, script 37570 ms; e3acf3c5e49c4f73
PASS LM2 number 5: one worker alone makes the same map (1335 ms)
PASS LM3 planted: one texel that differs is caught
test_look_map: PASS
```

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 158 | 3.7 | 2 |
| test_every_script_loads | PASS | 162 | 3.6 | 2 |
| test_home_place | PASS | 458 | 3.7 | 1 |
| test_look_map | PASS | 242 | 3.9 | 1 |

test_biome_looks:
```
FAIL every border changes colour over >= 20 m ([11, 14, 19, 25, 26, 33, 34, 36, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 512 passed, 1 failed
```
