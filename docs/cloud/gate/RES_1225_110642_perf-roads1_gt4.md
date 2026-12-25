# Result 1225_110642_perf-roads1_gt4 (part, 15:06 UTC, 1 to come)
- branch: claude/prod-perf-roads; run on 2d9c8970; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_road_life_model | - | PASS | 58 | 2.9 | 0 | - | 2d9c8970 |
| test_every_script_loads | - | PASS | 147 | 2.9 | 0 | - | 2d9c8970 |
| test_road_routes | - | PASS | 4 | 0 | 0 | - | 2d9c8970 |

To come: test_road_life_journey
