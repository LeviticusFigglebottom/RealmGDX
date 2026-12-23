# Result 1223_185006_dungeons (part, 17 to come, 19:35 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@a78b5417; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_borrowed_supper | 0 | 239 | 0 | 0 |
| byhand_drowned_choir | 0 | 383 | 0 | 0 |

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

byhand_pure is the test with REALM_PZ_PURE=1; each hand-made place runs with REALM_PZ_QUICK=1 beside REALM_PZ_ONLY. test_site_dungeon_play with `--seeds 2`. The seeds stand in 184442, 184903, 184709 and 184723.

last_shift is answered on 936646bb in RES_1223_190843.


