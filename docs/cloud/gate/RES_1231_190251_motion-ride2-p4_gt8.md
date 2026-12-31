# Result 1231_190251_motion-ride2-p4_gt8 (part, 3 to come, 19:44 UTC, by GT8)
- branch: claude/prod-motion-p4@65d42c3c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_dismount_hillside | PASS | 0 | 55 | 0 | 0 |
| test_horse_river | PASS | 0 | 175 | 0 | 0 |
| test_road_life_journey | PASS | 0 | 650 | 0 | 1 |
| test_saddle_fight | PASS | 0 | 64 | 0 | 0 |
| test_saddle_pass | PASS | 0 | 109 | 0 | 0 |
| test_swim | **FAIL** | 98 | 0 | 0 | 0 |

**test_dismount_hillside** (rc=0, 55 s)
```
```

**test_horse_river** (rc=0, 175 s)
```
```

**test_road_life_journey** (rc=0, 650 s)
```
ROADLIFE JOURNEY: 24/24 passed
```

**test_saddle_fight** (rc=0, 64 s)
```
```

**test_saddle_pass** (rc=0, 109 s)
```
```

**test_swim** (rc=98, 0 s)
```
NO_SUCH_SUITE
(tail)
NO_SUCH_SUITE
```

**Taken by GT8, 19:16 UTC: test_dismount_hillside, test_saddle_fight, test_saddle_pass, test_horse_river, test_valley_mounts, test_road_life_journey, test_walk_smooth, test_swim.** What is not named here is free.

test_walk_smooth goes on the newer sha, 1231_191922_motion-ride3-p4.

**test_swim: no such suite on 65d42c3c** (rc 98 is "not found", no red); GT8 runs the two that stand there instead, test_swim_pose and test_swim_and_needs. test_every_script_loads and test_creatures of this request are free.

