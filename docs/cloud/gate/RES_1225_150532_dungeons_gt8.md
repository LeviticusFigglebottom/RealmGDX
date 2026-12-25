# Result 1225_150532_dungeons_gt8 (final, 17:51 UTC, by GT8)
- branch: claude/prod-mouths-ten@591202b6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths_walk | PASS | 0 | 106 | 0 | 0 |
| test_mouth_pads | PASS | 0 | 175 | 0 | 0 |
| test_mouths_walked_SEED_1_COUNTRY_3 | PASS | 0 | 685 | 0 | 1 |

**test_db_mouths_walk** (rc=0, 106 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MW bone_chapel hold 1: down to its door and out again, the later look
  [PASS] MW4 bone_chapel hold 1: never held up
  [PASS] MW bone_chapel delve 3: down to its door and out again, the later look
  [PASS] MW4 bone_chapel delve 3: never held up
  [PASS] MW bone_chapel den 1: down to its door and out again, the later look
  [PASS] MW4 bone_chapel den 1: never held up
  [PASS] MW bone_chapel deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 bone_chapel deep_delve 6: never held up
  [PASS] MW buried_street delve 3: down to its door and out again, the later look
  [PASS] MW4 buried_street delve 3: never held up
  [PASS] MW buried_street den 1: down to its door and out again, the later look
  [PASS] MW4 buried_street den 1: never held up
  [PASS] MW buried_street deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 buried_street deep_delve 6: never held up
  [PASS] MW buried_street hold 1: down to its door and out again, the later look
  [PASS] MW4 buried_street hold 1: never held up
  [PASS] MW cave_mouth den 1: down to its door and out again, the later look
  [PASS] MW4 cave_mouth den 1: never held up
  [PASS] MW cave_mouth deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 cave_mouth deep_delve 6: never held up
  [PASS] MW cave_mouth hold 1: down to its door and out again, the later look
  [PASS] MW4 cave_mouth hold 1: never held up
  [PASS] MW cave_mouth delve 3: down to its door and out again, the later look
  [PASS] MW4 cave_mouth delve 3: never held up
  [PASS] MW library_door hold 1: down to its door and out again, the later look
  [PASS] MW4 library_door hold 1: never held up
  [PASS] MW library_door delve 3: down to its door and out again, the later look
  [PASS] MW4 library_door delve 3: never held up
  [PASS] MW library_door den 1: down to its door and out again, the later look
  [PASS] MW4 library_door den 1: never held up
  [PASS] MW library_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 library_door deep_delve 6: never held up
  [PASS] MW mausoleum_door den 1: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door den 1: never held up
  [PASS] MW mausoleum_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door deep_delve 6: never held up
  [PASS] MW mausoleum_door hold 1: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door hold 1: never held up
  [PASS] MW mausoleum_door delve 3: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door delve 3: never held up
  [PASS] MW nest_hole hold 1: down to its door and out again, the later look
  [PASS] MW4 nest_hole hold 1: never held up
  [PASS] MW nest_hole delve 3: down to its door and out again, the later look
  [PASS] MW4 nest_hole delve 3: never held up
  [PASS] MW nest_hole den 1: down to its door and out again, the later look
  [PASS] MW4 nest_hole den 1: never held up
  [PASS] MW nest_hole deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 nest_hole deep_delve 6: never held up
  [PASS] MW roost_ledge delve 3: down to its door and out again, the later look
  [PASS] MW4 roost_ledge delve 3: never held up
  [PASS] MW roost_ledge den 1: down to its door and out again, the later look
  [PASS] MW4 roost_ledge den 1: never held up
  [PASS] MW roost_ledge deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 roost_ledge deep_delve 6: never held up
  [PASS] MW roost_ledge hold 1: down to its door and out again, the later look
  [PASS] MW4 roost_ledge hold 1: never held up
  [PASS] MW shrine_porch deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 shrine_porch deep_delve 6: never held up
  [PASS] MW shrine_porch hold 1: down to its door and out again, the later look
  [PASS] MW4 shrine_porch hold 1: never held up
  [PASS] MW shrine_porch delve 3: down to its door and out again, the later look
  [PASS] MW4 shrine_porch delve 3: never held up
  [PASS] MW shrine_porch den 1: down to its door and out again, the later look
  [PASS] MW4 shrine_porch den 1: never held up
  [PASS] MW ziggurat_door delve 3: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door delve 3: never held up
  [PASS] MW ziggurat_door den 1: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door den 1: never held up
  [PASS] MW ziggurat_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door deep_delve 6: never held up
  [PASS] MW ziggurat_door hold 1: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door hold 1: never held up
  [PASS] MW5 every step of a way in is one he walks up (12 were higher before their sills)
  [PASS] MW6 every material of every mouth is there
  [PASS] MW3 planted: a material no palette has is told
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of bone_chapel is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 78/78 PASS, 0 FAIL
```

**test_mouth_pads** (rc=0, 175 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

       seed 1 number 2 entrance_site_1: 4.00 m of hard edge, steepest metre of the walk 0.62 m { "0>1": 3.0, "0>2 land": 1.0 }
       seed 1 number 2 entrance_site_2: 5.00 m of hard edge, steepest metre of the walk 0.75 m { "1>0": 3.0, "0>2 land": 2.0 }
       seed 1 number 2 entrance_site_3: 6.00 m of hard edge, steepest metre of the walk 0.75 m { "1>0": 3.5, "0>2 land": 2.5 }
       seed 1 number 2 entrance_site_4: 7.00 m of hard edge, steepest metre of the walk 0.59 m { "1>0": 2.5, "0>1": 0.75, "2>0": 1.0, "0>2": 0.25, "0>2 land": 2.5 }
       seed 1 number 2 entrance_site_5: 2.75 m of hard edge, steepest metre of the walk 0.17 m { "1>0": 2.25, "0>2 land": 0.5 }
       seed 1 number 2 entrance_site_6: 9.00 m of hard edge, steepest metre of the walk 1.00 m { "1>2 land": 0.5, "0>1": 3.25, "0>0": 4.0, "1>0": 0.25, "0>2 land": 1.0 }
       seed 1 number 2 entrance_site_7: 6.00 m of hard edge, steepest metre of the walk 0.54 m { "0>1": 3.0, "0>2 land": 3.0 }
       seed 1 number 2 entrance_site_8: 3.50 m of hard edge, steepest metre of the walk 0.25 m { "0>1": 3.25, "1>0": 0.25 }
       seed 1 number 2 entrance_site_9: 8.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25, "0>0": 3.0, "0>2 land": 2.0 }
       seed 1 number 2 entrance_site_10: 6.00 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.0, "0>1": 0.5, "0>2 land": 2.5 }
       seed 1 number 2 entrance_site_11: 8.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25, "0>0": 3.0, "0>2 land": 2.0 }
       seed 1 number 2 entrance_site_12: 3.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25 }
       seed 1 number 3 entrance_site_1: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
       seed 1 number 3 entrance_site_2: 0.00 m of hard edge, steepest metre of the walk 0.14 m {  }
       seed 1 number 3 entrance_site_3: 0.00 m of hard edge, steepest metre of the walk 0.12 m {  }
       seed 1 number 3 entrance_site_4: 0.00 m of hard edge, steepest metre of the walk 0.18 m {  }
       seed 1 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.08 m {  }
       seed 1 number 3 entrance_site_6: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
       seed 1 number 3 entrance_site_7: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
       seed 1 number 3 entrance_site_8: 0.00 m of hard edge, steepest metre of the walk 0.17 m {  }
       seed 1 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.17 m {  }
       seed 1 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.22 m {  }
       seed 1 number 3 entrance_site_11: 0.00 m of hard edge, steepest metre of the walk 0.18 m {  }
       seed 1 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
       seed 2 number 2 entrance_site_1: 3.00 m of hard edge, steepest metre of the walk 0.75 m { "0>1": 3.0 }
       seed 2 number 2 entrance_site_2: 6.50 m of hard edge, steepest metre of the walk 0.75 m { "0>0": 0.75, "0>1": 2.5, "1>0 land": 0.25, "1>0": 1.25, "0>2 land": 1.75 }
       seed 2 number 2 entrance_site_3: 8.00 m of hard edge, steepest metre of the walk 0.25 m { "1>0": 3.5, "0>0": 3.0, "0>2 land": 1.5 }
       seed 2 number 2 entrance_site_4: 5.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25, "0>2 land": 2.0 }
       seed 2 number 2 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m {  }
       seed 2 number 2 entrance_site_6: 4.00 m of hard edge, steepest metre of the walk 0.69 m { "1>0": 3.0, "0>2 land": 1.0 }
       seed 2 number 2 entrance_site_7: 3.75 m of hard edge, steepest metre of the walk 0.65 m { "0>1": 3.0, "0>2 land": 0.75 }
       seed 2 number 2 entrance_site_8: 2.00 m of hard edge, steepest metre of the walk 0.04 m { "0>1": 2.0 }
       seed 2 number 2 entrance_site_9: 14.00 m of hard edge, steepest metre of the walk 0.58 m { "1>0 land": 0.5, "1>0": 4.0, "0>0": 3.5, "0>2 land": 3.75, "2>0": 1.0, "0>2": 0.75, "2>2 land": 0.5 }
       seed 2 number 2 entrance_site_10: 3.75 m of hard edge, steepest metre of the walk 0.00 m { "0>2 land": 3.75 }
       seed 2 number 2 entrance_site_11: 1.50 m of hard edge, steepest metre of the walk 0.08 m { "0>1": 1.5 }
       seed 2 number 2 entrance_site_12: 0.50 m of hard edge, steepest metre of the walk 0.05 m { "0>1": 0.25, "0>2": 0.25 }
       seed 2 number 3 entrance_site_1: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
       seed 2 number 3 entrance_site_2: 0.00 m of hard edge, steepest metre of the walk 0.16 m {  }
       seed 2 number 3 entrance_site_3: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
       seed 2 number 3 entrance_site_4: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
       seed 2 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.09 m {  }
       seed 2 number 3 entrance_site_6: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
       seed 2 number 3 entrance_site_7: 0.00 m of hard edge, steepest metre of the walk 0.14 m {  }
       seed 2 number 3 entrance_site_8: 0.00 m of hard edge, steepest metre of the walk 0.01 m {  }
       seed 2 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
       seed 2 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.09 m {  }
       seed 2 number 3 entrance_site_11: 0.00 m of hard edge, steepest metre of the walk 0.16 m {  }
       seed 2 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.08 m {  }
       seed 3 number 2 entrance_site_1: 3.75 m of hard edge, steepest metre of the walk 0.25 m { "1>0": 2.75, "1>0 land": 0.25, "0>1": 0.5, "0>2 land": 0.25 }
       seed 3 number 2 entrance_site_2: 13.00 m of hard edge, steepest metre of the walk 0.75 m { "0>0": 6.5, "0>1": 3.25, "1>0": 0.25, "0>2 land": 3.0 }
       seed 3 number 2 entrance_site_3: 9.25 m of hard edge, steepest metre of the walk 0.50 m { "0>1": 2.25, "0>2 land": 2.25, "0>1 land": 0.25, "0>0": 0.5, "1>0": 1.5, "1>0 land": 0.25, "1>2 land": 0.25, "2>0": 1.5, "0>2": 0.25, "2>0 piece": 0.25 }
       seed 3 number 2 entrance_site_4: 8.50 m of hard edge, steepest metre of the walk 0.50 m { "0>1": 2.5, "0>2 land": 2.5, "1>0": 0.75, "0>2": 2.0, "2>0": 0.5, "2>0 piece": 0.25 }
       seed 3 number 2 entrance_site_5: 2.25 m of hard edge, steepest metre of the walk 0.00 m { "0>2": 0.5, "2>0": 0.5, "0>2 land": 1.25 }
       seed 3 number 2 entrance_site_6: 3.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25 }
       seed 3 number 2 entrance_site_7: 3.00 m of hard edge, steepest metre of the walk 0.60 m { "0>1": 3.0 }
       seed 3 number 2 entrance_site_8: 4.00 m of hard edge, steepest metre of the walk 0.65 m { "1>0": 3.0, "0>2 land": 1.0 }
       seed 3 number 2 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.02 m {  }
       seed 3 number 2 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.03 m {  }
       seed 3 number 2 entrance_site_11: 9.50 m of hard edge, steepest metre of the walk 0.25 m { "0>1": 3.25, "1>0": 0.25, "0>0": 3.0, "0>2 land": 3.0 }
       seed 3 number 2 entrance_site_12: 10.25 m of hard edge, steepest metre of the walk 0.50 m { "0>0": 3.5, "0>1": 3.5, "1>0": 0.25, "0>2 land": 2.5, "1>0 land": 0.25, "0>0 land": 0.25 }
       seed 3 number 3 entrance_site_1: 0.00 m of hard edge, steepest metre of the walk 0.17 m {  }
       seed 3 number 3 entrance_site_2: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
       seed 3 number 3 entrance_site_3: 0.00 m of hard edge, steepest metre of the walk 0.14 m {  }
       seed 3 number 3 entrance_site_4: 0.00 m of hard edge, steepest metre of the walk 0.18 m {  }
       seed 3 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
       seed 3 number 3 entrance_site_6: 0.00 m of hard edge, steepest metre of the walk 0.04 m {  }
       seed 3 number 3 entrance_site_7: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
       seed 3 number 3 entrance_site_8: 0.00 m of hard edge, steepest metre of the walk 0.03 m {  }
       seed 3 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.02 m {  }
       seed 3 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
       seed 3 number 3 entrance_site_11: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
       seed 3 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.21 m {  }
ok   MP1 the pads of 36 mouths run out into the land: 0.00 m of hard edge at the worst
ok   MP1 the plant: number 2's pads have 189.2 m of it in all (number 3: 0.0 m)
ok   MP2 number 2's pads are the ones it always had
ok   MP3 no metre of a walk rises more than 0.22 m
MOUTH PADS: PASS (4 passed, 0 failed)
```

**test_mouths_walked_SEED_1_COUNTRY_3** (rc=0, 685 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Fenunmere" at (-320, -520): grain, green round green, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (620, -280): timber, street round timber_yard, 25 buildings, clanfolk, deepwood
region settlement hamlet_3 "Belofell" at (100, -720): fish, strand round well_square, 29 buildings, clanfolk, fen
--- seed 1, the country of number 3, 12 mouths
ValleyWorld arrival: Actor1001 held at (-879.80, 53.77, 55.49) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-879.80, 53.77, 55.49) after 1.3 s
ValleyWorld arrival: Actor1001 held at (-885.38, 53.80, 54.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-885.38, 53.80, 54.50) after 0.7 s
     sacrificial_altar entrance_site_1: walked; longest held up 0.20 s
ValleyWorld arrival: Actor1001 held at (900.87, 64.11, -138.77) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (900.87, 64.11, -138.77) after 3.5 s
ValleyWorld arrival: Actor1001 held at (903.00, 64.30, -133.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (903.00, 64.30, -133.00) after 0.6 s
     haunted_manor entrance_site_2: walked; longest held up 0.23 s at (903.0, 61.2, -126.21)
ValleyWorld arrival: Actor1001 held at (-901.09, 45.90, 541.03) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-901.09, 45.90, 541.03) after 0.8 s
ValleyWorld arrival: Actor1001 held at (-906.38, 46.30, 544.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-906.38, 46.30, 544.00) after 0.8 s
     crypt entrance_site_3: walked; longest held up 0.15 s
ValleyWorld arrival: Actor1001 held at (-820.00, 59.40, -241.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-820.00, 59.40, -241.50) after 0.2 s
ValleyWorld arrival: Actor1001 held at (-820.00, 59.30, -244.51) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-820.00, 59.30, -244.51) after 2.0 s
ValleyWorld arrival: Actor1001 held at (-820.00, 59.55, -246.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-820.00, 59.55, -246.50) after 1.3 s
     sinkhole entrance_site_4: walked; longest held up 0.07 s; 2.0 s until the land was there
