# Result 1223_104526_dungeons (part, 26 to come, 10:55 UTC, by GT8)
- branch: claude/prod-light@93747f90; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| carried_light | 0 | 107 | 0 | 1 |
| light_here | 0 | 45 | 0 | 0 |

**carried_light** (rc=0, 107 s)
```
SUMMARY test_carried_light: 7 passed, 0 failed
```

**light_here** (rc=0, 45 s)
```
SUMMARY test_light_here: 5 passed, 0 failed
```

`test_site_dungeon_play` in two processes with `--seeds 2` over all 25 kinds: at its default of 8 seeds it needs some two hours here.
op_lint (Python): **pass**, 0 open operators, 89 worker entries.


