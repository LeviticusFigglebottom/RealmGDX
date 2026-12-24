# Result 1224_173057_dungeons (final, 22:49 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@6b6113f8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| byhand_borrowed_supper | PASS | 0 | 141 | 0 | 0 |
| byhand_drowned_choir | PASS | 0 | 265 | 0 | 0 |
| byhand_house_that_counts | PASS | 0 | 159 | 0 | 0 |
| byhand_last_shift | PASS | 0 | 200 | 0 | 0 |
| byhand_tower_downward | PASS | 0 | 215 | 0 | 0 |
| byhand_widows_light | PASS | 0 | 207 | 0 | 0 |
| lambda_lint | PASS | 0 | 8 | 0 | 0 |
| op_lint | PASS | 0 | 115 | 0 | 0 |
| test_db_bots | PASS | 0 | 573 | 0 | 0 |
| test_db_loot_reach | PASS | 0 | 191 | 0 | 1 |
| test_door_in_a_fight | PASS | 0 | 167 | 0 | 1 |
| test_near_things | PASS | 0 | 124 | 0 | 0 |
| test_s_site_dungeon_reach | PASS | 0 | 139 | 0 | 1 |
| test_site_presets | PASS | 0 | 298 | 0 | 0 |
| test_site_puzzles | PASS | 0 | 114 | 0 | 0 |
| test_tight_camera | PASS | 0 | 65 | 0 | 0 |
| test_valley_site_dungeon_mount | PASS | 0 | 373 | 0 | 3 |
| test_vault_interior_cut | PASS | 0 | 52 | 0 | 0 |

**byhand_borrowed_supper** (rc=0, 141 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_drowned_choir** (rc=0, 265 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_house_that_counts** (rc=0, 159 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_last_shift** (rc=0, 200 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_tower_downward** (rc=0, 215 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_widows_light** (rc=0, 207 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**lambda_lint** (rc=0, 8 s)
```
6 passed in 4.16s
```

**op_lint** (rc=0, 115 s)
```
78 passed in 22.48s
```

**test_db_bots** (rc=0, 573 s)
```
SUMMARY: 21/21 PASS, 0 FAIL (539373 ms)
```

**test_db_loot_reach** (rc=0, 191 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**test_door_in_a_fight** (rc=0, 167 s)
```
SUMMARY: 5/5 PASS, 0 FAIL
```

**test_near_things** (rc=0, 124 s)
```
SUMMARY: 7/7 PASS, 0 FAIL
```

**test_s_site_dungeon_reach** (rc=0, 139 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**test_site_presets** (rc=0, 298 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 259.8 s
```

**test_site_puzzles** (rc=0, 114 s)
```
  [PASS] [T1] runtime under 90 s -- 76225 ms
=== 23 passed, 0 failed ===
```

**test_tight_camera** (rc=0, 65 s)
```
```

**test_valley_site_dungeon_mount** (rc=0, 373 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**test_vault_interior_cut** (rc=0, 52 s)
```
test_vault_interior_cut: 8 passed, 0 failed
```

There is no test_site_puzzles_pure on this sha: 1224_173320 names it rightly (REALM_PZ_PURE=1), and GT6 runs it there. The parts by hand have REALM_PZ_QUICK=1 beside REALM_PZ_ONLY: the named place is played whole, only the building of the twelve valleys is left out.

