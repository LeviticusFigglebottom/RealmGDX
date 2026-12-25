# Result 1225_005656_worldgen_gt4 (part, 02:49 UTC, 7 to come)
- branch: claude/prod-worldgen-shapes; run on 3363d36f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 1 not green; SCRIPT ERROR 0

**GT4 has twelve of the thirteen now: also test_town_duties, test_town_kinds1, test_town_kinds2, test_town_model, test_region_sites. test_every_script_loads is free.**

**test_settlement_placement: 2 faults, both in seed 1, hamlet_1 as a fenfolk city:** `net_poles` at (-95.9, -713.4) and `drying_rack` at (-88.8, -718.8) stand loose, 41 and 50 m from the house they belong to (settlement_hamlet_1_b132). Every other town, city and village is without a fault; the suite was green on 3144d7e6. By the place (a strand set of a fenfolk city, whose wall also meets water twice) the house was moved or its strand laid elsewhere; not traced.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_looks | - | PASS | 88 | 2.8 | 0 | - | 3363d36f |
| test_settlement_planner | - | PASS | 202 | 2.8 | 0 | - | 3363d36f |
| test_settlement_placement | - | RED (exit 1) | 166 | 2.8 | 0 | - | 3363d36f |
| test_dress_countries | - | PASS | 142 | 2.8 | 0 | - | 3363d36f |
| test_settlement_tiers | - | PASS | 327 | 2.9 | 0 | - | 3363d36f |

test_settlement_placement, the failing lines:
```
FAIL nothing loose, nothing askew: 2 faults { "prop": 2 }
SUMMARY 1 FAILED
```

To come: test_gate_roads_clear, test_region_plan, test_town_duties, test_town_kinds1, test_town_kinds2, test_town_model, test_region_sites
