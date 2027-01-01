# Result 0101_125621_worldgen-k1-p4_gt4 (FINAL)
- branch: claude/prod-worldgen-five-try51-p4; run on a8ecbedf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

**GT4 has both counts.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_plan_dump | dark_age:3:5 frontier_colonies:1:5 free_cities:1:5 | PASS | 322 | 3.6 | 0 | - | a8ecbedf |
| zz_bio5 | - | PASS | 145 | 3.7 | 0 | - | a8ecbedf |

zz_plan_dump, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  misses { "taken": 3521, "street": 358, "door": 20, "outline": 38, "row": 167, "relief": 7, "wet": 4, "cut_road": 3, "wall_road": 1 }
DUMP dark_age:3:5 settlement_hamlet_4 Zanodor city of clanfolk, 197 houses, 15 quarters, ruled by realm, river 110 m, water 999 m, walls 148, wealth 3
  misses { "taken": 3226, "street": 361, "door": 12, "outline": 251, "row": 108 }
DUMP dark_age:3:5 settlement_hamlet_5 Yrestead town of clanfolk, 67 houses, 5 quarters, ruled by -, river 128 m, water 999 m, walls 88, wealth 3
TIME 129079 ms
  misses { "taken": 2514, "street": 271, "door": 7, "wet": 29, "outline": 208, "row": 31, "wall_wet": 1 }
DUMP frontier_colonies:1:5 settlement_hamlet_4 Fenothas town of clanfolk, 58 houses, 4 quarters, ruled by realm, river 100 m, water 999 m, walls 89, wealth 2
  misses { "street": 209, "taken": 1990, "door": 10, "outline": 127, "wet": 12, "row": 51 }
DUMP frontier_colonies:1:5 settlement_hamlet_5 Ashilwyn town of hearthfolk, 58 houses, 5 quarters, ruled by -, river 99 m, water 999 m, walls 0, wealth 2
TIME 88015 ms
  misses { "taken": 3924, "street": 437, "door": 13, "wet": 10, "outline": 42, "row": 108, "cut_road": 1, "wall_wet": 3 }
DUMP free_cities:1:5 settlement_hamlet_4 Wilowyn city of fjordfolk, 256 houses, 13 quarters, ruled by realm, river 96 m, water 999 m, walls 173, wealth 3
  misses { "street": 177, "taken": 1874, "door": 9, "outline": 55, "row": 79 }
