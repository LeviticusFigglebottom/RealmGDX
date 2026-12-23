# Result 1223_104526_dungeons (part, 23 to come, 11:01 UTC, by GT8)
- branch: claude/prod-light@93747f90; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| carried_light | 0 | 107 | 0 | 1 |
| carried_light_plant_eternal | 1 | 100 | 0 | 1 |
| dungeon_watch | 0 | 295 | 0 | 1 |
| dungeon_watch_plant_still | 1 | 278 | 0 | 1 |
| light_here | 0 | 45 | 0 | 0 |

**carried_light** (rc=0, 107 s)
```
SUMMARY test_carried_light: 7 passed, 0 failed
```

**carried_light_plant_eternal** (rc=1, 100 s)
```
  [FAIL] CL2 half way 100 of 100 left; the next is lit and on the key: false; then dark: 0.97; []
  [FAIL] CL4 a new candle: 100 of 100, the candle used false; then none: the lantern is his still and dark
  [FAIL] CL7 100 of 100 left, and as many in the save
SUMMARY test_carried_light: 4 passed, 3 failed
```

**dungeon_watch** (rc=0, 295 s)
```
SUMMARY test_dungeon_watch: 5 passed, 0 failed
```

**dungeon_watch_plant_still** (rc=1, 278 s)
```
  [FAIL] DW3 3 goblins: at noon 2 asleep, 1 on guard, 1 of them away from where the plan put them; by night 2 asleep; on floor they can walk: true
  [FAIL] DW4 after the bell 0 walked, 3 of 3 stand where this watch wants them
SUMMARY test_dungeon_watch: 3 passed, 2 failed
```

**light_here** (rc=0, 45 s)
```
SUMMARY test_light_here: 5 passed, 0 failed
```

`test_site_dungeon_play` in two processes with `--seeds 2` over all 25 kinds: at its default of 8 seeds it needs some two hours here.
op_lint (Python): **pass**, 0 open operators, 89 worker entries.


