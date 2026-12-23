# Result 1223_150720_weapons-slopesN1 (part, 2 to come, 15:31 UTC, by GT8)
- branch: claude/prod-slopes-keep@dc2e9abb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_another_ground | 0 | 469 | 0 | 1 |
| test_every_script_loads | 0 | 258 | 0 | 0 |
| test_home_land | 0 | 1061 | 0 | 1 |

**test_another_ground** (rc=0, 469 s)
```
SUMMARY PASS
```

**test_every_script_loads** (rc=0, 258 s)
```
```

**test_home_land** (rc=0, 1061 s)
```
SUMMARY PASS
```

**test_another_ground: green;** what f81463df lost when a journey was opened inside another one (the sellswords' camp) is mended. test_every_script_loads green. test_kept_ground was killed by the kernel for memory beside three others (rc 137, no verdict) and runs again almost alone.


