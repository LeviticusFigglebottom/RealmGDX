# Result 1225_140344_dungeons_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-mouths-ten @ 75ebd3de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 14:05 UTC, whole: all four runs, every line of each will be printed.** No import is needed.

**test_mouth_pads, SEEDS=1,2,3: green.**

**test_db_mouths_walk -- look=2 n=4: 73 of 78; all five red rows are the kind nest_hole.** In its later look he stops 2.2 m short of the door at the top of the way in (hold 1, delve 3, den 1, deep_delve 6), and MW5 names 53 steps higher than he walks up, those it lists all nest_hole. Every other kind is walked in and out. The lines stand whole below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_mouth_pads (SEEDS_1_2_3) | 75ebd3de | pass | 221 | 3.6 | 0 |
| test_db_mouths_walk -- look=2 n=4 [--fixed-fps 60] | 75ebd3de | **FAIL** rc=1 | 169 | 3.4 | 0 |

test_mouth_pads (SEEDS_1_2_3) @ 75ebd3de, lines asked for:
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
       seed 1 number 3 entrance_site_1: 1.00 m of hard edge, steepest metre of the walk 0.22 m { "2>0 piece": 1.0 }
       seed 1 number 3 entrance_site_2: 1.00 m of hard edge, steepest metre of the walk 0.22 m { "2>0 piece": 1.0 }
       seed 1 number 3 entrance_site_3: 1.00 m of hard edge, steepest metre of the walk 0.21 m { "2>0 piece": 1.0 }
       seed 1 number 3 entrance_site_4: 0.25 m of hard edge, steepest metre of the walk 0.21 m { "2>0 piece": 0.25 }
       seed 1 number 3 entrance_site_5: 0.25 m of hard edge, steepest metre of the walk 0.07 m { "2>0 piece": 0.25 }
       seed 1 number 3 entrance_site_6: 1.00 m of hard edge, steepest metre of the walk 0.46 m { "2>0 piece": 1.0 }
       seed 1 number 3 entrance_site_7: 0.00 m of hard edge, steepest metre of the walk 0.17 m {  }
       seed 1 number 3 entrance_site_8: 0.00 m of hard edge, steepest metre of the walk 0.09 m {  }
       seed 1 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.21 m {  }
       seed 1 number 3 entrance_site_10: 0.50 m of hard edge, steepest metre of the walk 0.17 m { "2>0 piece": 0.5 }
       seed 1 number 3 entrance_site_11: 0.75 m of hard edge, steepest metre of the walk 0.19 m { "2>0 piece": 0.75 }
       seed 1 number 3 entrance_site_12: 0.50 m of hard edge, steepest metre of the walk 0.16 m { "2>0 piece": 0.5 }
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
       seed 2 number 3 entrance_site_1: 1.00 m of hard edge, steepest metre of the walk 0.22 m { "2>0 piece": 1.0 }
       seed 2 number 3 entrance_site_2: 0.75 m of hard edge, steepest metre of the walk 0.19 m { "2>0 piece": 0.75 }
       seed 2 number 3 entrance_site_3: 0.00 m of hard edge, steepest metre of the walk 0.18 m {  }
       seed 2 number 3 entrance_site_4: 1.00 m of hard edge, steepest metre of the walk 0.18 m { "2>0 piece": 1.0 }
       seed 2 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m {  }
       seed 2 number 3 entrance_site_6: 0.00 m of hard edge, steepest metre of the walk 0.22 m {  }
       seed 2 number 3 entrance_site_7: 1.00 m of hard edge, steepest metre of the walk 0.18 m { "2>0 piece": 1.0 }
       seed 2 number 3 entrance_site_8: 0.00 m of hard edge, steepest metre of the walk 0.02 m {  }
       seed 2 number 3 entrance_site_9: 0.25 m of hard edge, steepest metre of the walk 0.15 m { "2>0 piece": 0.25 }
       seed 2 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.00 m {  }
       seed 2 number 3 entrance_site_11: 0.00 m of hard edge, steepest metre of the walk 0.03 m {  }
       seed 2 number 3 entrance_site_12: 0.00 m of hard edge, steepest metre of the walk 0.02 m {  }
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
       seed 3 number 3 entrance_site_1: 0.00 m of hard edge, steepest metre of the walk 0.09 m {  }
       seed 3 number 3 entrance_site_2: 1.00 m of hard edge, steepest metre of the walk 0.43 m { "2>0 piece": 1.0 }
       seed 3 number 3 entrance_site_3: 0.75 m of hard edge, steepest metre of the walk 0.14 m { "2>0 piece": 0.75 }
       seed 3 number 3 entrance_site_4: 0.00 m of hard edge, steepest metre of the walk 0.16 m {  }
       seed 3 number 3 entrance_site_5: 0.00 m of hard edge, steepest metre of the walk 0.00 m {  }
       seed 3 number 3 entrance_site_6: 0.50 m of hard edge, steepest metre of the walk 0.14 m { "2>0 piece": 0.5 }
       seed 3 number 3 entrance_site_7: 0.50 m of hard edge, steepest metre of the walk 0.18 m { "2>0 piece": 0.5 }
       seed 3 number 3 entrance_site_8: 1.00 m of hard edge, steepest metre of the walk 0.18 m { "2>0 piece": 1.0 }
       seed 3 number 3 entrance_site_9: 0.00 m of hard edge, steepest metre of the walk 0.01 m {  }
       seed 3 number 3 entrance_site_10: 0.00 m of hard edge, steepest metre of the walk 0.02 m {  }
       seed 3 number 3 entrance_site_11: 0.50 m of hard edge, steepest metre of the walk 0.11 m { "2>0 piece": 0.5 }
       seed 3 number 3 entrance_site_12: 0.25 m of hard edge, steepest metre of the walk 0.21 m { "2>0 piece": 0.25 }
