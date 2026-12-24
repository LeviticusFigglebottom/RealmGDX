# Result 1224_211245_worldgen_gt8 (part, 1 to come, 21:35 UTC, by GT8)
- branch: claude/prod-worldgen-country@5d4d5455; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_every_script_loads | 0 | 211 | 0 | 0 |
| test_settlement_looks | 0 | 106 | 0 | 0 |
| test_settlement_placement | 1 | 176 | 0 | 0 |

**test_every_script_loads** (rc=0, 211 s)
```
```

**test_settlement_looks** (rc=0, 106 s)
```
SUMMARY 10/10
```

**test_settlement_placement** (rc=1, 176 s)
```
FAIL nothing loose, nothing askew: 8 faults { "prop": 8 }
SUMMARY 1 FAILED
(tail)
ok   a gate turned eleven degrees is caught
ok   a road that meets a wall and no gate is caught
ok   a gate with its sill a foot above the road is caught
ok   a gate with turf behind it is caught
ok   a stair across the way in is caught
ok   a missing run is caught
ok   a run a metre and a half too high is caught
SUMMARY 1 FAILED
```

**Taken by GT8, 21:22 UTC: test_every_script_loads, test_settlement_placement, test_settlement_looks, test_biome_flora.** Free: test_home_roads_ridden, test_ways_ridden_set_0.

