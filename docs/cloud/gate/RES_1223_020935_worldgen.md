# Result 1223_020935_worldgen: the ways rule on one commit (05:44 UTC, by GT3; 18 runs done)
- branch: claude/prod-worldgen2 @ 05c7bd30; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0

**Set 2 is green (it was red on f0249184 at a village gate), so the others follow.**

## test_ways_ridden
| set | verdict | seconds | lines with 9 leading blanks |
|---|---|---|---|
| 0 | PASS | 470 | 0 |
| 1 | PASS | 342 | 0 |
| 2 | PASS | 298 | 0 |
| 3 | PASS | 334 | 0 |
| 4 | PASS | 349 | 0 |
| 5 | PASS | 317 | 0 |
| 6 | PASS | 230 | 0 |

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

set=1:
```
ok   a gate stood clear for the planted beams (9 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 1: 0 places in all
SUMMARY PASS
```

set=2:
```
ok   a gate stood clear for the planted beams (11 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 2: 0 places in all
SUMMARY PASS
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
| test_region_lay | PASS | 63 |
| test_roadside | PASS | 97 |
| test_region_sites | PASS | 165 |
| test_region_entrances | PASS | 345 |
| test_settlement_people | PASS | 38 |
| test_settlement_dress | PASS | 56 |
| test_settlement_build | PASS | 173 |
| test_settlement_looks | PASS | 38 |
| test_region_sweep | PASS | 335 |
| test_settlement_planner | PASS | 56 |
| test_town_variants | PASS | 12 |
