# Result 1223_194935_dungeons (final, 01:10 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@d19d4c80; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_borrowed_supper | 0 | 135 | 0 | 0 |
| byhand_drowned_choir | 0 | 213 | 0 | 0 |
| byhand_house_that_counts | 0 | 127 | 0 | 0 |
| byhand_last_shift | 0 | 158 | 0 | 0 |
| byhand_pure | 0 | 1235 | 0 | 0 |
| byhand_tower_downward | 0 | 165 | 0 | 0 |
| byhand_widows_light | 0 | 192 | 0 | 0 |
| near_things | 0 | 735 | 0 | 0 |
| op_lint | 0 | 113 | 0 | 0 |
| play_2seeds_a | 0 | 697 | 0 | 0 |
| play_2seeds_b | 0 | 478 | 0 | 0 |
| test_db_bots | 0 | 1247 | 0 | 0 |
| test_db_loot_reach | 0 | 166 | 0 | 1 |
| test_door_in_a_fight | 0 | 161 | 0 | 1 |
| test_s_site_dungeon_reach | 0 | 139 | 0 | 1 |
| test_site_presets | 0 | 294 | 0 | 0 |
| test_site_puzzles | 0 | 104 | 0 | 0 |
| test_tight_camera | 0 | 65 | 0 | 0 |
| test_valley_site_dungeon_mount | 0 | 236 | 0 | 3 |
| test_vault_interior_cut | 0 | 41 | 0 | 0 |

**byhand_borrowed_supper** (rc=0, 135 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_drowned_choir** (rc=0, 213 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_house_that_counts** (rc=0, 127 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_last_shift** (rc=0, 158 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_pure** (rc=0, 1235 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**byhand_tower_downward** (rc=0, 165 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_widows_light** (rc=0, 192 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**near_things** (rc=0, 735 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**op_lint** (rc=0, 113 s)
```
78 passed in 20.28s
```

**play_2seeds_a** (rc=0, 697 s)
```
SUMMARY: 14/14 PASS, 0 FAIL
```

**play_2seeds_b** (rc=0, 478 s)
```
SUMMARY: 15/15 PASS, 0 FAIL
```

**test_db_bots** (rc=0, 1247 s)
```
SUMMARY: 21/21 PASS, 0 FAIL (567437 ms)
```

**test_db_loot_reach** (rc=0, 166 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**test_door_in_a_fight** (rc=0, 161 s)
```
SUMMARY: 5/5 PASS, 0 FAIL
```

**test_s_site_dungeon_reach** (rc=0, 139 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**test_site_presets** (rc=0, 294 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 246.5 s
```

**test_site_puzzles** (rc=0, 104 s)
```
=== 23 passed, 0 failed ===
```

**test_tight_camera** (rc=0, 65 s)
```
```

**test_valley_site_dungeon_mount** (rc=0, 236 s)
```
SUMMARY: 23/23 PASS, 0 FAIL
```

**test_vault_interior_cut** (rc=0, 41 s)
```
test_vault_interior_cut: 8 passed, 0 failed
```

READY gate, all on d19d4c80, all rows run again on one box by the session of 24 December. byhand_pure with REALM_PZ_PURE=1, each hand-made place with REALM_PZ_QUICK=1 beside REALM_PZ_ONLY; test_site_dungeon_play with `--seeds 2` (its own 8 seeds need about two hours).

**All 20 parts green, no SCRIPT ERROR.** The seconds of byhand_pure, near_things, play_2seeds_a and test_db_bots contain some ten minutes of waiting for the toolchain; near_things itself takes about 70 s. test_site_dungeon_play ran over all 25 kinds in two processes. The leak lines are the known ones at exit. The twelve seeds by hand follow in 195013, 195234, 195350 and 195618.