ValleyWorld arrival: Actor1001 held at (-580.53, 51.15, -638.60) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-580.53, 51.15, -638.60) after 0.3 s
ValleyWorld arrival: Actor1001 held at (-581.53, 50.30, -635.99) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-581.53, 50.30, -635.99) after 0.3 s
ValleyWorld arrival: Actor1001 held at (-582.00, 50.30, -631.44) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-582.00, 50.30, -631.44) after 1.3 s
     sacrificial_altar entrance_site_5: walked; longest held up 0.20 s; 0.3 s until the land was there
ValleyWorld arrival: Actor1001 held at (841.09, 53.15, 201.03) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (841.09, 53.15, 201.03) after 3.5 s
ValleyWorld arrival: Actor1001 held at (849.88, 53.55, 204.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (849.88, 53.55, 204.00) after 3.7 s
     abandoned_mine entrance_site_6: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (841.50, 57.40, -540.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (841.50, 57.40, -540.00) after 0.4 s
ValleyWorld arrival: Actor1001 held at (844.01, 57.31, -540.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (844.01, 57.31, -540.00) after 2.6 s
ValleyWorld arrival: Actor1001 held at (848.19, 57.80, -540.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (848.19, 57.80, -540.00) after 1.1 s
     ice_cave entrance_site_7: walked; longest held up 0.10 s; 2.6 s until the land was there
ValleyWorld arrival: Actor1001 held at (319.42, 31.65, 481.38) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (319.42, 31.65, 481.38) after 0.3 s
ValleyWorld arrival: Actor1001 held at (318.52, 31.56, 483.51) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (318.52, 31.56, 483.51) after 0.7 s
ValleyWorld arrival: Actor1001 held at (318.00, 32.05, 486.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (318.00, 32.05, 486.50) after 1.1 s
     monster_lair entrance_site_8: walked; longest held up 0.07 s; 0.7 s until the land was there
ValleyWorld arrival: Actor1001 held at (-378.50, 61.90, -840.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-378.50, 61.90, -840.00) after 0.1 s
ValleyWorld arrival: Actor1001 held at (-375.98, 61.30, -840.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-375.98, 61.30, -840.00) after 0.2 s
ValleyWorld arrival: Actor1001 held at (-373.50, 61.30, -840.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-373.50, 61.30, -840.00) after 1.0 s
     barrow entrance_site_9: walked; longest held up 0.07 s; 0.2 s until the land was there
ValleyWorld arrival: Actor1001 held at (458.91, 21.40, 201.03) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (458.91, 21.40, 201.03) after 1.3 s
ValleyWorld arrival: Actor1001 held at (456.00, 21.80, 203.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (456.00, 21.80, 203.50) after 4.4 s
     sunken_temple entrance_site_10: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (521.50, 46.15, -606.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (521.50, 46.15, -606.00) after 0.4 s
ValleyWorld arrival: Actor1001 held at (524.51, 46.05, -606.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (524.51, 46.05, -606.00) after 0.2 s
ValleyWorld arrival: Actor1001 held at (528.38, 46.55, -606.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (528.38, 46.55, -606.00) after 1.2 s
     cave_mouth entrance_site_11: walked; longest held up 0.15 s; 0.2 s until the land was there
ValleyWorld arrival: Actor1001 held at (459.13, 42.40, -881.23) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (459.13, 42.40, -881.23) after 0.3 s
ValleyWorld arrival: Actor1001 held at (457.00, 42.80, -886.88) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (457.00, 42.80, -886.88) after 1.0 s
     ruined_tower entrance_site_12: walked; longest held up 0.25 s at (457.0, 41.31, -893.02)
ok   W1 12 of 12 mouths walked in and out by the forward key
ok   W1 never held up more than 0.25 s
ok   W2 W4 at the foot of 12 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: PASS (4 checks, 0 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 15:06 UTC: test_db_mouths_walk, test_mouth_pads, test_mouths_walked (all three runs).** What is not named here is not mine.

**test_db_mouths_walk (look=2 n=4) 78 of 78, test_mouth_pads green: no hard edge at any of the 36 mouths (9.00 m at the worst on 982ded9e).** All lines of the first:
```
  [PASS] MW bone_chapel hold 1: down to its door and out again, the later look
  [PASS] MW4 bone_chapel hold 1: never held up
  [PASS] MW bone_chapel delve 3: down to its door and out again, the later look
  [PASS] MW4 bone_chapel delve 3: never held up
  [PASS] MW bone_chapel den 1: down to its door and out again, the later look
  [PASS] MW4 bone_chapel den 1: never held up
  [PASS] MW bone_chapel deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 bone_chapel deep_delve 6: never held up
  [PASS] MW buried_street delve 3: down to its door and out again, the later look
  [PASS] MW4 buried_street delve 3: never held up
  [PASS] MW buried_street den 1: down to its door and out again, the later look
  [PASS] MW4 buried_street den 1: never held up
  [PASS] MW buried_street deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 buried_street deep_delve 6: never held up
  [PASS] MW buried_street hold 1: down to its door and out again, the later look
  [PASS] MW4 buried_street hold 1: never held up
  [PASS] MW cave_mouth den 1: down to its door and out again, the later look
  [PASS] MW4 cave_mouth den 1: never held up
  [PASS] MW cave_mouth deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 cave_mouth deep_delve 6: never held up
  [PASS] MW cave_mouth hold 1: down to its door and out again, the later look
  [PASS] MW4 cave_mouth hold 1: never held up
  [PASS] MW cave_mouth delve 3: down to its door and out again, the later look
  [PASS] MW4 cave_mouth delve 3: never held up
  [PASS] MW library_door hold 1: down to its door and out again, the later look
  [PASS] MW4 library_door hold 1: never held up
  [PASS] MW library_door delve 3: down to its door and out again, the later look
  [PASS] MW4 library_door delve 3: never held up
  [PASS] MW library_door den 1: down to its door and out again, the later look
  [PASS] MW4 library_door den 1: never held up
  [PASS] MW library_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 library_door deep_delve 6: never held up
  [PASS] MW mausoleum_door den 1: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door den 1: never held up
  [PASS] MW mausoleum_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door deep_delve 6: never held up
  [PASS] MW mausoleum_door hold 1: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door hold 1: never held up
  [PASS] MW mausoleum_door delve 3: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door delve 3: never held up
  [PASS] MW nest_hole hold 1: down to its door and out again, the later look
  [PASS] MW4 nest_hole hold 1: never held up
  [PASS] MW nest_hole delve 3: down to its door and out again, the later look
  [PASS] MW4 nest_hole delve 3: never held up
  [PASS] MW nest_hole den 1: down to its door and out again, the later look
  [PASS] MW4 nest_hole den 1: never held up
  [PASS] MW nest_hole deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 nest_hole deep_delve 6: never held up
  [PASS] MW roost_ledge delve 3: down to its door and out again, the later look
  [PASS] MW4 roost_ledge delve 3: never held up
  [PASS] MW roost_ledge den 1: down to its door and out again, the later look
  [PASS] MW4 roost_ledge den 1: never held up
  [PASS] MW roost_ledge deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 roost_ledge deep_delve 6: never held up
  [PASS] MW roost_ledge hold 1: down to its door and out again, the later look
  [PASS] MW4 roost_ledge hold 1: never held up
  [PASS] MW shrine_porch deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 shrine_porch deep_delve 6: never held up
  [PASS] MW shrine_porch hold 1: down to its door and out again, the later look
  [PASS] MW4 shrine_porch hold 1: never held up
  [PASS] MW shrine_porch delve 3: down to its door and out again, the later look
  [PASS] MW4 shrine_porch delve 3: never held up
  [PASS] MW shrine_porch den 1: down to its door and out again, the later look
  [PASS] MW4 shrine_porch den 1: never held up
  [PASS] MW ziggurat_door delve 3: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door delve 3: never held up
  [PASS] MW ziggurat_door den 1: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door den 1: never held up
  [PASS] MW ziggurat_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door deep_delve 6: never held up
  [PASS] MW ziggurat_door hold 1: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door hold 1: never held up
  [PASS] MW5 every step of a way in is one he walks up (12 were higher before their sills)
  [PASS] MW6 every material of every mouth is there
  [PASS] MW3 planted: a material no palette has is told
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of bone_chapel is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 78/78 PASS, 0 FAIL
```
test_mouth_pads:
```
  seed 1 number 2 entrance_site_1: 4.00 m of hard edge, steepest metre of the walk 0.62 m { "0>1": 3.0, "0>2 land": 1.0 }
  seed 1 number 2 entrance_site_2: 5.00 m of hard edge, steepest metre of the walk 0.75 m { "1>0": 3.0, "0>2 land": 2.0 }
  seed 1 number 2 entrance_site_3: 6.00 m of hard edge, steepest metre of the walk 0.75 m { "1>0": 3.5, "0>2 land": 2.5 }
  seed 1 number 2 entrance_site_4: 7.00 m of hard edge, steepest metre of the walk 0.59 m { "1>0": 2.5, "0>1": 0.75, "2>0": 1.0, "0>2": 0.25, "0>2 land": 2.5 }
  seed 1 number 2 entrance_site_5: 2.75 m of hard edge, steepest metre of the walk 0.17 m { "1>0": 2.25, "0>2 land": 0.5 }
  seed 1 number 2 entrance_site_6: 9.00 m of hard edge, steepest metre of the walk 1.00 m { "1>2 land": 0.5, "0>1": 3.25, "0>0": 4.0, "1>0": 0.25, "0>2 land": 1.0 }
  seed 1 number 2 entrance_site_7: 6.00 m of hard edge, steepest metre of the walk 0.54 m { "0>1": 3.0, "0>2 land": 3.0 }
  seed 1 number 2 entrance_site_8: 3.50 m of hard edge, steepest metre of the walk 0.25 m { "0>1": 3.25, "1>0": 0.25 }
  seed 1 number 2 entrance_site_9: 8.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25, "0>0": 3.0, "0>2 land": 2.0 }
  seed 1 number 2 entrance_site_10: 6.00 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.0, "0>1": 0.5, "0>2 land": 2.5 }
  seed 1 number 2 entrance_site_11: 8.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25, "0>0": 3.0, "0>2 land": 2.0 }
  seed 1 number 2 entrance_site_12: 3.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25 }
  seed 1 number 3 entrance_site_1: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
  seed 1 number 3 entrance_site_2: 0.00 m of hard edge, steepest metre of the walk 0.14 m {  }
  seed 1 number 3 entrance_site_3: 0.00 m of hard edge, steepest metre of the walk 0.12 m {  }
  seed 1 number 3 entrance_site_4: 0.00 m of hard edge, steepest metre of the walk 0.18 m {  }
  seed 1 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.08 m {  }
  seed 1 number 3 entrance_site_6: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
  seed 1 number 3 entrance_site_7: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
  seed 1 number 3 entrance_site_8: 0.00 m of hard edge, steepest metre of the walk 0.17 m {  }
  seed 1 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.17 m {  }
  seed 1 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.22 m {  }
  seed 1 number 3 entrance_site_11: 0.00 m of hard edge, steepest metre of the walk 0.18 m {  }
  seed 1 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
  seed 2 number 2 entrance_site_1: 3.00 m of hard edge, steepest metre of the walk 0.75 m { "0>1": 3.0 }
  seed 2 number 2 entrance_site_2: 6.50 m of hard edge, steepest metre of the walk 0.75 m { "0>0": 0.75, "0>1": 2.5, "1>0 land": 0.25, "1>0": 1.25, "0>2 land": 1.75 }
  seed 2 number 2 entrance_site_3: 8.00 m of hard edge, steepest metre of the walk 0.25 m { "1>0": 3.5, "0>0": 3.0, "0>2 land": 1.5 }
  seed 2 number 2 entrance_site_4: 5.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25, "0>2 land": 2.0 }
  seed 2 number 2 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m {  }
  seed 2 number 2 entrance_site_6: 4.00 m of hard edge, steepest metre of the walk 0.69 m { "1>0": 3.0, "0>2 land": 1.0 }
  seed 2 number 2 entrance_site_7: 3.75 m of hard edge, steepest metre of the walk 0.65 m { "0>1": 3.0, "0>2 land": 0.75 }
  seed 2 number 2 entrance_site_8: 2.00 m of hard edge, steepest metre of the walk 0.04 m { "0>1": 2.0 }
  seed 2 number 2 entrance_site_9: 14.00 m of hard edge, steepest metre of the walk 0.58 m { "1>0 land": 0.5, "1>0": 4.0, "0>0": 3.5, "0>2 land": 3.75, "2>0": 1.0, "0>2": 0.75, "2>2 land": 0.5 }
  seed 2 number 2 entrance_site_10: 3.75 m of hard edge, steepest metre of the walk 0.00 m { "0>2 land": 3.75 }
  seed 2 number 2 entrance_site_11: 1.50 m of hard edge, steepest metre of the walk 0.08 m { "0>1": 1.5 }
  seed 2 number 2 entrance_site_12: 0.50 m of hard edge, steepest metre of the walk 0.05 m { "0>1": 0.25, "0>2": 0.25 }
  seed 2 number 3 entrance_site_1: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
  seed 2 number 3 entrance_site_2: 0.00 m of hard edge, steepest metre of the walk 0.16 m {  }
  seed 2 number 3 entrance_site_3: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
  seed 2 number 3 entrance_site_4: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
  seed 2 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.09 m {  }
  seed 2 number 3 entrance_site_6: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
  seed 2 number 3 entrance_site_7: 0.00 m of hard edge, steepest metre of the walk 0.14 m {  }
  seed 2 number 3 entrance_site_8: 0.00 m of hard edge, steepest metre of the walk 0.01 m {  }
  seed 2 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
  seed 2 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.09 m {  }
  seed 2 number 3 entrance_site_11: 0.00 m of hard edge, steepest metre of the walk 0.16 m {  }
  seed 2 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.08 m {  }
  seed 3 number 2 entrance_site_1: 3.75 m of hard edge, steepest metre of the walk 0.25 m { "1>0": 2.75, "1>0 land": 0.25, "0>1": 0.5, "0>2 land": 0.25 }
  seed 3 number 2 entrance_site_2: 13.00 m of hard edge, steepest metre of the walk 0.75 m { "0>0": 6.5, "0>1": 3.25, "1>0": 0.25, "0>2 land": 3.0 }
  seed 3 number 2 entrance_site_3: 9.25 m of hard edge, steepest metre of the walk 0.50 m { "0>1": 2.25, "0>2 land": 2.25, "0>1 land": 0.25, "0>0": 0.5, "1>0": 1.5, "1>0 land": 0.25, "1>2 land": 0.25, "2>0": 1.5, "0>2": 0.25, "2>0 piece": 0.25 }
  seed 3 number 2 entrance_site_4: 8.50 m of hard edge, steepest metre of the walk 0.50 m { "0>1": 2.5, "0>2 land": 2.5, "1>0": 0.75, "0>2": 2.0, "2>0": 0.5, "2>0 piece": 0.25 }
  seed 3 number 2 entrance_site_5: 2.25 m of hard edge, steepest metre of the walk 0.00 m { "0>2": 0.5, "2>0": 0.5, "0>2 land": 1.25 }
  seed 3 number 2 entrance_site_6: 3.50 m of hard edge, steepest metre of the walk 0.50 m { "1>0": 3.25, "0>1": 0.25 }
  seed 3 number 2 entrance_site_7: 3.00 m of hard edge, steepest metre of the walk 0.60 m { "0>1": 3.0 }
  seed 3 number 2 entrance_site_8: 4.00 m of hard edge, steepest metre of the walk 0.65 m { "1>0": 3.0, "0>2 land": 1.0 }
  seed 3 number 2 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.02 m {  }
  seed 3 number 2 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.03 m {  }
  seed 3 number 2 entrance_site_11: 9.50 m of hard edge, steepest metre of the walk 0.25 m { "0>1": 3.25, "1>0": 0.25, "0>0": 3.0, "0>2 land": 3.0 }
  seed 3 number 2 entrance_site_12: 10.25 m of hard edge, steepest metre of the walk 0.50 m { "0>0": 3.5, "0>1": 3.5, "1>0": 0.25, "0>2 land": 2.5, "1>0 land": 0.25, "0>0 land": 0.25 }
  seed 3 number 3 entrance_site_1: 0.00 m of hard edge, steepest metre of the walk 0.17 m {  }
  seed 3 number 3 entrance_site_2: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
  seed 3 number 3 entrance_site_3: 0.00 m of hard edge, steepest metre of the walk 0.14 m {  }
  seed 3 number 3 entrance_site_4: 0.00 m of hard edge, steepest metre of the walk 0.18 m {  }
  seed 3 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
  seed 3 number 3 entrance_site_6: 0.00 m of hard edge, steepest metre of the walk 0.04 m {  }
  seed 3 number 3 entrance_site_7: 0.00 m of hard edge, steepest metre of the walk 0.13 m {  }
  seed 3 number 3 entrance_site_8: 0.00 m of hard edge, steepest metre of the walk 0.03 m {  }
  seed 3 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.02 m {  }
  seed 3 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
  seed 3 number 3 entrance_site_11: 0.00 m of hard edge, steepest metre of the walk 0.15 m {  }
  seed 3 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.21 m {  }
  ok   MP1 the pads of 36 mouths run out into the land: 0.00 m of hard edge at the worst
  ok   MP1 the plant: number 2's pads have 189.2 m of it in all (number 3: 0.0 m)
  ok   MP2 number 2's pads are the ones it always had
  ok   MP3 no metre of a walk rises more than 0.22 m
  MOUTH PADS: PASS (4 passed, 0 failed)
```

**test_mouths_walked SEED=1 REALM_COUNTRY=3: green, 12 of 12.** Its lines:
```
  sacrificial_altar entrance_site_1: walked; longest held up 0.20 s
  haunted_manor entrance_site_2: walked; longest held up 0.23 s at (903.0, 61.2, -126.21)
  crypt entrance_site_3: walked; longest held up 0.15 s
  sinkhole entrance_site_4: walked; longest held up 0.07 s; 2.0 s until the land was there
  sacrificial_altar entrance_site_5: walked; longest held up 0.20 s; 0.3 s until the land was there
  abandoned_mine entrance_site_6: walked; longest held up 0.07 s
  ice_cave entrance_site_7: walked; longest held up 0.10 s; 2.6 s until the land was there
  monster_lair entrance_site_8: walked; longest held up 0.07 s; 0.7 s until the land was there
  barrow entrance_site_9: walked; longest held up 0.07 s; 0.2 s until the land was there
  sunken_temple entrance_site_10: walked; longest held up 0.08 s
  cave_mouth entrance_site_11: walked; longest held up 0.15 s; 0.2 s until the land was there
  ruined_tower entrance_site_12: walked; longest held up 0.25 s at (457.0, 41.31, -893.02)
  ok   W1 12 of 12 mouths walked in and out by the forward key
  ok   W1 never held up more than 0.25 s
  ok   W2 W4 at the foot of 12 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
  ok   W3 the plant: a wall across the way is told
  MOUTHS WALKED: PASS (4 checks, 0 failed)
```

**The walks of SEED=2 and SEED=3 had not begun on 591202b6 and are not run here: free.** (cf2d79b1 is newer, 1225_174242.)

