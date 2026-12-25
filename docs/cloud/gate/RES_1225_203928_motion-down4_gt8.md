# Result 1225_203928_motion-down4_gt8 (part, 1 to come, 20:54 UTC, by GT8)
- branch: claude/prod-motion-getting-down@2a08af3e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 160 | 0 | 0 |
| test_getting_down | PASS | 0 | 186 | 0 | 1 |
| test_getting_on | PASS | 0 | 168 | 0 | 1 |
| test_ride_pose | PASS | 0 | 49 | 0 | 1 |
| test_valley_mounts | **FAIL** | 1 | 302 | 0 | 2 |

**test_every_script_loads** (rc=0, 160 s)
```
```

**test_getting_down** (rc=0, 186 s)
```
```

**test_getting_on** (rc=0, 168 s)
```
```

**test_ride_pose** (rc=0, 49 s)
```
SUMMARY 63/63
```

**test_valley_mounts** (rc=1, 302 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 193.6 us, idle 6.5 us, live average 225.3 us
SUMMARY 111/112
(tail)
region settlement hamlet_1 "Fenunmere" at (-320, -520): grain, green round green, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (620, -280): timber, street round timber_yard, 25 buildings, clanfolk, deepwood
region settlement hamlet_3 "Belofell" at (100, -720): fish, strand round well_square, 29 buildings, clanfolk, fen
  [PASS] SAVE :: a quick save with her stabled loads back stabled —  { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "stabled", "pos": (18.79456, 2.25, 44.57004), "stamina": 68.2 }
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 2829 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 20:41 UTC: test_getting_down, test_valley_mounts, test_every_script_loads, test_ride_pose, test_getting_on, test_n_horse_e2e.** What is not named here is not mine.