ok   MP1 the pads of 36 mouths run out into the land: 1.00 m of hard edge at the worst
ok   MP1 the plant: number 2's pads have 189.2 m of it in all (number 3: 14.8 m)
ok   MP2 number 2's pads are the ones it always had
ok   MP3 no metre of a walk rises more than 0.46 m
MOUTH PADS: PASS (4 passed, 0 failed)
```

**test_db_mouths_walk -- look=2 n=4 [--fixed-fps 60]** @ 75ebd3de (rc=1, 169 s)
```
  [FAIL] MW nest_hole hold 1: down to its door and out again, the later look -- in: 2.24 m short, at (-0.17, -0.01, 0.8) (the door (0.0, -0.75, -1.44))
  [FAIL] MW nest_hole delve 3: down to its door and out again, the later look -- in: 2.24 m short, at (-0.17, -0.01, 1.42) (the door (0.0, -0.75, -0.81))
  [FAIL] MW nest_hole den 1: down to its door and out again, the later look -- in: 2.23 m short, at (-0.17, -0.01, 1.05) (the door (0.0, -0.75, -1.19))
  [FAIL] MW nest_hole deep_delve 6: down to its door and out again, the later look -- in: 2.23 m short, at (0.17, -0.01, 2.17) (the door (0.0, -0.75, -0.06))
  [FAIL] MW5 every step of a way in is one he walks up (65 were higher before their sills) -- 53: ["nest_hole hold 1/0 [81, 24, 36]", "nest_hole hold 1/0 [80, 36, 46]", "nest_hole hold 1/0 [76, 45, 57]", "nest_hole hold 1/0 [75, 57, 65]", "nest_hole hold 1/1 [89, 24, 36]", "nest_hole hold 1/1 [88, 36, 46]"]
SUMMARY: 73/78 PASS, 5 FAIL
```

test_db_mouths_walk -- look=2 n=4 [--fixed-fps 60] @ 75ebd3de, lines asked for:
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
  [FAIL] MW nest_hole hold 1: down to its door and out again, the later look -- in: 2.24 m short, at (-0.17, -0.01, 0.8) (the door (0.0, -0.75, -1.44))
  [PASS] MW4 nest_hole hold 1: never held up
  [FAIL] MW nest_hole delve 3: down to its door and out again, the later look -- in: 2.24 m short, at (-0.17, -0.01, 1.42) (the door (0.0, -0.75, -0.81))
  [PASS] MW4 nest_hole delve 3: never held up
  [FAIL] MW nest_hole den 1: down to its door and out again, the later look -- in: 2.23 m short, at (-0.17, -0.01, 1.05) (the door (0.0, -0.75, -1.19))
  [PASS] MW4 nest_hole den 1: never held up
  [FAIL] MW nest_hole deep_delve 6: down to its door and out again, the later look -- in: 2.23 m short, at (0.17, -0.01, 2.17) (the door (0.0, -0.75, -0.06))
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
  [FAIL] MW5 every step of a way in is one he walks up (65 were higher before their sills) -- 53: ["nest_hole hold 1/0 [81, 24, 36]", "nest_hole hold 1/0 [80, 36, 46]", "nest_hole hold 1/0 [76, 45, 57]", "nest_hole hold 1/0 [75, 57, 65]", "nest_hole hold 1/1 [89, 24, 36]", "nest_hole hold 1/1 [88, 36, 46]"]
  [PASS] MW6 every material of every mouth is there
  [PASS] MW3 planted: a material no palette has is told
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of bone_chapel is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 73/78 PASS, 5 FAIL
```
