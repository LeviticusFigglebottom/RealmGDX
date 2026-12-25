# Result 1225_005656_worldgen_gt4 (part, 02:48 UTC, 4 to come)
- branch: claude/prod-worldgen-shapes; run on 3363d36f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_looks | - | PASS | 88 | 2.8 | 0 | - | 3363d36f |
| test_settlement_planner | - | PASS | 202 | 2.8 | 0 | - | 3363d36f |
| test_settlement_placement | - | RED (exit 1) | 166 | 2.8 | 0 | - | 3363d36f |

test_settlement_placement, the failing lines:
```
FAIL nothing loose, nothing askew: 2 faults { "prop": 2 }
SUMMARY 1 FAILED
```

To come: test_settlement_tiers, test_dress_countries, test_gate_roads_clear, test_region_plan
