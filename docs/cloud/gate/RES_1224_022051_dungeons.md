# Result 1224_022051_dungeons (final, 02:31 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@cc177d31; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_widows_light | 0 | 223 | 0 | 0 |
| op_lint | 0 | 111 | 0 | 0 |
| test_valley_site_dungeon_mount | 1 | 234 | 1 | 1 |

**byhand_widows_light** (rc=0, 223 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**op_lint** (rc=0, 111 s)
```
78 passed in 21.66s
```

**test_valley_site_dungeon_mount** (rc=1, 234 s)
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Dictionary')
  FAIL  only 17 of 22 rows ran: a script error stopped it
SUMMARY: 17/18 PASS, 1 FAIL
```

