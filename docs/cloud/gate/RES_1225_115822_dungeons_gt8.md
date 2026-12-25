# Result 1225_115822_dungeons_gt8 (final, 12:51 UTC, by GT8)
- branch: claude/prod-mouths-ten@982ded9e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_mouth_pads | **FAIL** | 1 | 226 | 0 | 0 |
| test_mouths_walked_SEED_1_COUNTRY_2 | PASS | 0 | 363 | 0 | 1 |
| test_mouths_walked_SEED_2_COUNTRY_3 | **FAIL** | 1 | 361 | 0 | 1 |
| test_mouths_walked_SEED_3_COUNTRY_3 | **FAIL** | 1 | 369 | 0 | 1 |

**test_mouth_pads** (rc=1, 226 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

       seed 1 number 2 entrance_site_1: 4.00 m of hard edge, steepest metre of the walk 0.62 m
       seed 1 number 2 entrance_site_2: 5.00 m of hard edge, steepest metre of the walk 0.75 m
       seed 1 number 2 entrance_site_3: 6.00 m of hard edge, steepest metre of the walk 0.75 m
       seed 1 number 2 entrance_site_4: 7.00 m of hard edge, steepest metre of the walk 0.59 m
       seed 1 number 2 entrance_site_5: 2.75 m of hard edge, steepest metre of the walk 0.17 m
       seed 1 number 2 entrance_site_6: 9.00 m of hard edge, steepest metre of the walk 1.00 m
       seed 1 number 2 entrance_site_7: 6.00 m of hard edge, steepest metre of the walk 0.54 m
       seed 1 number 2 entrance_site_8: 3.50 m of hard edge, steepest metre of the walk 0.25 m
       seed 1 number 2 entrance_site_9: 8.50 m of hard edge, steepest metre of the walk 0.50 m
       seed 1 number 2 entrance_site_10: 6.00 m of hard edge, steepest metre of the walk 0.50 m
       seed 1 number 2 entrance_site_11: 8.50 m of hard edge, steepest metre of the walk 0.50 m
       seed 1 number 2 entrance_site_12: 3.50 m of hard edge, steepest metre of the walk 0.50 m
       seed 1 number 3 entrance_site_1: 1.50 m of hard edge, steepest metre of the walk 0.22 m
       seed 1 number 3 entrance_site_2: 3.00 m of hard edge, steepest metre of the walk 0.27 m
       seed 1 number 3 entrance_site_3: 3.50 m of hard edge, steepest metre of the walk 0.22 m
       seed 1 number 3 entrance_site_4: 3.75 m of hard edge, steepest metre of the walk 0.19 m
       seed 1 number 3 entrance_site_5: 2.25 m of hard edge, steepest metre of the walk 0.07 m
       seed 1 number 3 entrance_site_6: 7.50 m of hard edge, steepest metre of the walk 0.46 m
       seed 1 number 3 entrance_site_7: 5.00 m of hard edge, steepest metre of the walk 0.19 m
       seed 1 number 3 entrance_site_8: 2.50 m of hard edge, steepest metre of the walk 0.09 m
       seed 1 number 3 entrance_site_9: 4.50 m of hard edge, steepest metre of the walk 0.25 m
       seed 1 number 3 entrance_site_10: 2.50 m of hard edge, steepest metre of the walk 0.17 m
       seed 1 number 3 entrance_site_11: 6.75 m of hard edge, steepest metre of the walk 0.22 m
       seed 1 number 3 entrance_site_12: 4.25 m of hard edge, steepest metre of the walk 0.18 m
       seed 2 number 2 entrance_site_1: 3.00 m of hard edge, steepest metre of the walk 0.75 m
       seed 2 number 2 entrance_site_2: 6.50 m of hard edge, steepest metre of the walk 0.75 m
       seed 2 number 2 entrance_site_3: 8.00 m of hard edge, steepest metre of the walk 0.25 m
       seed 2 number 2 entrance_site_4: 5.50 m of hard edge, steepest metre of the walk 0.50 m
       seed 2 number 2 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m
       seed 2 number 2 entrance_site_6: 4.00 m of hard edge, steepest metre of the walk 0.69 m
       seed 2 number 2 entrance_site_7: 3.75 m of hard edge, steepest metre of the walk 0.65 m
       seed 2 number 2 entrance_site_8: 2.00 m of hard edge, steepest metre of the walk 0.04 m
       seed 2 number 2 entrance_site_9: 14.00 m of hard edge, steepest metre of the walk 0.58 m
       seed 2 number 2 entrance_site_10: 3.75 m of hard edge, steepest metre of the walk 0.00 m
       seed 2 number 2 entrance_site_11: 1.50 m of hard edge, steepest metre of the walk 0.08 m
       seed 2 number 2 entrance_site_12: 0.50 m of hard edge, steepest metre of the walk 0.05 m
       seed 2 number 3 entrance_site_1: 3.50 m of hard edge, steepest metre of the walk 0.26 m
       seed 2 number 3 entrance_site_2: 4.75 m of hard edge, steepest metre of the walk 0.23 m
       seed 2 number 3 entrance_site_3: 3.75 m of hard edge, steepest metre of the walk 0.19 m
       seed 2 number 3 entrance_site_4: 3.00 m of hard edge, steepest metre of the walk 0.19 m
       seed 2 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m
       seed 2 number 3 entrance_site_6: 3.50 m of hard edge, steepest metre of the walk 0.26 m
       seed 2 number 3 entrance_site_7: 2.25 m of hard edge, steepest metre of the walk 0.24 m
       seed 2 number 3 entrance_site_8: 1.25 m of hard edge, steepest metre of the walk 0.02 m
       seed 2 number 3 entrance_site_9: 4.25 m of hard edge, steepest metre of the walk 0.17 m
       seed 2 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.00 m
       seed 2 number 3 entrance_site_11: 0.75 m of hard edge, steepest metre of the walk 0.03 m
       seed 2 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.02 m
       seed 3 number 2 entrance_site_1: 3.75 m of hard edge, steepest metre of the walk 0.25 m
       seed 3 number 2 entrance_site_2: 13.00 m of hard edge, steepest metre of the walk 0.75 m
       seed 3 number 2 entrance_site_3: 9.25 m of hard edge, steepest metre of the walk 0.50 m
       seed 3 number 2 entrance_site_4: 8.50 m of hard edge, steepest metre of the walk 0.50 m
       seed 3 number 2 entrance_site_5: 2.25 m of hard edge, steepest metre of the walk 0.00 m
       seed 3 number 2 entrance_site_6: 3.50 m of hard edge, steepest metre of the walk 0.50 m
       seed 3 number 2 entrance_site_7: 3.00 m of hard edge, steepest metre of the walk 0.60 m
       seed 3 number 2 entrance_site_8: 4.00 m of hard edge, steepest metre of the walk 0.65 m
       seed 3 number 2 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.02 m
       seed 3 number 2 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.03 m
       seed 3 number 2 entrance_site_11: 9.50 m of hard edge, steepest metre of the walk 0.25 m
       seed 3 number 2 entrance_site_12: 10.25 m of hard edge, steepest metre of the walk 0.50 m
       seed 3 number 3 entrance_site_1: 2.25 m of hard edge, steepest metre of the walk 0.09 m
       seed 3 number 3 entrance_site_2: 9.00 m of hard edge, steepest metre of the walk 0.43 m
       seed 3 number 3 entrance_site_3: 2.75 m of hard edge, steepest metre of the walk 0.14 m
       seed 3 number 3 entrance_site_4: 1.75 m of hard edge, steepest metre of the walk 0.16 m
       seed 3 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m
       seed 3 number 3 entrance_site_6: 3.25 m of hard edge, steepest metre of the walk 0.18 m
       seed 3 number 3 entrance_site_7: 3.50 m of hard edge, steepest metre of the walk 0.19 m
       seed 3 number 3 entrance_site_8: 1.75 m of hard edge, steepest metre of the walk 0.21 m
       seed 3 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.01 m
       seed 3 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.02 m
       seed 3 number 3 entrance_site_11: 4.50 m of hard edge, steepest metre of the walk 0.15 m
       seed 3 number 3 entrance_site_12: 5.00 m of hard edge, steepest metre of the walk 0.20 m
FAIL MP1 the pads of 36 mouths run out into the land: 9.00 m of hard edge at the worst
ok   MP1 the plant: number 2's pads have 189.2 m of it in all (number 3: 107.8 m)
ok   MP2 number 2's pads are the ones it always had
ok   MP3 no metre of a walk rises more than 0.46 m
MOUTH PADS: FAILED (3 passed, 1 failed)
```

**test_mouths_walked_SEED_1_COUNTRY_2** (rc=0, 363 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Fenunmere" at (-320, -520): grain, green round green, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (620, -280): timber, street round timber_yard, 25 buildings, clanfolk, deepwood
region settlement hamlet_3 "Belofell" at (100, -720): fish, strand round well_square, 29 buildings, clanfolk, fen
--- seed 1, the country of number 2, 12 mouths
ValleyWorld arrival: Actor1001 held at (-881.50, 54.07, 65.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-881.50, 54.07, 65.50) after 1.3 s
     sacrificial_altar entrance_site_1: walked; longest held up 0.12 s
ValleyWorld arrival: Actor1001 held at (899.54, 63.85, -138.57) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (899.54, 63.85, -138.57) after 3.0 s
     haunted_manor entrance_site_2: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (-898.50, 45.46, 540.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-898.50, 45.55, 540.00) after 4.3 s
     crypt entrance_site_3: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (-819.72, 59.40, -241.47) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-819.72, 59.40, -241.47) after 0.8 s
     sinkhole entrance_site_4: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (-577.00, 50.65, -638.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-577.00, 50.65, -638.50) after 1.0 s
     sacrificial_altar entrance_site_5: walked; longest held up 0.13 s
ValleyWorld arrival: Actor1001 held at (841.50, 53.21, 200.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (841.50, 53.21, 200.00) after 2.7 s
     abandoned_mine entrance_site_6: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (838.50, 57.15, -536.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (838.50, 57.15, -536.00) after 1.0 s
     ice_cave entrance_site_7: walked; longest held up 0.18 s
ValleyWorld arrival: Actor1001 held at (318.50, 31.65, 480.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (318.50, 31.65, 480.00) after 1.8 s
     monster_lair entrance_site_8: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-378.50, 61.90, -840.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-378.50, 61.90, -840.00) after 2.7 s
     barrow entrance_site_9: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (458.62, 21.40, 200.58) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (458.62, 21.40, 200.58) after 1.1 s
     sunken_temple entrance_site_10: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (521.50, 46.40, -600.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (521.50, 46.40, -600.00) after 1.4 s
     cave_mouth entrance_site_11: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (460.00, 42.40, -881.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (460.00, 42.40, -881.50) after 0.3 s
     ruined_tower entrance_site_12: walked; longest held up 0.18 s
ok   W1 12 of 12 mouths walked in and out by the forward key
ok   W1 never held up more than 0.18 s
ok   W2 at the foot of 12 of 12 the key picks the mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: PASS (4 checks, 0 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_mouths_walked_SEED_2_COUNTRY_3** (rc=1, 361 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Bramunstead" at (520, -120): timber, green round timber_yard, 24 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Halarven" at (-560, 200): stone, street round shrine_close, 22 buildings, clanfolk, karst
region settlement hamlet_3 "Osemar" at (-280, -580): fish, strand round well_square, 7 buildings, hearthfolk, fen
--- seed 2, the country of number 3, 12 mouths
ValleyWorld arrival: Actor1001 held at (-841.66, 52.89, -202.31) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-841.66, 52.89, -202.31) after 1.9 s
     haunted_manor entrance_site_1: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (861.40, 65.74, -159.47) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (861.40, 65.74, -159.47) after 5.1 s
     barrow entrance_site_2: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-821.50, 35.78, 300.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-821.50, 35.78, 300.00) after 0.4 s
ValleyWorld arrival: Actor1001 held at (-823.50, 35.55, 300.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-823.50, 35.55, 300.00) after 2.3 s
     cave_mouth entrance_site_3: walked; longest held up 2.40 s at (-823.52, 35.41, 300.0)
ValleyWorld arrival: Actor1001 held at (-860.00, 57.15, -501.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-860.00, 57.15, -501.50) after 0.9 s
     ruined_tower entrance_site_4: walked; longest held up 0.17 s
ValleyWorld arrival: Actor1001 held at (880.00, 61.95, 521.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (880.00, 61.95, 521.50) after 3.5 s
     abandoned_mine entrance_site_5: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-521.90, 27.40, -440.78) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-521.90, 27.40, -440.78) after 0.7 s
ValleyWorld arrival: Actor1001 held at (-524.02, 27.55, -439.97) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-524.02, 27.55, -439.97) after 0.4 s
     sacrificial_altar entrance_site_6: walked; longest held up 0.37 s at (-524.05, 27.38, -439.96)
     sunken_temple entrance_site_7: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (-701.63, 29.65, 557.77) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-701.63, 29.65, 557.77) after 2.2 s
     sinkhole entrance_site_8: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (818.50, 85.30, -480.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (818.50, 85.30, -480.00) after 4.7 s
     abandoned_mine entrance_site_9: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (520.00, 41.65, 181.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (520.00, 41.65, 181.50) after 3.8 s
     crypt entrance_site_10: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (859.72, 48.65, 118.53) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (859.72, 48.65, 118.53) after 0.2 s
     barrow entrance_site_11: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-318.50, 13.79, 0.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-318.50, 13.79, 0.00) after 0.9 s
     cave_mouth entrance_site_12: in: 2.24 m short of point 3 of 3, at (-312.92, 13.49, -0.17); longest held up 3.02 s at (-312.92, 13.49, -0.17)
FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_12: in: 2.24 m short of point 3 of 3, at (-312.92, 13.49, -0.17)
FAIL W1 never held up more than 3.02 s
FAIL W2 at the foot of 11 of 12 the key picks the mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_mouths_walked_SEED_3_COUNTRY_3** (rc=1, 369 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

WARNING: roadside: no verge for the fingerpost at junction_14
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _signposts (res://world/roadside/region_roadside.gd:644)
         [1] setup (res://world/roadside/region_roadside.gd:68)
         [2] prepare (res://world/region/region_pager.gd:361)
         [3] build_valley (res://scenes/valley/valley_world.gd:357)
         [4] _ready (res://scenes/valley/living_valley.gd:636)
         [5] _run (res://world/region/tests/test_mouths_walked.gd:121)
region settlement hamlet_1 "Ulormund" at (-380, 500): grain, green round green, 62 buildings, clanfolk, temperate_meadow
region settlement hamlet_2 "Zanodor" at (480, 520): cloth, street round fold, 73 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Eliford" at (80, -580): timber, street round timber_yard, 8 buildings, clanfolk, pine_upland
--- seed 3, the country of number 3, 12 mouths
ValleyWorld arrival: Actor1001 held at (-838.50, 43.91, 220.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-838.50, 43.91, 220.00) after 2.0 s
     barrow entrance_site_1: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-900.00, 77.15, -401.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-900.00, 77.15, -401.50) after 1.0 s
     abandoned_mine entrance_site_2: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (855.00, 45.36, 341.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (855.00, 45.36, 341.50) after 2.3 s
     cave_mouth entrance_site_3: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (341.36, 42.71, -539.36) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (341.36, 42.71, -539.36) after 0.5 s
     sinkhole entrance_site_4: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (881.19, 31.65, 636.39) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (881.19, 31.65, 636.39) after 2.0 s
     ice_cave entrance_site_5: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (-540.00, 19.42, 741.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-540.00, 19.42, 741.50) after 0.7 s
     ruined_tower entrance_site_6: walked; longest held up 0.18 s
ValleyWorld arrival: Actor1001 held at (298.50, 38.65, -880.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (298.50, 38.65, -880.00) after 0.9 s
     crypt entrance_site_7: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (658.50, 52.40, -140.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (658.50, 52.40, -140.00) after 0.9 s
     monster_lair entrance_site_8: in: 2.24 m short of point 3 of 3, at (653.23, 51.48, -140.17); longest held up 3.02 s at (653.23, 51.49, -140.17)
ValleyWorld arrival: Actor1001 held at (-138.60, 2.90, 819.47) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-138.60, 2.90, 819.47) after 3.5 s
     sinkhole entrance_site_9: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-758.60, 33.40, 540.53) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-758.60, 33.40, 540.53) after 1.3 s
     sinkhole entrance_site_10: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-381.69, 31.40, -377.61) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-381.69, 31.40, -377.61) after 1.7 s
     cave_mouth entrance_site_11: walked; longest held up 0.12 s
ValleyWorld arrival: Actor1001 held at (856.74, 75.15, -355.02) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (856.74, 75.15, -355.02) after 0.2 s
     abandoned_mine entrance_site_12: in: 1.54 m short of point 2 of 5, at (852.92, 76.05, -356.44); longest held up 3.02 s at (852.92, 76.05, -356.44)
FAIL W1 10 of 12 mouths walked in and out by the forward key: monster_lair entrance_site_8: in: 2.24 m short of point 3 of 3, at (653.23, 51.48, -140.17) | abandoned_mine entrance_site_12: in: 1.54 m short of point 2 of 5, at (852.92, 76.05, -356.44)
FAIL W1 never held up more than 3.02 s
FAIL W2 at the foot of 10 of 12 the key picks the mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 12:00 UTC: test_mouth_pads, test_mouths_walked (all three runs).** What is not named here is not mine.

**test_mouth_pads (SEEDS=1,2,3): one red, MP1.** All its lines:
```
  seed 1 number 2 entrance_site_1: 4.00 m of hard edge, steepest metre of the walk 0.62 m
  seed 1 number 2 entrance_site_2: 5.00 m of hard edge, steepest metre of the walk 0.75 m
  seed 1 number 2 entrance_site_3: 6.00 m of hard edge, steepest metre of the walk 0.75 m
  seed 1 number 2 entrance_site_4: 7.00 m of hard edge, steepest metre of the walk 0.59 m
  seed 1 number 2 entrance_site_5: 2.75 m of hard edge, steepest metre of the walk 0.17 m
  seed 1 number 2 entrance_site_6: 9.00 m of hard edge, steepest metre of the walk 1.00 m
  seed 1 number 2 entrance_site_7: 6.00 m of hard edge, steepest metre of the walk 0.54 m
  seed 1 number 2 entrance_site_8: 3.50 m of hard edge, steepest metre of the walk 0.25 m
  seed 1 number 2 entrance_site_9: 8.50 m of hard edge, steepest metre of the walk 0.50 m
  seed 1 number 2 entrance_site_10: 6.00 m of hard edge, steepest metre of the walk 0.50 m
  seed 1 number 2 entrance_site_11: 8.50 m of hard edge, steepest metre of the walk 0.50 m
  seed 1 number 2 entrance_site_12: 3.50 m of hard edge, steepest metre of the walk 0.50 m
  seed 1 number 3 entrance_site_1: 1.50 m of hard edge, steepest metre of the walk 0.22 m
  seed 1 number 3 entrance_site_2: 3.00 m of hard edge, steepest metre of the walk 0.27 m
  seed 1 number 3 entrance_site_3: 3.50 m of hard edge, steepest metre of the walk 0.22 m
  seed 1 number 3 entrance_site_4: 3.75 m of hard edge, steepest metre of the walk 0.19 m
  seed 1 number 3 entrance_site_5: 2.25 m of hard edge, steepest metre of the walk 0.07 m
  seed 1 number 3 entrance_site_6: 7.50 m of hard edge, steepest metre of the walk 0.46 m
  seed 1 number 3 entrance_site_7: 5.00 m of hard edge, steepest metre of the walk 0.19 m
  seed 1 number 3 entrance_site_8: 2.50 m of hard edge, steepest metre of the walk 0.09 m
  seed 1 number 3 entrance_site_9: 4.50 m of hard edge, steepest metre of the walk 0.25 m
  seed 1 number 3 entrance_site_10: 2.50 m of hard edge, steepest metre of the walk 0.17 m
  seed 1 number 3 entrance_site_11: 6.75 m of hard edge, steepest metre of the walk 0.22 m
  seed 1 number 3 entrance_site_12: 4.25 m of hard edge, steepest metre of the walk 0.18 m
  seed 2 number 2 entrance_site_1: 3.00 m of hard edge, steepest metre of the walk 0.75 m
  seed 2 number 2 entrance_site_2: 6.50 m of hard edge, steepest metre of the walk 0.75 m
  seed 2 number 2 entrance_site_3: 8.00 m of hard edge, steepest metre of the walk 0.25 m
  seed 2 number 2 entrance_site_4: 5.50 m of hard edge, steepest metre of the walk 0.50 m
  seed 2 number 2 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m
  seed 2 number 2 entrance_site_6: 4.00 m of hard edge, steepest metre of the walk 0.69 m
  seed 2 number 2 entrance_site_7: 3.75 m of hard edge, steepest metre of the walk 0.65 m
  seed 2 number 2 entrance_site_8: 2.00 m of hard edge, steepest metre of the walk 0.04 m
  seed 2 number 2 entrance_site_9: 14.00 m of hard edge, steepest metre of the walk 0.58 m
  seed 2 number 2 entrance_site_10: 3.75 m of hard edge, steepest metre of the walk 0.00 m
  seed 2 number 2 entrance_site_11: 1.50 m of hard edge, steepest metre of the walk 0.08 m
  seed 2 number 2 entrance_site_12: 0.50 m of hard edge, steepest metre of the walk 0.05 m
  seed 2 number 3 entrance_site_1: 3.50 m of hard edge, steepest metre of the walk 0.26 m
  seed 2 number 3 entrance_site_2: 4.75 m of hard edge, steepest metre of the walk 0.23 m
  seed 2 number 3 entrance_site_3: 3.75 m of hard edge, steepest metre of the walk 0.19 m
  seed 2 number 3 entrance_site_4: 3.00 m of hard edge, steepest metre of the walk 0.19 m
  seed 2 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m
  seed 2 number 3 entrance_site_6: 3.50 m of hard edge, steepest metre of the walk 0.26 m
  seed 2 number 3 entrance_site_7: 2.25 m of hard edge, steepest metre of the walk 0.24 m
  seed 2 number 3 entrance_site_8: 1.25 m of hard edge, steepest metre of the walk 0.02 m
  seed 2 number 3 entrance_site_9: 4.25 m of hard edge, steepest metre of the walk 0.17 m
  seed 2 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.00 m
  seed 2 number 3 entrance_site_11: 0.75 m of hard edge, steepest metre of the walk 0.03 m
  seed 2 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.02 m
  seed 3 number 2 entrance_site_1: 3.75 m of hard edge, steepest metre of the walk 0.25 m
  seed 3 number 2 entrance_site_2: 13.00 m of hard edge, steepest metre of the walk 0.75 m
  seed 3 number 2 entrance_site_3: 9.25 m of hard edge, steepest metre of the walk 0.50 m
  seed 3 number 2 entrance_site_4: 8.50 m of hard edge, steepest metre of the walk 0.50 m
  seed 3 number 2 entrance_site_5: 2.25 m of hard edge, steepest metre of the walk 0.00 m
  seed 3 number 2 entrance_site_6: 3.50 m of hard edge, steepest metre of the walk 0.50 m
  seed 3 number 2 entrance_site_7: 3.00 m of hard edge, steepest metre of the walk 0.60 m
  seed 3 number 2 entrance_site_8: 4.00 m of hard edge, steepest metre of the walk 0.65 m
  seed 3 number 2 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.02 m
  seed 3 number 2 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.03 m
  seed 3 number 2 entrance_site_11: 9.50 m of hard edge, steepest metre of the walk 0.25 m
  seed 3 number 2 entrance_site_12: 10.25 m of hard edge, steepest metre of the walk 0.50 m
  seed 3 number 3 entrance_site_1: 2.25 m of hard edge, steepest metre of the walk 0.09 m
  seed 3 number 3 entrance_site_2: 9.00 m of hard edge, steepest metre of the walk 0.43 m
  seed 3 number 3 entrance_site_3: 2.75 m of hard edge, steepest metre of the walk 0.14 m
  seed 3 number 3 entrance_site_4: 1.75 m of hard edge, steepest metre of the walk 0.16 m
  seed 3 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m
  seed 3 number 3 entrance_site_6: 3.25 m of hard edge, steepest metre of the walk 0.18 m
  seed 3 number 3 entrance_site_7: 3.50 m of hard edge, steepest metre of the walk 0.19 m
  seed 3 number 3 entrance_site_8: 1.75 m of hard edge, steepest metre of the walk 0.21 m
  seed 3 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.01 m
  seed 3 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.02 m
  seed 3 number 3 entrance_site_11: 4.50 m of hard edge, steepest metre of the walk 0.15 m
  seed 3 number 3 entrance_site_12: 5.00 m of hard edge, steepest metre of the walk 0.20 m
  FAIL MP1 the pads of 36 mouths run out into the land: 9.00 m of hard edge at the worst
  ok   MP1 the plant: number 2's pads have 189.2 m of it in all (number 3: 107.8 m)
  ok   MP2 number 2's pads are the ones it always had
  ok   MP3 no metre of a walk rises more than 0.46 m
  MOUTH PADS: FAILED (3 passed, 1 failed)
```

**test_mouths_walked SEED=1 REALM_COUNTRY=2: green.** All its lines:
```
  sacrificial_altar entrance_site_1: walked; longest held up 0.12 s
  haunted_manor entrance_site_2: walked; longest held up 0.08 s
  crypt entrance_site_3: walked; longest held up 0.08 s
  sinkhole entrance_site_4: walked; longest held up 0.08 s
  sacrificial_altar entrance_site_5: walked; longest held up 0.13 s
  abandoned_mine entrance_site_6: walked; longest held up 0.07 s
  ice_cave entrance_site_7: walked; longest held up 0.18 s
  monster_lair entrance_site_8: walked; longest held up 0.07 s
  barrow entrance_site_9: walked; longest held up 0.07 s
  sunken_temple entrance_site_10: walked; longest held up 0.08 s
  cave_mouth entrance_site_11: walked; longest held up 0.08 s
  ruined_tower entrance_site_12: walked; longest held up 0.18 s
  ok   W1 12 of 12 mouths walked in and out by the forward key
  ok   W1 never held up more than 0.18 s
  ok   W2 at the foot of 12 of 12 the key picks the mouth
  ok   W3 the plant: a wall across the way is told
  MOUTHS WALKED: PASS (4 checks, 0 failed)
```

**test_mouths_walked SEED=2 REALM_COUNTRY=3: 11 of 12; the red is cave_mouth entrance_site_12** (and cave_mouth entrance_site_3 is held up 2.40 s). All its lines:
```
  haunted_manor entrance_site_1: walked; longest held up 0.08 s
  barrow entrance_site_2: walked; longest held up 0.07 s
  cave_mouth entrance_site_3: walked; longest held up 2.40 s at (-823.52, 35.41, 300.0)
  ruined_tower entrance_site_4: walked; longest held up 0.17 s
  abandoned_mine entrance_site_5: walked; longest held up 0.07 s
  sacrificial_altar entrance_site_6: walked; longest held up 0.37 s at (-524.05, 27.38, -439.96)
  sunken_temple entrance_site_7: walked; longest held up 0.08 s
  sinkhole entrance_site_8: walked; longest held up 0.07 s
  abandoned_mine entrance_site_9: walked; longest held up 0.07 s
  crypt entrance_site_10: walked; longest held up 0.08 s
  barrow entrance_site_11: walked; longest held up 0.07 s
  cave_mouth entrance_site_12: in: 2.24 m short of point 3 of 3, at (-312.92, 13.49, -0.17); longest held up 3.02 s at (-312.92, 13.49, -0.17)
  FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_12: in: 2.24 m short of point 3 of 3, at (-312.92, 13.49, -0.17)
  FAIL W1 never held up more than 3.02 s
  FAIL W2 at the foot of 11 of 12 the key picks the mouth
  ok   W3 the plant: a wall across the way is told
  MOUTHS WALKED: FAILED (4 checks, 3 failed)
```

**test_mouths_walked SEED=3 REALM_COUNTRY=3: 10 of 12; red at monster_lair entrance_site_8 and abandoned_mine entrance_site_12.** All its lines:
```
  barrow entrance_site_1: walked; longest held up 0.07 s
  abandoned_mine entrance_site_2: walked; longest held up 0.07 s
  cave_mouth entrance_site_3: walked; longest held up 0.07 s
  sinkhole entrance_site_4: walked; longest held up 0.07 s
  ice_cave entrance_site_5: walked; longest held up 0.08 s
  ruined_tower entrance_site_6: walked; longest held up 0.18 s
  crypt entrance_site_7: walked; longest held up 0.08 s
  sinkhole entrance_site_9: walked; longest held up 0.07 s
  sinkhole entrance_site_10: walked; longest held up 0.07 s
  cave_mouth entrance_site_11: walked; longest held up 0.12 s
  FAIL W1 10 of 12 mouths walked in and out by the forward key: monster_lair entrance_site_8: in: 2.24 m short of point 3 of 3, at (653.23, 51.48, -140.17) | abandoned_mine entrance_site_12: in: 1.54 m short of point 2 of 5, at (852.92, 76.05, -356.44)
  FAIL W1 never held up more than 3.02 s
  FAIL W2 at the foot of 10 of 12 the key picks the mouth
  ok   W3 the plant: a wall across the way is told
  MOUTHS WALKED: FAILED (4 checks, 3 failed)
```

