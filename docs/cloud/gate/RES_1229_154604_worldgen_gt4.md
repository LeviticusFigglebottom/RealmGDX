# Result 1229_154604_worldgen_gt4 (part, 16:03 UTC, 7 to come)
- branch: claude/prod-worldgen-r29; run on d8ce9fd4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 244 | 3.1 | 0 | - | d8ce9fd4 |
| test_quarters | - | RED (exit 1) | 380 | 3.3 | 0 | - | d8ce9fd4 |

test_quarters, the failing lines:
```
FAIL seed 1 hamlet_6: no fault ["hamlet_6 quarter q0 pens: its middle is a water_trough, not its great_pens"]
```

To come: test_parish, test_settlement_doors, test_hamlets_whole, test_settlement_planner, test_place_works, test_quarter_things, test_common_rules
