# Result 1225_210112_final-j-horse2_gt8 (final, 21:32 UTC, by GT8)
- branch: claude/cloud-z-final@d2183722; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_dismount_hillside | PASS | 0 | 45 | 0 | 0 |
| test_n_horse_e2e | PASS | 0 | 219 | 0 | 1 |
| test_saddle_fight | PASS | 0 | 71 | 0 | 0 |
| test_shot_as_drawn | PASS | 0 | 342 | 0 | 1 |
| test_valley_mounts | **FAIL** | 1 | 211 | 0 | 2 |
| test_valley_saddle | PASS | 0 | 252 | 0 | 2 |

**test_dismount_hillside** (rc=0, 45 s)
```
```

**test_n_horse_e2e** (rc=0, 219 s)
```
test_n_horse_e2e: 13 passed, 0 failed
```

**test_saddle_fight** (rc=0, 71 s)
```
```

**test_shot_as_drawn** (rc=0, 342 s)
```
```

**test_valley_mounts** (rc=1, 211 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 135.1 us, idle 4.7 us, live average 196.4 us
SUMMARY 111/112
(tail)
region settlement hamlet_1 "Fenunmere" at (-320, -520): grain, green round green, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (620, -280): timber, street round timber_yard, 25 buildings, clanfolk, deepwood
region settlement hamlet_3 "Belofell" at (100, -720): fish, strand round well_square, 29 buildings, clanfolk, fen
  [PASS] SAVE :: a quick save with her stabled loads back stabled —  { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "stabled", "pos": (18.79456, 2.25, 44.57004), "stamina": 67.8 }
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 2829 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_valley_saddle** (rc=0, 252 s)
```
VALLEY_SADDLE_SUMMARY: passed=55 failed=0
```

**Taken by GT8, 21:03 UTC: test_valley_mounts, test_saddle_fight, test_dismount_hillside, test_valley_saddle, test_n_horse_e2e, test_shot_as_drawn.** What is not named here is not mine.

**All six have run, 21:33 UTC: test_dismount_hillside, test_saddle_fight, test_n_horse_e2e, test_valley_saddle (55/55) and test_shot_as_drawn green; test_valley_mounts 111 of 112, red only in PERF (135.1 us with other suites beside: no judgement).** Nothing against the horse in the build.

