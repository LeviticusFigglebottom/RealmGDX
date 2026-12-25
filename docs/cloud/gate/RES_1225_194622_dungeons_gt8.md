# Result 1225_194622_dungeons_gt8 (final, 20:08 UTC, by GT8)
- branch: claude/prod-mouths-ten@1d8729a2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths_walk | **FAIL** | 1 | 191 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 165 | 0 | 0 |

**test_db_mouths_walk** (rc=1, 191 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MW barrow_mound delve 3: down to its door and out again, the later look
  [PASS] MW4 barrow_mound delve 3: never held up
  [PASS] MW7 barrow_mound delve 3: over its hill, and under it at the door
  [PASS] MW3 planted: a hill that knows of no passage under it is told
  [FAIL] MW barrow_mound den 1: down to its door and out again, the later look -- out: 1.97 m short, at (0.0, -0.18, 4.28)
  [PASS] MW4 barrow_mound den 1: never held up
  [PASS] MW7 barrow_mound den 1: over its hill, and under it at the door
  [PASS] MW bone_chapel hold 1: down to its door and out again, the later look
  [PASS] MW4 bone_chapel hold 1: never held up
  [PASS] MW bone_chapel delve 3: down to its door and out again, the later look
  [PASS] MW4 bone_chapel delve 3: never held up
  [PASS] MW buried_street delve 3: down to its door and out again, the later look
  [PASS] MW4 buried_street delve 3: never held up
  [PASS] MW buried_street den 1: down to its door and out again, the later look
  [PASS] MW4 buried_street den 1: never held up
  [FAIL] MW cave_mouth den 1: down to its door and out again, the later look -- in: 3.28 m short, at (0.18, 1.49, 1.85) (the door (0.0, -0.75, -1.44))
  [PASS] MW4 cave_mouth den 1: never held up
  [FAIL] MW7 cave_mouth den 1: over its hill, and under it at the door -- he stands at 4.58, the hill at 3.43
  [FAIL] MW cave_mouth deep_delve 6: down to its door and out again, the later look -- in: 3.83 m short, at (0.01, 1.35, 2.01) (the door (0.0, -0.75, -1.81))
  [PASS] MW4 cave_mouth deep_delve 6: never held up
  [FAIL] MW7 cave_mouth deep_delve 6: over its hill, and under it at the door -- he stands at 4.95, the hill at 3.97
  [PASS] MW library_door hold 1: down to its door and out again, the later look
  [PASS] MW4 library_door hold 1: never held up
  [PASS] MW7 library_door hold 1: over its hill, and under it at the door
  [PASS] MW library_door delve 3: down to its door and out again, the later look
  [PASS] MW4 library_door delve 3: never held up
  [FAIL] MW7 library_door delve 3: over its hill, and under it at the door -- 2.66 m short of above the door, at (0.06, 2.06, -5.29)
  [PASS] MW mausoleum_door den 1: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door den 1: never held up
  [PASS] MW mausoleum_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door deep_delve 6: never held up
  [FAIL] MW mine_adit deep_delve 6: down to its door and out again, the later look -- in: 0.72 m short, at (-0.05, 0.07, -0.84) (the door (0.0, 0.0, -1.56))
  [PASS] MW4 mine_adit deep_delve 6: never held up
  [FAIL] MW7 mine_adit deep_delve 6: over its hill, and under it at the door -- at the door, (0.0, 0.0, -1.79), he is taken for one buried in the hill
  [FAIL] MW mine_adit hold 1: down to its door and out again, the later look -- in: 0.92 m short, at (0.0, 0.07, -1.58) (the door (0.0, 0.0, -2.5))
  [PASS] MW4 mine_adit hold 1: never held up
  [FAIL] MW7 mine_adit hold 1: over its hill, and under it at the door -- at the door, (0.0, 0.0, -2.54), he is taken for one buried in the hill
  [FAIL] MW nest_hole hold 1: down to its door and out again, the later look -- in: 2.88 m short, at (-0.29, 2.57, 1.43) (the door (0.0, -0.75, -1.44))
  [PASS] MW4 nest_hole hold 1: never held up
  [PASS] MW7 nest_hole hold 1: over its hill, and under it at the door
  [FAIL] MW nest_hole delve 3: down to its door and out again, the later look -- in: 2.81 m short, at (0.3, 2.7, 1.98) (the door (0.0, -0.75, -0.81))
  [PASS] MW4 nest_hole delve 3: never held up
  [PASS] MW7 nest_hole delve 3: over its hill, and under it at the door
  [PASS] MW roost_ledge delve 3: down to its door and out again, the later look
  [PASS] MW4 roost_ledge delve 3: never held up
  [PASS] MW roost_ledge den 1: down to its door and out again, the later look
  [PASS] MW4 roost_ledge den 1: never held up
  [FAIL] MW root_door den 1: down to its door and out again, the later look -- out: 3.82 m short, at (0.0, -0.18, 0.84)
  [PASS] MW4 root_door den 1: never held up
  [PASS] MW7 root_door den 1: over its hill, and under it at the door
  [FAIL] MW root_door deep_delve 6: down to its door and out again, the later look -- out: 3.85 m short, at (0.04, -0.18, 1.77)
  [PASS] MW4 root_door deep_delve 6: never held up
  [PASS] MW7 root_door deep_delve 6: over its hill, and under it at the door
  [FAIL] MW sap_head hold 1: down to its door and out again, the later look -- in: 0.91 m short, at (0.0, 0.07, -1.65) (the door (0.0, 0.0, -2.56))
  [PASS] MW4 sap_head hold 1: never held up
  [FAIL] MW7 sap_head hold 1: over its hill, and under it at the door -- at the door, (0.0, 0.0, -2.6), he is taken for one buried in the hill
  [FAIL] MW sap_head delve 3: down to its door and out again, the later look -- in: 0.78 m short, at (0.0, 0.07, -1.47) (the door (0.0, 0.0, -2.25))
  [PASS] MW4 sap_head delve 3: never held up
  [FAIL] MW7 sap_head delve 3: over its hill, and under it at the door -- at the door, (0.0, 0.0, -2.42), he is taken for one buried in the hill
  [PASS] MW shrine_porch deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 shrine_porch deep_delve 6: never held up
  [PASS] MW shrine_porch hold 1: down to its door and out again, the later look
  [PASS] MW4 shrine_porch hold 1: never held up
  [PASS] MW temple_steps den 1: down to its door and out again, the later look
  [PASS] MW4 temple_steps den 1: never held up
  [FAIL] MW7 temple_steps den 1: over its hill, and under it at the door -- 3.67 m short of above the door, at (-0.04, 1.36, -6.61)
  [PASS] MW temple_steps deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 temple_steps deep_delve 6: never held up
  [PASS] MW7 temple_steps deep_delve 6: over its hill, and under it at the door
  [FAIL] MW warren_hole hold 1: down to its door and out again, the later look -- out: 1.79 m short, at (-0.01, -0.18, 0.46)
  [PASS] MW4 warren_hole hold 1: never held up
  [PASS] MW7 warren_hole hold 1: over its hill, and under it at the door
  [FAIL] MW warren_hole delve 3: down to its door and out again, the later look -- out: 1.80 m short, at (0.0, 0.01, 0.95)
  [PASS] MW4 warren_hole delve 3: never held up
  [PASS] MW7 warren_hole delve 3: over its hill, and under it at the door
  [PASS] MW ziggurat_door delve 3: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door delve 3: never held up
  [PASS] MW ziggurat_door den 1: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door den 1: never held up
  [PASS] MW5 every step of a way in is one he walks up (12 were higher before their sills)
  [PASS] MW6 every material of every mouth is there
  [PASS] MW3 planted: a material no palette has is told
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of bone_chapel is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 64/85 PASS, 21 FAIL
```

**test_every_script_loads** (rc=0, 165 s)
```
```

**Taken by GT8, 19:48 UTC: test_every_script_loads, test_db_mouths_walk.** What is not named here is not mine.

**test_every_script_loads green, no SCRIPT ERROR in either. test_db_mouths_walk (look=2) 64 of 85, 21 red; cf2d79b1 had 42 of 42 here (its MW and MW4 rows; MW7 is new).** 13 of the red rows are MW: he does not come down to the door, or not out again, any more. 8 are MW7. Every FAIL line whole:
```
  [FAIL] MW barrow_mound den 1: down to its door and out again, the later look -- out: 1.97 m short, at (0.0, -0.18, 4.28)
  [FAIL] MW cave_mouth den 1: down to its door and out again, the later look -- in: 3.28 m short, at (0.18, 1.49, 1.85) (the door (0.0, -0.75, -1.44))
  [FAIL] MW7 cave_mouth den 1: over its hill, and under it at the door -- he stands at 4.58, the hill at 3.43
  [FAIL] MW cave_mouth deep_delve 6: down to its door and out again, the later look -- in: 3.83 m short, at (0.01, 1.35, 2.01) (the door (0.0, -0.75, -1.81))
  [FAIL] MW7 cave_mouth deep_delve 6: over its hill, and under it at the door -- he stands at 4.95, the hill at 3.97
  [FAIL] MW7 library_door delve 3: over its hill, and under it at the door -- 2.66 m short of above the door, at (0.06, 2.06, -5.29)
  [FAIL] MW mine_adit deep_delve 6: down to its door and out again, the later look -- in: 0.72 m short, at (-0.05, 0.07, -0.84) (the door (0.0, 0.0, -1.56))
  [FAIL] MW7 mine_adit deep_delve 6: over its hill, and under it at the door -- at the door, (0.0, 0.0, -1.79), he is taken for one buried in the hill
  [FAIL] MW mine_adit hold 1: down to its door and out again, the later look -- in: 0.92 m short, at (0.0, 0.07, -1.58) (the door (0.0, 0.0, -2.5))
  [FAIL] MW7 mine_adit hold 1: over its hill, and under it at the door -- at the door, (0.0, 0.0, -2.54), he is taken for one buried in the hill
  [FAIL] MW nest_hole hold 1: down to its door and out again, the later look -- in: 2.88 m short, at (-0.29, 2.57, 1.43) (the door (0.0, -0.75, -1.44))
  [FAIL] MW nest_hole delve 3: down to its door and out again, the later look -- in: 2.81 m short, at (0.3, 2.7, 1.98) (the door (0.0, -0.75, -0.81))
  [FAIL] MW root_door den 1: down to its door and out again, the later look -- out: 3.82 m short, at (0.0, -0.18, 0.84)
  [FAIL] MW root_door deep_delve 6: down to its door and out again, the later look -- out: 3.85 m short, at (0.04, -0.18, 1.77)
  [FAIL] MW sap_head hold 1: down to its door and out again, the later look -- in: 0.91 m short, at (0.0, 0.07, -1.65) (the door (0.0, 0.0, -2.56))
  [FAIL] MW7 sap_head hold 1: over its hill, and under it at the door -- at the door, (0.0, 0.0, -2.6), he is taken for one buried in the hill
  [FAIL] MW sap_head delve 3: down to its door and out again, the later look -- in: 0.78 m short, at (0.0, 0.07, -1.47) (the door (0.0, 0.0, -2.25))
  [FAIL] MW7 sap_head delve 3: over its hill, and under it at the door -- at the door, (0.0, 0.0, -2.42), he is taken for one buried in the hill
  [FAIL] MW7 temple_steps den 1: over its hill, and under it at the door -- 3.67 m short of above the door, at (-0.04, 1.36, -6.61)
  [FAIL] MW warren_hole hold 1: down to its door and out again, the later look -- out: 1.79 m short, at (-0.01, -0.18, 0.46)
  [FAIL] MW warren_hole delve 3: down to its door and out again, the later look -- out: 1.80 m short, at (0.0, 0.01, 0.95)
SUMMARY: 64/85 PASS, 21 FAIL
```