DUMP free_cities:1:5 settlement_hamlet_5 Fenunmere town of hearthfolk, 89 houses, 7 quarters, ruled by -, river 2823 m, water 999 m, walls 0, wealth 3
TIME 56157 ms
```

zz_bio5, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
ok   every listed biome (39) has a look and a registry file []
ok   every class ramp has 3-6 valid sRGB shades []
ok   no two biomes share a turf ramp (39 distinct of 39)
ok   no two biomes share even the meadow class (39 of 39)
ok   badlands strata are earthy: no purple, saturation <= 0.6 []
     seed 1 biomes ["alpine", "birch_hills", "blossom_vale", "deepwood", "fungal_forest", "highland_moor", "karst", "laurel_forest", "necropolis_plain", "pine_upland", "taiga", "temperate_meadow"], extent [P: (-4352.0, -4352.0), S: (8704.0, 8704.0)]
     map 2176 x 2176 texels at 4.0 m, start (main thread) 11.2 ms, worker build 33831 ms
ok   the main-thread part of start() stays under 100 ms (11.2 ms)
FAIL the map builds on workers in 33831 ms
TILLED 5 ids ["alpine", "birch_hills", "blossom_vale", "deepwood", "fungal_forest", "highland_moor", "karst", "laurel_forest", "necropolis_plain", "pine_upland", "taiga", "temperate_meadow"]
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
NARROW 21 dir (-0.947722, 0.319098)
  -100 proj -0.00 a 1 b 11 tt 0.33 bel 0.17 tilled 74 m land 1 w ["0.00", "0.86", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.14"]
   -96 proj -0.04 a 1 b 11 tt 0.33 bel 0.11 tilled 71 m land 1 w ["0.00", "0.89", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.11"]
   -92 proj -0.10 a 1 b 11 tt 0.31 bel 0.08 tilled 68 m land 1 w ["0.00", "0.91", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.09"]
   -88 proj -0.15 a 1 b 11 tt 0.29 bel 0.06 tilled 65 m land 1 w ["0.00", "0.93", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.07"]
   -84 proj -0.19 a 1 b 11 tt 0.28 bel 0.03 tilled 63 m land 1 w ["0.00", "0.95", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.05"]
   -80 proj -0.22 a 1 b 11 tt 0.27 bel 0.01 tilled 60 m land 1 w ["0.00", "0.97", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.03"]
   -76 proj -0.22 a 1 b 11 tt 0.27 bel 0.01 tilled 58 m land 1 w ["0.00", "0.99", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.01"]
   -72 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 56 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -68 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 54 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -64 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 52 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -60 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 50 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -56 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 48 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -52 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 46 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -48 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 45 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -44 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 43 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -40 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 42 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -36 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 41 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -32 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 40 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -28 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 40 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -24 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 39 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -20 proj -0.23 a 1 b 1 tt 0.00 bel 0.00 tilled 39 m land 1 w ["0.00", "0.97", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.03", "0.00", "0.00"]
   -16 proj -0.23 a 1 b 9 tt 0.17 bel 0.00 tilled 39 m land 1 w ["0.00", "0.92", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.08", "0.00", "0.00"]
   -12 proj -0.23 a 1 b 9 tt 0.17 bel 0.00 tilled 39 m land 1 w ["0.00", "0.87", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.13", "0.00", "0.00"]
    -8 proj -0.23 a 1 b 9 tt 0.17 bel 0.00 tilled 39 m land 1 w ["0.00", "0.82", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.18", "0.00", "0.00"]
    -4 proj -0.23 a 1 b 9 tt 0.18 bel 0.00 tilled 39 m land 1 w ["0.00", "0.76", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.24", "0.00", "0.00"]
     0 proj -0.23 a 1 b 9 tt 0.21 bel 0.00 tilled 40 m land 1 w ["0.00", "0.70", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.30", "0.00", "0.00"]
     4 proj -0.23 a 1 b 9 tt 0.24 bel 0.00 tilled 40 m land 1 w ["0.00", "0.63", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.37", "0.00", "0.00"]
     8 proj -0.23 a 1 b 9 tt 0.27 bel 0.00 tilled 41 m land 1 w ["0.00", "0.56", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.44", "0.00", "0.00"]
    12 proj -0.21 a 1 b 9 tt 0.29 bel 0.00 tilled 42 m land 1 w ["0.00", "0.47", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.53", "0.00", "0.00"]
    16 proj -0.19 a 1 b 9 tt 0.31 bel 0.00 tilled 44 m land 1 w ["0.00", "0.37", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.63", "0.00", "0.00"]
    20 proj -0.14 a 1 b 9 tt 0.34 bel 0.00 tilled 45 m land 1 w ["0.00", "0.28", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.72", "0.00", "0.00"]
    24 proj -0.07 a 9 b 1 tt 0.62 bel 0.00 tilled 46 m land 1 w ["0.00", "0.17", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.83", "0.00", "0.00"]
    28 proj -0.02 a 9 b 1 tt 0.60 bel 0.00 tilled 48 m land 1 w ["0.00", "0.07", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.93", "0.00", "0.00"]
    32 proj 0.05 a 9 b 1 tt 0.58 bel 0.00 tilled 50 m land 1 w ["0.00", "0.05", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.95", "0.00", "0.00"]
    36 proj 0.17 a 9 b 1 tt 0.54 bel 0.00 tilled 52 m land 1 w ["0.00", "0.03", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.97", "0.00", "0.00"]
    40 proj 0.34 a 9 b 1 tt 0.49 bel 0.00 tilled 54 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    44 proj 0.54 a 9 b 1 tt 0.44 bel 0.00 tilled 56 m land 1 w ["0.00", "0.01", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.99", "0.00", "0.00"]
    48 proj 0.67 a 9 b 1 tt 0.40 bel 0.00 tilled 58 m land 1 w ["0.00", "0.01", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.99", "0.00", "0.00"]
    52 proj 0.81 a 9 b 1 tt 0.36 bel 0.00 tilled 61 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    56 proj 0.92 a 9 b 1 tt 0.32 bel 0.00 tilled 63 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    60 proj 1.00 a 9 b 1 tt 0.06 bel 0.00 tilled 66 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    64 proj 1.00 a 9 b 1 tt 0.05 bel 0.00 tilled 68 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    68 proj 1.00 a 9 b 1 tt 0.04 bel 0.00 tilled 71 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    72 proj 1.00 a 9 b 1 tt 0.02 bel 0.00 tilled 74 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    76 proj 1.00 a 9 b 1 tt 0.01 bel 0.00 tilled 77 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    80 proj 1.00 a 9 b 1 tt 0.00 bel 0.00 tilled 79 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    84 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 82 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    88 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 85 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    92 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 88 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    96 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 92 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
   100 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 95 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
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
NARROW 13 dir (-0.952953, 0.303118)
  -100 proj -0.00 a 1 b 11 tt 0.32 bel 0.15 tilled 69 m land 1 w ["0.00", "0.93", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.07"]
   -96 proj -0.05 a 1 b 11 tt 0.32 bel 0.11 tilled 66 m land 1 w ["0.00", "0.94", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.06"]
   -92 proj -0.11 a 1 b 11 tt 0.30 bel 0.07 tilled 63 m land 1 w ["0.00", "0.95", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.05"]
   -88 proj -0.14 a 1 b 11 tt 0.28 bel 0.06 tilled 60 m land 1 w ["0.00", "0.96", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.04"]
   -84 proj -0.16 a 1 b 11 tt 0.27 bel 0.04 tilled 58 m land 1 w ["0.00", "0.97", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.03"]
   -80 proj -0.19 a 1 b 11 tt 0.27 bel 0.03 tilled 55 m land 1 w ["0.00", "0.99", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.01"]
   -76 proj -0.20 a 1 b 1 tt 0.00 bel 0.01 tilled 52 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -72 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 50 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -68 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 48 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -64 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 45 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -60 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 43 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -56 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 41 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -52 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 40 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -48 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 38 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -44 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 36 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -40 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 35 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -36 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 34 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -32 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 33 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -28 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 32 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -24 proj -0.22 a 1 b 1 tt 0.00 bel 0.00 tilled 31 m land 1 w ["0.00", "0.96", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.04", "0.00", "0.00"]
   -20 proj -0.22 a 1 b 9 tt 0.17 bel 0.00 tilled 31 m land 1 w ["0.00", "0.91", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.09", "0.00", "0.00"]
   -16 proj -0.22 a 1 b 9 tt 0.16 bel 0.00 tilled 30 m land 1 w ["0.00", "0.86", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.14", "0.00", "0.00"]
   -12 proj -0.22 a 1 b 9 tt 0.15 bel 0.00 tilled 30 m land 1 w ["0.00", "0.80", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.20", "0.00", "0.00"]
    -8 proj -0.22 a 1 b 9 tt 0.15 bel 0.00 tilled 31 m land 1 w ["0.00", "0.75", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.25", "0.00", "0.00"]
    -4 proj -0.22 a 1 b 9 tt 0.15 bel 0.00 tilled 31 m land 1 w ["0.00", "0.69", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.31", "0.00", "0.00"]
     0 proj -0.22 a 1 b 9 tt 0.16 bel 0.00 tilled 31 m land 1 w ["0.00", "0.63", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.37", "0.00", "0.00"]
     4 proj -0.22 a 1 b 9 tt 0.17 bel 0.00 tilled 32 m land 1 w ["0.00", "0.56", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.44", "0.00", "0.00"]
     8 proj -0.22 a 1 b 9 tt 0.19 bel 0.00 tilled 33 m land 1 w ["0.00", "0.48", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.52", "0.00", "0.00"]
    12 proj -0.22 a 1 b 9 tt 0.21 bel 0.00 tilled 34 m land 1 w ["0.00", "0.39", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.61", "0.00", "0.00"]
    16 proj -0.22 a 1 b 9 tt 0.24 bel 0.00 tilled 35 m land 1 w ["0.00", "0.30", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.70", "0.00", "0.00"]
    20 proj -0.21 a 9 b 1 tt 0.73 bel 0.00 tilled 37 m land 1 w ["0.00", "0.19", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.81", "0.00", "0.00"]
    24 proj -0.19 a 9 b 1 tt 0.71 bel 0.00 tilled 38 m land 1 w ["0.00", "0.07", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.93", "0.00", "0.00"]
    28 proj -0.13 a 9 b 1 tt 0.66 bel 0.00 tilled 40 m land 1 w ["0.00", "0.01", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.99", "0.00", "0.00"]
    32 proj 0.00 a 9 b 1 tt 0.60 bel 0.00 tilled 42 m land 1 w ["0.00", "0.02", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.98", "0.00", "0.00"]
    36 proj 0.20 a 9 b 1 tt 0.53 bel 0.00 tilled 44 m land 1 w ["0.00", "0.01", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.99", "0.00", "0.00"]
    40 proj 0.41 a 9 b 1 tt 0.48 bel 0.00 tilled 46 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    44 proj 0.73 a 9 b 1 tt 0.38 bel 0.00 tilled 49 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    48 proj 0.92 a 9 b 1 tt 0.32 bel 0.00 tilled 51 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    52 proj 0.99 a 9 b 1 tt 0.26 bel 0.00 tilled 53 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    56 proj 1.00 a 9 b 1 tt 0.21 bel 0.00 tilled 56 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    60 proj 1.00 a 9 b 1 tt 0.15 bel 0.00 tilled 59 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    64 proj 1.00 a 9 b 1 tt 0.11 bel 0.00 tilled 61 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    68 proj 1.00 a 9 b 1 tt 0.08 bel 0.00 tilled 64 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    72 proj 1.00 a 9 b 1 tt 0.07 bel 0.00 tilled 67 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    76 proj 1.00 a 9 b 1 tt 0.05 bel 0.00 tilled 70 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    80 proj 1.00 a 9 b 1 tt 0.03 bel 0.00 tilled 73 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    84 proj 1.00 a 9 b 1 tt 0.01 bel 0.00 tilled 76 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    88 proj 1.00 a 9 b 1 tt 0.00 bel 0.00 tilled 79 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    92 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 82 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    96 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 85 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
   100 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 89 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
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
NARROW 12 dir (-0.957915, 0.287053)
  -100 proj -0.00 a 1 b 11 tt 0.32 bel 0.14 tilled 64 m land 1 w ["0.00", "0.97", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.03"]
   -96 proj -0.03 a 1 b 11 tt 0.31 bel 0.13 tilled 61 m land 1 w ["0.00", "0.97", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.03"]
   -92 proj -0.07 a 1 b 11 tt 0.29 bel 0.10 tilled 58 m land 1 w ["0.00", "0.98", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.02"]
   -88 proj -0.11 a 1 b 11 tt 0.27 bel 0.09 tilled 55 m land 1 w ["0.00", "0.98", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.02"]
   -84 proj -0.15 a 1 b 11 tt 0.27 bel 0.04 tilled 52 m land 1 w ["0.00", "0.99", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.01"]
   -80 proj -0.19 a 1 b 11 tt 0.27 bel 0.01 tilled 50 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -76 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 47 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -72 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 44 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -68 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 42 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -64 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 39 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -60 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 37 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -56 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 35 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -52 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 33 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -48 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 31 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -44 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 29 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -40 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 28 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -36 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 26 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -32 proj -0.21 a 1 b 1 tt 0.00 bel 0.00 tilled 25 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -28 proj -0.21 a 1 b 9 tt 0.14 bel 0.00 tilled 24 m land 1 w ["0.00", "0.96", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.04", "0.00", "0.00"]
   -24 proj -0.21 a 1 b 9 tt 0.13 bel 0.00 tilled 23 m land 1 w ["0.00", "0.92", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.08", "0.00", "0.00"]
   -20 proj -0.21 a 1 b 9 tt 0.12 bel 0.00 tilled 23 m land 1 w ["0.00", "0.88", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.12", "0.00", "0.00"]
   -16 proj -0.21 a 1 b 9 tt 0.12 bel 0.00 tilled 22 m land 1 w ["0.00", "0.83", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.17", "0.00", "0.00"]
   -12 proj -0.21 a 1 b 9 tt 0.12 bel 0.00 tilled 22 m land 1 w ["0.00", "0.78", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.22", "0.00", "0.00"]
    -8 proj -0.21 a 1 b 9 tt 0.12 bel 0.00 tilled 22 m land 1 w ["0.00", "0.72", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.28", "0.00", "0.00"]
    -4 proj -0.21 a 1 b 9 tt 0.13 bel 0.00 tilled 23 m land 1 w ["0.00", "0.65", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.35", "0.00", "0.00"]
     0 proj -0.21 a 1 b 9 tt 0.13 bel 0.00 tilled 23 m land 1 w ["0.00", "0.58", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.42", "0.00", "0.00"]
     4 proj -0.21 a 1 b 9 tt 0.14 bel 0.00 tilled 24 m land 1 w ["0.00", "0.50", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.50", "0.00", "0.00"]
     8 proj -0.21 a 1 b 9 tt 0.14 bel 0.00 tilled 25 m land 1 w ["0.00", "0.42", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.58", "0.00", "0.00"]
    12 proj -0.21 a 1 b 9 tt 0.14 bel 0.00 tilled 26 m land 1 w ["0.00", "0.34", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.66", "0.00", "0.00"]
    16 proj -0.21 a 9 b 1 tt 0.84 bel 0.00 tilled 27 m land 1 w ["0.00", "0.25", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.75", "0.00", "0.00"]
    20 proj -0.21 a 9 b 1 tt 0.81 bel 0.00 tilled 29 m land 1 w ["0.00", "0.15", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.85", "0.00", "0.00"]
    24 proj -0.21 a 9 b 1 tt 0.78 bel 0.00 tilled 30 m land 1 w ["0.00", "0.05", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.95", "0.00", "0.00"]
    28 proj -0.20 a 9 b 1 tt 0.74 bel 0.00 tilled 32 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    32 proj -0.16 a 9 b 1 tt 0.69 bel 0.00 tilled 34 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    36 proj -0.07 a 9 b 1 tt 0.64 bel 0.00 tilled 36 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    40 proj 0.10 a 9 b 1 tt 0.57 bel 0.00 tilled 39 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    44 proj 0.37 a 9 b 1 tt 0.49 bel 0.00 tilled 41 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    48 proj 0.67 a 9 b 1 tt 0.40 bel 0.00 tilled 44 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    52 proj 0.87 a 9 b 1 tt 0.33 bel 0.00 tilled 46 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    56 proj 0.97 a 9 b 1 tt 0.28 bel 0.00 tilled 49 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    60 proj 1.00 a 9 b 1 tt 0.23 bel 0.00 tilled 52 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    64 proj 1.00 a 9 b 1 tt 0.19 bel 0.00 tilled 55 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    68 proj 1.00 a 9 b 1 tt 0.15 bel 0.00 tilled 58 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    72 proj 1.00 a 9 b 1 tt 0.14 bel 0.00 tilled 61 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    76 proj 1.00 a 9 b 1 tt 0.11 bel 0.00 tilled 64 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    80 proj 1.00 a 9 b 1 tt 0.07 bel 0.00 tilled 67 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    84 proj 1.00 a 9 b 1 tt 0.03 bel 0.00 tilled 70 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    88 proj 1.00 a 9 b 1 tt 0.01 bel 0.00 tilled 73 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    92 proj 1.00 a 9 b 1 tt 0.00 bel 0.00 tilled 76 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    96 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 80 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
   100 proj 1.00 a 9 b 9 tt 0.00 bel 0.00 tilled 83 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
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
NARROW 17 dir (-0.962606, 0.270906)
  -100 proj -0.00 a 1 b 1 tt 0.00 bel 0.10 tilled 60 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -96 proj -0.04 a 1 b 1 tt 0.00 bel 0.08 tilled 57 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -92 proj -0.05 a 1 b 1 tt 0.00 bel 0.08 tilled 54 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -88 proj -0.07 a 1 b 11 tt 0.24 bel 0.06 tilled 51 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -84 proj -0.11 a 1 b 11 tt 0.24 bel 0.02 tilled 48 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -80 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 45 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -76 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 42 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -72 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 39 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -68 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 36 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -64 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 34 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -60 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 31 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -56 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 29 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -52 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 26 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -48 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 24 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -44 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 22 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -40 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 21 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -36 proj -0.13 a 1 b 1 tt 0.00 bel 0.00 tilled 19 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -32 proj -0.13 a 1 b 9 tt 0.11 bel 0.00 tilled 18 m land 1 w ["0.00", "0.98", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.02", "0.00", "0.00"]
   -28 proj -0.13 a 1 b 9 tt 0.09 bel 0.00 tilled 16 m land 1 w ["0.00", "0.94", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.06", "0.00", "0.00"]
   -24 proj -0.13 a 1 b 9 tt 0.09 bel 0.00 tilled 15 m land 1 w ["0.00", "0.91", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.09", "0.00", "0.00"]
   -20 proj -0.13 a 1 b 9 tt 0.08 bel 0.00 tilled 15 m land 1 w ["0.00", "0.86", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.14", "0.00", "0.00"]
   -16 proj -0.13 a 1 b 9 tt 0.08 bel 0.00 tilled 14 m land 1 w ["0.00", "0.82", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.18", "0.00", "0.00"]
   -12 proj -0.13 a 1 b 9 tt 0.08 bel 0.00 tilled 14 m land 1 w ["0.00", "0.77", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.23", "0.00", "0.00"]
    -8 proj -0.13 a 1 b 9 tt 0.07 bel 0.00 tilled 14 m land 1 w ["0.00", "0.71", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.29", "0.00", "0.00"]
    -4 proj -0.13 a 1 b 9 tt 0.07 bel 0.00 tilled 14 m land 1 w ["0.00", "0.64", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.36", "0.00", "0.00"]
     0 proj -0.13 a 1 b 9 tt 0.07 bel 0.00 tilled 15 m land 1 w ["0.00", "0.57", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.43", "0.00", "0.00"]
     4 proj -0.13 a 1 b 9 tt 0.07 bel 0.00 tilled 16 m land 1 w ["0.00", "0.49", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.51", "0.00", "0.00"]
     8 proj -0.13 a 1 b 9 tt 0.07 bel 0.00 tilled 17 m land 1 w ["0.00", "0.41", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.59", "0.00", "0.00"]
    12 proj -0.13 a 9 b 1 tt 0.92 bel 0.00 tilled 18 m land 1 w ["0.00", "0.33", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.67", "0.00", "0.00"]
    16 proj -0.13 a 9 b 1 tt 0.91 bel 0.00 tilled 19 m land 1 w ["0.00", "0.24", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.76", "0.00", "0.00"]
    20 proj -0.13 a 9 b 1 tt 0.88 bel 0.00 tilled 21 m land 1 w ["0.00", "0.15", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.85", "0.00", "0.00"]
    24 proj -0.13 a 9 b 1 tt 0.84 bel 0.00 tilled 23 m land 1 w ["0.00", "0.07", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.93", "0.00", "0.00"]
    28 proj -0.13 a 9 b 1 tt 0.80 bel 0.00 tilled 25 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    32 proj -0.13 a 9 b 1 tt 0.77 bel 0.00 tilled 27 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    36 proj -0.12 a 9 b 1 tt 0.73 bel 0.00 tilled 29 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    40 proj -0.05 a 9 b 1 tt 0.66 bel 0.00 tilled 32 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    44 proj 0.12 a 9 b 1 tt 0.58 bel 0.00 tilled 34 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    48 proj 0.35 a 9 b 1 tt 0.51 bel 0.00 tilled 37 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    52 proj 0.57 a 9 b 1 tt 0.44 bel 0.00 tilled 39 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    56 proj 0.76 a 9 b 1 tt 0.38 bel 0.00 tilled 42 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    60 proj 0.90 a 9 b 1 tt 0.33 bel 0.00 tilled 45 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    64 proj 0.97 a 9 b 1 tt 0.28 bel 0.00 tilled 48 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    68 proj 1.00 a 9 b 1 tt 0.25 bel 0.00 tilled 51 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    72 proj 1.00 a 9 b 1 tt 0.22 bel 0.00 tilled 55 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    76 proj 1.00 a 9 b 1 tt 0.17 bel 0.00 tilled 58 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    80 proj 1.00 a 9 b 1 tt 0.12 bel 0.00 tilled 61 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    84 proj 1.00 a 9 b 1 tt 0.07 bel 0.00 tilled 64 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    88 proj 1.00 a 9 b 1 tt 0.04 bel 0.00 tilled 68 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    92 proj 1.00 a 9 b 1 tt 0.02 bel 0.00 tilled 71 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
    96 proj 1.00 a 9 b 1 tt 0.01 bel 0.00 tilled 74 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
   100 proj 1.00 a 9 b 1 tt 0.00 bel 0.00 tilled 78 m land 1 w ["0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "1.00", "0.00", "0.00"]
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
NARROW 22 dir (-0.967025, 0.254682)
  -100 proj -0.00 a 1 b 1 tt 0.00 bel 0.06 tilled 57 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -96 proj -0.01 a 1 b 1 tt 0.00 bel 0.05 tilled 53 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -92 proj -0.02 a 1 b 1 tt 0.00 bel 0.04 tilled 50 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -88 proj -0.04 a 1 b 1 tt 0.00 bel 0.02 tilled 47 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -84 proj -0.05 a 1 b 1 tt 0.00 bel 0.00 tilled 43 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -80 proj -0.06 a 1 b 1 tt 0.00 bel 0.00 tilled 40 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
   -76 proj -0.06 a 1 b 1 tt 0.00 bel 0.00 tilled 37 m land 1 w ["0.00", "1.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00", "0.00"]
```
