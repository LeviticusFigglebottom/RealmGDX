# Result 1229_222005_perf-road_gt6 (complete, by GT6)
- branch: claude/prod-perf-r29b @ eab816e4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_road_round, test_road_life_journey, test_road_life_model, test_errand_met, 22:28 UTC. **What is not named here is free.**

- **test_road_life_journey** RJ5 (one body appeared in plain view) and RJ21 (0 numbers drawn in the frame that turns, planted 56): the suite is green on fed5ee5c (part gem-c) and in another request today, so look here first.

- **test_road_round** on eab816e4: RR3 (walking somebody near leaps 3.506 m, before 1.001) and RRp (the planted standing still) are red.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_road_round [--fixed-fps 60] | eab816e4 | **FAIL** rc=2 | 351 | 6.2 | 0 |
| test_road_life_journey | eab816e4 | **FAIL** rc=1 | 480 | 5.3 | 0 |
| test_road_life_model | eab816e4 | pass | 76 | 3.4 | 0 |
| test_errand_met | eab816e4 | pass | 278 | 5.1 | 0 |

**test_road_round [--fixed-fps 60]** @ eab816e4 (rc=2, 351 s)
```
FAIL RR3 nobody near leaps more than before  [walking 3.506 (before 1.001), riding 1.024 (before 3.510)]
FAIL RRp PLANTED: standing still till the round is whole is found  [0.050 m]
ROAD ROUND: 2 FAILED
```

**test_road_life_journey** @ eab816e4 (rc=1, 480 s)
```
FAIL RJ5 no body appeared in plain view near the player  [popped 1, deferred 4]
FAIL RJ21 a storm comes up: 0 numbers drawn in the frame that turns, 798 before it; planted, nothing drawn ahead, 56
```
