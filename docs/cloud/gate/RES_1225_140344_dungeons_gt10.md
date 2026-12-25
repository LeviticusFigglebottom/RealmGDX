# Result 1225_140344_dungeons_gt10 (complete, by GT10)
- branch: claude/prod-mouths-ten @ 75ebd3de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 14:05 UTC, whole: all four runs, every line of each will be printed.** No import is needed.

**test_mouth_pads, SEEDS=1,2,3: green.**

**test_db_mouths_walk -- look=2 n=4: 73 of 78; all five red rows are the kind nest_hole.** In its later look he stops 2.2 m short of the door at the top of the way in (hold 1, delve 3, den 1, deep_delve 6), and MW5 names 53 steps higher than he walks up, those it lists all nest_hole. Every other kind is walked in and out. The lines stand whole below.

**test_mouths_walked SEED=3 REALM_COUNTRY=3: 11 of 12, two places:**
- monster_lair entrance_site_8: he stops 1.90 m short of its last point, at (652.9, 52.6, -140.15), against the mouth's own collision.
- abandoned_mine entrance_site_12: walked, but held up for 3.02 s at (852.92, 76.05, -356.44). The same spot held him 0.58 s on 0325cc40.

**test_mouths_walked SEED=2 REALM_COUNTRY=3: 11 of 12.** cave_mouth entrance_site_12: he stops 1.93 m short of its last point, at (-312.62, 14.6, -0.15), against the mouth's own collision, in the same way as the lair of SEED=3 (the rays meet it at 0.93, 1.06 and 1.18 m there, at 0.91, 1.03 and 1.16 m at the lair). So one fault, I think, at two mouths. entrance_site_3, which held him up for 3 s before, is walked with 0.08 s.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_mouth_pads (SEEDS_1_2_3) | 75ebd3de | pass | 221 | 3.6 | 0 |
| test_db_mouths_walk -- look=2 n=4 [--fixed-fps 60] | 75ebd3de | **FAIL** rc=1 | 169 | 3.4 | 0 |
| test_mouths_walked (SEED_3_COUNTRY_3) | 75ebd3de | **FAIL** rc=1 | 606 | 5.7 | 0 |
| test_mouths_walked (SEED_2_COUNTRY_3) | 75ebd3de | **FAIL** rc=1 | 618 | 5.8 | 0 |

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

**test_mouths_walked (SEED_3_COUNTRY_3)** @ 75ebd3de (rc=1, 606 s)
```
FAIL W1 11 of 12 mouths walked in and out by the forward key: monster_lair entrance_site_8: in: 1.90 m short of point 3 of 3, at (652.9, 52.6, -140.15); before him: 0.1 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 0.91 m, 0.3 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 1.03 m, 0.9 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 1.16 m, touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), speed 0.06, held false, fight '', health <null>, on floor true; ground ahead: -1.54 -0.41 -0.47 -0.10 0.28 1.15 1.09 1.34 1.53
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
MOUTHS WALKED: FAILED (4 checks, 3 failed)
```

