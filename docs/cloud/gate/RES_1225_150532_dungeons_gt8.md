# Result 1225_150532_dungeons_gt8 (part, 4 to come, 15:13 UTC, by GT8)
- branch: claude/prod-mouths-ten@591202b6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths_walk | PASS | 0 | 106 | 0 | 0 |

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

**Taken by GT8, 15:06 UTC: test_db_mouths_walk, test_mouth_pads, test_mouths_walked (all three runs).** What is not named here is not mine.

