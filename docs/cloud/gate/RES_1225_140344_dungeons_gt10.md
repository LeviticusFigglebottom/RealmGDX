# Result 1225_140344_dungeons_gt10 (part, 3 to come, by GT10)
- branch: claude/prod-mouths-ten @ 75ebd3de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 14:05 UTC, whole: all four runs, every line of each will be printed.** No import is needed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_mouths_walk -- look=2 n=4 [--fixed-fps 60] | 75ebd3de | **FAIL** rc=1 | 169 | 3.4 | 0 |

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
