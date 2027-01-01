# Result 1231_233228_weapons-gear2-p4_gt8 (FINAL, 00:08 UTC, by GT8)
- branch: claude/prod-weapons-p4@d7e3cd2a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_at_ease | PASS | 0 | 260 | 0 | 0 |
| test_gear_on_back | PASS | 0 | 75 | 0 | 0 |
| test_gear_through_play | PASS | 0 | 49 | 0 | 0 |
| test_horse_ride | PASS | 0 | 55 | 0 | 1 |
| test_ride_pose | PASS | 0 | 49 | 0 | 1 |
| test_saddle_fight | PASS | 0 | 71 | 0 | 0 |
| test_shot_as_drawn | PASS | 0 | 415 | 0 | 1 |
| test_valley_saddle | PASS | 0 | 407 | 0 | 2 |

**test_at_ease** (rc=0, 260 s)
```
```

**test_gear_on_back** (rc=0, 75 s)
```
```

**test_gear_through_play** (rc=0, 49 s)
```
```

**test_horse_ride** (rc=0, 55 s)
```
SUMMARY 105/105
```

**test_ride_pose** (rc=0, 49 s)
```
SUMMARY 63/63
```

**test_saddle_fight** (rc=0, 71 s)
```
```

**test_shot_as_drawn** (rc=0, 415 s)
```
```

**test_valley_saddle** (rc=0, 407 s)
```
VALLEY_SADDLE_SUMMARY: passed=55 failed=0
```

**Taken by GT8, 23:36 UTC: test_gear_on_back, test_at_ease, test_gear_through_play, test_shot_as_drawn, test_ride_pose, test_saddle_fight, test_valley_saddle, test_horse_ride.** What is not named here is free.

**All eight green on d7e3cd2a:** the sitting man's bow is cured (test_gear_on_back, test_at_ease, red on d70c71d6 an hour before) and nothing in the saddle moved.

