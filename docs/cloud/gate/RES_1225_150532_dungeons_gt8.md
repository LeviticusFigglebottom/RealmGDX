# Result 1225_150532_dungeons_gt8 (part, 3 to come, 15:18 UTC, by GT8)
- branch: claude/prod-mouths-ten@591202b6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths_walk | PASS | 0 | 106 | 0 | 0 |
| test_mouth_pads | PASS | 0 | 175 | 0 | 0 |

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

