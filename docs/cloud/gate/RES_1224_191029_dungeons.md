# Result 1224_191029_dungeons (part, 13 to come, 19:30 UTC, by GT8)
- branch: claude/prod-cave-walls@0f9df624; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| build_1 | 0 | 850 | 0 | 0 |
| build_2 | 0 | 870 | 0 | 0 |
| op_and_lambda_lint | 0 | 181 | 0 | 0 |

**build_1** (rc=0, 850 s)
```
SUMMARY: 28/28 PASS, 0 FAIL
```

**build_2** (rc=0, 870 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**op_and_lambda_lint** (rc=0, 181 s)
```
78 passed in 20.35s
```

test_site_dungeon_play runs with --seeds 2, in four parts by --kinds: its default of 8 seeds needs about two hours.
test_site_dungeon_build runs at its own seeds in four parts by --kinds (build_1 to _4).

