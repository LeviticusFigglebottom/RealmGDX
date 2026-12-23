# Result 1223_011143_worldgen: the ways rule on one commit (01:43 UTC, by GT3; 17 runs done)
- branch: claude/prod-worldgen2 @ f0249184; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0
- These names do not exist on this branch: test_region_build, test_region_doors, test_region_people. test_world_hashes neither: the tool tools/perf/world_hashes.gd with only=country runs in its place.

## test_ways_ridden
| set | verdict | seconds | lines with 9 leading blanks |
|---|---|---|---|
| 0 | PASS | 660 | 0 |
| 2 | **red** rc=1 | 530 | 1 |
| 3 | PASS | 443 | 0 |
| 4 | PASS | 432 | 0 |
| 5 | PASS | 498 | 0 |
| 6 | PASS | 347 | 0 |

set=0:
```
ok   a gate stood clear for the planted beams (8 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 0 places in all
SUMMARY PASS
```

set=2:
```
ok   a gate stood clear for the planted beams (11 gates gone through)
         gate: a slope of 0.33 in a metre at (522.0, -197.2), hearthfolk village hamlet_3 [near: ]
FAIL gate: 1 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 2: 1 places in all
SUMMARY 1 FAILED
```

set=3:
```
ok   a gate stood clear for the planted beams (7 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 3: 0 places in all
SUMMARY PASS
```

set=4:
```
ok   a gate stood clear for the planted beams (7 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 4: 0 places in all
SUMMARY PASS
```

set=5:
```
ok   a gate stood clear for the planted beams (5 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 5: 0 places in all
SUMMARY PASS
```

set=6:
```
ok   a gate stood clear for the planted beams (0 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 6: 0 places in all
SUMMARY PASS
```

## The suites
| suite | verdict | seconds |
|---|---|---|
| test_region_lay | PASS | 87 |
| test_region_sites | PASS | 201 |
| test_roadside | PASS | 133 |
| test_settlement_dress | PASS | 74 |
| test_settlement_looks | PASS | 60 |
| test_region_entrances | PASS | 496 |
| test_region_sweep | PASS | 397 |
| test_settlement_placement | PASS | 115 |
| test_town_variants | PASS | 14 |
| test_settlement_planner | PASS | 77 |
| test_settlement_services | PASS | 97 |