test_mouths_walked (SEED_3_COUNTRY_3) @ 75ebd3de, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _signposts (res://world/roadside/region_roadside.gd:644)
         [1] setup (res://world/roadside/region_roadside.gd:68)
         [2] prepare (res://world/region/region_pager.gd:361)
         [3] build_valley (res://scenes/valley/valley_world.gd:357)
         [4] _ready (res://scenes/valley/living_valley.gd:636)
         [5] _run (res://world/region/tests/test_mouths_walked.gd:304)
--- seed 3, the country of number 3, 12 mouths
ValleyWorld arrival: Actor1001 held at (-838.50, 43.91, 220.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-838.50, 43.91, 220.00) after 2.8 s
ValleyWorld arrival: Actor1001 held at (-835.50, 43.55, 220.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-835.50, 43.55, 220.00) after 0.9 s
     barrow entrance_site_1: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-900.00, 77.15, -401.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-900.00, 77.15, -401.50) after 0.8 s
ValleyWorld arrival: Actor1001 held at (-900.00, 78.30, -410.88) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-900.00, 78.30, -410.88) after 0.9 s
     abandoned_mine entrance_site_2: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (855.00, 45.36, 341.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (855.00, 45.36, 341.50) after 2.9 s
ValleyWorld arrival: Actor1001 held at (855.00, 44.80, 344.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (855.00, 44.80, 344.50) after 1.7 s
     cave_mouth entrance_site_3: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (341.36, 42.71, -539.36) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (341.36, 42.71, -539.36) after 0.7 s
ValleyWorld arrival: Actor1001 held at (343.50, 42.80, -538.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (343.50, 42.80, -538.00) after 0.7 s
     sinkhole entrance_site_4: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (881.19, 31.87, 636.39) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (881.19, 31.87, 636.39) after 9.2 s
ValleyWorld arrival: Actor1001 held at (884.94, 32.05, 636.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (884.94, 32.05, 636.00) after 1.4 s
     ice_cave entrance_site_5: walked; longest held up 0.17 s
ValleyWorld arrival: Actor1001 held at (-540.00, 19.42, 741.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-540.00, 19.42, 741.50) after 1.4 s
ValleyWorld arrival: Actor1001 held at (-540.00, 19.80, 745.12) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-540.00, 19.80, 745.12) after 0.8 s
     ruined_tower entrance_site_6: walked; longest held up 0.18 s
ValleyWorld arrival: Actor1001 held at (298.50, 38.35, -880.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (298.50, 38.35, -880.00) after 2.8 s
ValleyWorld arrival: Actor1001 held at (295.12, 38.05, -880.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (295.12, 38.05, -880.00) after 1.2 s
     crypt entrance_site_7: walked; longest held up 0.10 s
ValleyWorld arrival: Actor1001 held at (658.50, 52.23, -140.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (658.50, 52.23, -140.00) after 2.7 s
     monster_lair entrance_site_8: in: 1.90 m short of point 3 of 3, at (652.9, 52.6, -140.15); before him: 0.1 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 0.91 m, 0.3 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 1.03 m, 0.9 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 1.16 m, touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), speed 0.06, held false, fight '', health <null>, on floor true; ground ahead: -1.54 -0.41 -0.47 -0.10 0.28 1.15 1.09 1.34 1.53; longest held up 3.02 s at (653.23, 51.49, -140.17)
       stopped in, point 3 of 3, at (653.24, 51.49, -140.17); before him: 0.1 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 0.43 m, 0.3 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 0.43 m, 0.5 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 0.43 m, 0.9 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 0.99 m, touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), speed 0.00, held false, fight '', health <null>, on floor true; ground ahead: -0.18 -0.18 0.63 0.70 0.95 1.32 1.38 1.26 -0.68; neither a step aside nor a jump helped
ValleyWorld arrival: Actor1001 held at (-138.60, 2.86, 819.47) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-138.60, 2.86, 819.47) after 4.0 s
ValleyWorld arrival: Actor1001 held at (-135.50, 2.30, 818.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-135.50, 2.30, 818.00) after 2.3 s
     sinkhole entrance_site_9: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-758.60, 33.40, 540.53) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-758.60, 33.40, 540.53) after 0.8 s
ValleyWorld arrival: Actor1001 held at (-755.50, 32.80, 542.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-755.50, 32.80, 542.00) after 1.2 s
     sinkhole entrance_site_10: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-381.69, 31.64, -377.61) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-381.69, 31.64, -377.61) after 7.2 s
ValleyWorld arrival: Actor1001 held at (-386.00, 31.80, -378.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-386.00, 31.80, -378.00) after 2.3 s
     cave_mouth entrance_site_11: walked; longest held up 0.20 s
ValleyWorld arrival: Actor1001 held at (856.74, 74.90, -355.02) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (856.74, 74.90, -355.02) after 1.5 s
ValleyWorld arrival: Actor1001 held at (847.12, 76.55, -358.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (847.12, 76.55, -358.00) after 1.1 s
     abandoned_mine entrance_site_12: walked; longest held up 3.02 s at (852.92, 76.05, -356.44)
       stopped in, point 2 of 5, at (852.92, 76.05, -356.44); before him: 0.1 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.30 m, 0.3 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.30 m, 0.5 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.30 m, touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), speed 0.00, held false, fight '', health <null>, on floor true; ground ahead: -0.02 0.03 0.89 0.89 0.15 0.17 0.18 0.18 0.18; he got on by move_left
FAIL W1 11 of 12 mouths walked in and out by the forward key: monster_lair entrance_site_8: in: 1.90 m short of point 3 of 3, at (652.9, 52.6, -140.15); before him: 0.1 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 0.91 m, 0.3 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 1.03 m, 0.9 up: 3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at 1.16 m, touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), touches lley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_8 at (0.0, 0.0, 0.0), speed 0.06, held false, fight '', health <null>, on floor true; ground ahead: -1.54 -0.41 -0.47 -0.10 0.28 1.15 1.09 1.34 1.53
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
   at: cleanup (core/object/object.cpp:2609)
```

**test_mouths_walked (SEED_2_COUNTRY_3)** @ 75ebd3de (rc=1, 618 s)
```
FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_12: in: 1.93 m short of point 3 of 3, at (-312.62, 14.6, -0.15); before him: 0.1 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.93 m, 0.3 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 1.06 m, 0.9 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 1.18 m, touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), speed 0.00, held false, fight '', health <null>, on floor true; ground ahead: -1.53 -0.41 -0.47 1.15 0.28 0.97 0.78 0.97 1.15
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
MOUTHS WALKED: FAILED (4 checks, 3 failed)
```

test_mouths_walked (SEED_2_COUNTRY_3) @ 75ebd3de, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
--- seed 2, the country of number 3, 12 mouths
ValleyWorld arrival: Actor1001 held at (-841.66, 52.89, -202.31) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-841.66, 52.89, -202.31) after 2.4 s
ValleyWorld arrival: Actor1001 held at (-845.50, 53.05, -202.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-845.50, 53.05, -202.00) after 1.1 s
     haunted_manor entrance_site_1: walked; longest held up 0.23 s at (-852.29, 50.2, -202.0)
ValleyWorld arrival: Actor1001 held at (861.40, 65.74, -159.47) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (861.40, 65.74, -159.47) after 4.8 s
ValleyWorld arrival: Actor1001 held at (864.50, 66.30, -158.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (864.50, 66.30, -158.00) after 3.8 s
     barrow entrance_site_2: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-821.50, 35.78, 300.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-821.50, 35.78, 300.00) after 0.8 s
ValleyWorld arrival: Actor1001 held at (-823.50, 35.55, 300.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-823.50, 35.55, 300.00) after 2.1 s
ValleyWorld arrival: Actor1001 held at (-825.00, 35.80, 300.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-825.00, 35.80, 300.00) after 1.6 s
     cave_mouth entrance_site_3: walked; longest held up 0.08 s; 2.1 s until the land was there
ValleyWorld arrival: Actor1001 held at (-860.00, 57.15, -501.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-860.00, 57.15, -501.50) after 0.9 s
ValleyWorld arrival: Actor1001 held at (-860.00, 56.80, -504.75) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-860.00, 56.80, -504.75) after 2.1 s
     ruined_tower entrance_site_4: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (880.00, 61.90, 521.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (880.00, 61.90, 521.50) after 1.3 s
ValleyWorld arrival: Actor1001 held at (880.00, 61.80, 528.69) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (880.00, 61.80, 528.69) after 0.8 s
     abandoned_mine entrance_site_5: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-521.90, 27.40, -440.78) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-521.90, 27.40, -440.78) after 0.6 s
ValleyWorld arrival: Actor1001 held at (-524.03, 27.55, -439.97) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-524.03, 27.55, -439.97) after 2.9 s
ValleyWorld arrival: Actor1001 held at (-528.50, 28.55, -438.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-528.50, 28.55, -438.00) after 0.6 s
     sacrificial_altar entrance_site_6: walked; longest held up 0.18 s; 2.9 s until the land was there
ValleyWorld arrival: Actor1001 held at (-600.68, 37.65, -778.45) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-600.68, 37.65, -778.45) after 0.4 s
ValleyWorld arrival: Actor1001 held at (-603.00, 38.05, -776.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-603.00, 38.05, -776.00) after 0.8 s
     sunken_temple entrance_site_7: walked; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (-701.63, 29.65, 557.77) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-701.63, 29.65, 557.77) after 1.2 s
ValleyWorld arrival: Actor1001 held at (-705.00, 29.80, 558.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-705.00, 29.80, 558.00) after 1.2 s
     sinkhole entrance_site_8: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (818.50, 85.30, -480.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (818.50, 85.30, -480.00) after 3.4 s
ValleyWorld arrival: Actor1001 held at (811.62, 84.55, -480.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (811.62, 84.55, -480.00) after 2.4 s
     abandoned_mine entrance_site_9: walked; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (520.00, 41.65, 181.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (520.00, 41.65, 181.50) after 1.1 s
ValleyWorld arrival: Actor1001 held at (520.00, 41.55, 185.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (520.00, 41.55, 185.00) after 0.9 s
     crypt entrance_site_10: walked; longest held up 0.10 s
ValleyWorld arrival: Actor1001 held at (859.61, 48.30, 117.96) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (859.61, 48.30, 117.96) after 0.6 s
ValleyWorld arrival: Actor1001 held at (859.00, 48.55, 115.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (859.00, 48.55, 115.50) after 0.6 s
     barrow entrance_site_11: walked; longest held up 0.08 s; 0.6 s until the land was there
ValleyWorld arrival: Actor1001 held at (-318.50, 13.79, 0.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-318.50, 13.79, 0.00) after 1.5 s
     cave_mouth entrance_site_12: in: 1.93 m short of point 3 of 3, at (-312.62, 14.6, -0.15); before him: 0.1 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.93 m, 0.3 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 1.06 m, 0.9 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 1.18 m, touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), speed 0.00, held false, fight '', health <null>, on floor true; ground ahead: -1.53 -0.41 -0.47 1.15 0.28 0.97 0.78 0.97 1.15; longest held up 3.02 s at (-312.92, 13.49, -0.17)
       stopped in, point 3 of 3, at (-312.92, 13.49, -0.17); before him: 0.1 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.42 m, 0.3 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.42 m, 0.5 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.42 m, 0.9 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.99 m, touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), speed 0.00, held false, fight '', health <null>, on floor true; ground ahead: -0.18 -0.18 0.64 0.70 0.95 1.32 1.70 1.70 -0.68; neither a step aside nor a jump helped
FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_12: in: 1.93 m short of point 3 of 3, at (-312.62, 14.6, -0.15); before him: 0.1 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 0.93 m, 0.3 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 1.06 m, 0.9 up: D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at 1.18 m, touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), touches ley/@Node3D@2/ValleyTerrain/RegionPager/SiteCollision_entrance_site_12 at (0.0, 0.0, 0.0), speed 0.00, held false, fight '', health <null>, on floor true; ground ahead: -1.53 -0.41 -0.47 1.15 0.28 0.97 0.78 0.97 1.15
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
   at: cleanup (core/object/object.cpp:2609)
```
