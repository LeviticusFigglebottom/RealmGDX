# Result 1230_150412_worldgen_gt4 (part, 15:18 UTC, 8 to come)
- branch: claude/prod-worldgen-four-try1; run on 3d268baf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4: group A whole, all nine suites** (five since 15:07 UTC, the other four since 15:12). Groups B and C are free.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_looks | - | RED (exit 1) | 429 | 3.2 | 0 | - | 3d268baf |

test_settlement_looks, the failing lines:
```
FAIL plots_of: 234 plots, every one sound (33 faults)
SUMMARY 13/14
```

To come: test_settlement_planner, test_settlement_tiers, test_settlement_placement, test_settlement_animals, test_settlement_voice, test_settlement_services, test_settlement_start, test_settlement_doors
