# Result 1223_185006_dungeons (final, 00:36 UTC, by GT8: what was open is replaced by 1223_194935)
- branch: claude/prod-puzzles-by-hand@a78b5417; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_borrowed_supper | 0 | 239 | 0 | 0 |
| byhand_drowned_choir | 0 | 383 | 0 | 0 |
| byhand_house_that_counts | 0 | 172 | 0 | 0 |
| byhand_pure | 0 | 647 | 0 | 0 |
| byhand_tower_downward | 0 | 222 | 0 | 0 |
| byhand_widows_light | 0 | 234 | 0 | 0 |
| test_db_loot_reach | 0 | 152 | 0 | 1 |
| test_door_in_a_fight | 0 | 151 | 0 | 1 |
| test_near_things | 0 | 90 | 0 | 0 |
| test_s_site_dungeon_reach | 0 | 158 | 0 | 1 |
| test_site_presets | 0 | 284 | 0 | 0 |
| test_site_puzzles | 0 | 96 | 0 | 0 |
| test_tight_camera | 0 | 65 | 0 | 0 |
| test_valley_site_dungeon_mount | 0 | 254 | 0 | 3 |
| test_vault_interior_cut | 0 | 36 | 0 | 0 |

**byhand_borrowed_supper** (rc=0, 239 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_drowned_choir** (rc=0, 383 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_house_that_counts** (rc=0, 172 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_pure** (rc=0, 647 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**byhand_tower_downward** (rc=0, 222 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_widows_light** (rc=0, 234 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**test_db_loot_reach** (rc=0, 152 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**test_door_in_a_fight** (rc=0, 151 s)
```
SUMMARY: 5/5 PASS, 0 FAIL
```

**test_near_things** (rc=0, 90 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] NT1 on the line 1 (boxes 1, first (-0.45, 0.0, 1.35, 1.0), what hangs on it 1), before a hand 1, beside the lens 1
  [PASS] NT2 before him 0, at his side 0, behind the lens 0, across the room 0, his own view 0
  [PASS] NT5 grazed: gone 0, boxes 1, share gone 0.0
  [PASS] NT3 on the way back 0.60, then 0, what hangs on it 0, boxes 0
  [PASS] NT4 337 things in three places; []
SUMMARY: 5/5 PASS, 0 FAIL
```

**test_s_site_dungeon_reach** (rc=0, 158 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**test_site_presets** (rc=0, 284 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 254.6 s
```

**test_site_puzzles** (rc=0, 96 s)
```
=== 23 passed, 0 failed ===
```

**test_tight_camera** (rc=0, 65 s)
```
```

**test_valley_site_dungeon_mount** (rc=0, 254 s)
```
SUMMARY: 23/23 PASS, 0 FAIL
```

**test_vault_interior_cut** (rc=0, 36 s)
```
test_vault_interior_cut: 8 passed, 0 failed
```

byhand_pure is the test with REALM_PZ_PURE=1; each hand-made place runs with REALM_PZ_QUICK=1 beside REALM_PZ_ONLY. test_site_dungeon_play with `--seeds 2`. The seeds stand in 184442, 184903, 184709 and 184723.

last_shift is answered on 936646bb in RES_1223_190843.

byhand_pure 21 of 21; borrowed_supper, drowned_choir, house_that_counts, tower_downward and widows_light played to the end. **What the new rule of the interact key could touch is green so far:** near things 5, mount 23, dungeon reach 6, door in a fight 5, loot reach 8, puzzles, tight camera, vault cut.

Replaced by 1223_194935 (d19d4c80, the READY gate): what had not begun (op_lint) is left out here; the four parts still running end here.



24 December: test_db_bots, test_site_dungeon_play and op_lint were lost with the old box and were not run on a78b5417. By the lane's own word 1223_194935 replaces them; they run there on d19d4c80, the branch's newest commit.
