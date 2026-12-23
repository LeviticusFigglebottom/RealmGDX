# Result 1223_011143_worldgen: the ways rule on one commit (01:33 UTC, by GT3; 4 runs done)
- branch: claude/prod-worldgen2 @ f0249184; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0
- These names do not exist on this branch: test_region_build, test_region_doors, test_region_people. test_world_hashes neither: the tool tools/perf/world_hashes.gd with only=country runs in its place.

## test_ways_ridden
| set | verdict | seconds | lines with 9 leading blanks |
|---|---|---|---|
| 0 | PASS | 660 | 0 |
| 3 | PASS | 443 | 0 |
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
