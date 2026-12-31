# Result 1231_190251_motion-ride2-p4_gt8 (final, 19:57 UTC, by GT8)
- branch: claude/prod-motion-p4@65d42c3c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_dismount_hillside | PASS | 0 | 55 | 0 | 0 |
| test_horse_river | PASS | 0 | 175 | 0 | 0 |
| test_road_life_journey | PASS | 0 | 650 | 0 | 1 |
| test_saddle_fight | PASS | 0 | 64 | 0 | 0 |
| test_saddle_pass | PASS | 0 | 109 | 0 | 0 |
| test_swim | **FAIL** | 98 | 0 | 0 | 0 |
| test_swim_and_needs | PASS | 0 | 63 | 0 | 0 |
| test_swim_pose | PASS | 0 | 185 | 0 | 0 |
| test_valley_mounts | **FAIL** | 1 | 347 | 0 | 2 |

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

**test_swim_and_needs** (rc=0, 63 s)
```
SWIM_AND_NEEDS_TESTS: passed=36 failed=0 digest=c3a61e48e49d631683963f422d8370ce6caad79fe066249aec8ca166b03c5762
```

**test_swim_pose** (rc=0, 185 s)
```
```

**test_valley_mounts** (rc=1, 347 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 138.1 us, idle 2.0 us, live average 130.0 us
SUMMARY 111/112
(tail)
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
  [PASS] SAVE :: a quick save with her stabled loads back stabled —  { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "stabled", "pos": (18.79456, 2.25, 44.57004), "stamina": 67.2 }
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 19:16 UTC: test_dismount_hillside, test_saddle_fight, test_saddle_pass, test_horse_river, test_valley_mounts, test_road_life_journey, test_walk_smooth, test_swim.** What is not named here is free.

test_walk_smooth goes on the newer sha, 1231_191922_motion-ride3-p4.

**test_swim: no such suite on 65d42c3c** (rc 98 is "not found", no red); GT8 runs the two that stand there instead, test_swim_pose and test_swim_and_needs. test_every_script_loads and test_creatures of this request are free.

