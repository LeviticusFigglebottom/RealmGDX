# Result 1224_180637_dungeons (final, 22:49 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@162dd335; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| byhand_borrowed_supper | PASS | 0 | 141 | 0 | 0 |
| byhand_drowned_choir | PASS | 0 | 251 | 0 | 0 |
| byhand_house_that_counts | PASS | 0 | 152 | 0 | 0 |
| byhand_last_shift | PASS | 0 | 187 | 0 | 0 |
| byhand_tower_downward | PASS | 0 | 205 | 0 | 0 |
| byhand_widows_light | PASS | 0 | 195 | 0 | 0 |
| lambda_lint | PASS | 0 | 8 | 0 | 0 |
| op_lint | PASS | 0 | 103 | 0 | 0 |
| test_db_bots | PASS | 0 | 678 | 0 | 0 |
| test_db_loot_reach | PASS | 0 | 201 | 0 | 1 |
| test_door_in_a_fight | PASS | 0 | 173 | 0 | 1 |
| test_near_things | PASS | 0 | 155 | 0 | 0 |
| test_s_site_dungeon_reach | PASS | 0 | 140 | 0 | 1 |
| test_site_presets | PASS | 0 | 340 | 0 | 0 |
| test_tight_camera | PASS | 0 | 68 | 0 | 0 |
| test_valley_site_dungeon_mount | PASS | 0 | 276 | 0 | 3 |
| test_vault_interior_cut | PASS | 0 | 46 | 0 | 0 |

**byhand_borrowed_supper** (rc=0, 141 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_drowned_choir** (rc=0, 251 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_house_that_counts** (rc=0, 152 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_last_shift** (rc=0, 187 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_tower_downward** (rc=0, 205 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_widows_light** (rc=0, 195 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**lambda_lint** (rc=0, 8 s)
```
6 passed in 3.46s
```

**op_lint** (rc=0, 103 s)
```
78 passed in 17.52s
```

**test_db_bots** (rc=0, 678 s)
```
SUMMARY: 21/21 PASS, 0 FAIL (643698 ms)
```

**test_db_loot_reach** (rc=0, 201 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**test_door_in_a_fight** (rc=0, 173 s)
```
SUMMARY: 5/5 PASS, 0 FAIL
```

**test_near_things** (rc=0, 155 s)
```
SUMMARY: 7/7 PASS, 0 FAIL
```

**test_s_site_dungeon_reach** (rc=0, 140 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**test_site_presets** (rc=0, 340 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 297.7 s
```

**test_tight_camera** (rc=0, 68 s)
```
```

**test_valley_site_dungeon_mount** (rc=0, 276 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**test_vault_interior_cut** (rc=0, 46 s)
```
test_vault_interior_cut: 8 passed, 0 failed
```

The parts by hand have REALM_PZ_QUICK=1 beside REALM_PZ_ONLY: the named place is played whole, only the building of the twelve valleys is left out.

**To the T1 row of test_site_puzzles, red at GT6 (94.8 and 94.9 s of 90, RES_1224_180301):** on claude/prod-hands-torch a7a073fd, with the same star dials test, GT8 measured 98.0 s with three suites beside it and 64.6 s nearly alone (RES_1224_181952). So on this box it is the load. With two or three jobs beside, the limit of 90 s is too near.

